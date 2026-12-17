@tool
extends Node3D
## Builds the Tamarack cemetery set: ground, headstones, iron fence,
## the fir tree line, fallen leaves, rain and low fog.
## Runs in the editor too, so the set is visible while you work.
## Generated nodes are not saved into the scene; edit this script to change the set.

@export var seed_value: int = 7:
	set(v):
		seed_value = v
		if is_inside_tree():
			rebuild()

var _rng := RandomNumberGenerator.new()
var _fir_mm: MultiMesh
var _trunk_mm: MultiMesh
var _fir_base: Array[Transform3D] = []
var _gust := 0.0
var _time := 0.0

var _stone_mats: Array[StandardMaterial3D] = []
var _iron_mat: StandardMaterial3D


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_rng.seed = seed_value
	_fir_base.clear()
	_make_materials()
	_build_ground()
	_build_headstones()
	_build_jackson_stone()
	_build_fence()
	_build_trees()
	_build_leaves()
	_build_fog()
	if not Engine.is_editor_hint():
		_build_rain()


## Wind gust: bends the tree line for a moment.
func gust(strength: float = 1.0) -> void:
	var t := create_tween()
	t.tween_property(self, "_gust", strength, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_gust", 0.0, 1.6).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _fir_mm == null:
		return
	_time += delta
	var sway := 0.012 + _gust * 0.09
	for i in _fir_base.size():
		var base: Transform3D = _fir_base[i]
		var phase := float(i) * 0.37
		var a := sin(_time * 1.3 + phase) * sway
		var bent := base * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO)
		_fir_mm.set_instance_transform(i, bent)


# ---------- materials ----------

func _noise_tex(colors: PackedColorArray, freq: float, seed_offset: int) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = seed_value + seed_offset
	n.frequency = freq
	n.fractal_octaves = 3
	var g := Gradient.new()
	g.colors = colors
	var offs := PackedFloat32Array()
	for i in colors.size():
		offs.append(float(i) / max(1, colors.size() - 1))
	g.offsets = offs
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = n
	tex.color_ramp = g
	return tex


func _make_materials() -> void:
	_stone_mats.clear()
	var stone_sets := [
		[Color("8d9294"), Color("6f7577"), Color("5e6b55")],
		[Color("a4a6a2"), Color("7f8481"), Color("6b7558")],
		[Color("767c80"), Color("5d6366"), Color("55604c")],
	]
	for i in stone_sets.size():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _noise_tex(PackedColorArray(stone_sets[i]), 0.09, i)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.4, 1.4, 1.4)
		m.roughness = 0.82
		_stone_mats.append(m)
	_iron_mat = StandardMaterial3D.new()
	_iron_mat.albedo_color = Color("16181b")
	_iron_mat.metallic = 0.6
	_iron_mat.roughness = 0.45


func _recess_mat(mat: StandardMaterial3D) -> StandardMaterial3D:
	var m := mat.duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.72, 0.74, 0.74)
	return m


func _flat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


# ---------- ground ----------

func _build_ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _noise_tex(PackedColorArray([Color("2c3a24"), Color("3d4a2a"), Color("4b4430"), Color("2a3122")]), 0.05, 20)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = Vector3(30, 30, 1)
	m.roughness = 0.55  # wet
	mi.material_override = m
	add_child(mi)


# ---------- headstones ----------

func _stone(w: float, h: float, d: float, style: int, mat: StandardMaterial3D) -> CSGCombiner3D:
	var root := CSGCombiner3D.new()
	# base slab
	var base := CSGBox3D.new()
	base.size = Vector3(w + 0.18, 0.12, d + 0.18)
	base.position.y = 0.06
	base.material = mat
	root.add_child(base)
	# upright
	var body := CSGBox3D.new()
	body.size = Vector3(w, h, d)
	body.position.y = 0.12 + h * 0.5
	body.material = mat
	root.add_child(body)
	match style:
		1:  # pointed gothic top
			var peak := CSGBox3D.new()
			var s := w / sqrt(2.0)
			peak.size = Vector3(s, s, d)
			peak.position.y = 0.12 + h
			peak.rotation.z = PI / 4
			peak.material = mat
			root.add_child(peak)
		2:  # stepped cap
			var cap := CSGBox3D.new()
			cap.size = Vector3(w + 0.08, 0.07, d + 0.06)
			cap.position.y = 0.12 + h + 0.035
			cap.material = mat
			root.add_child(cap)
			var cap2 := CSGBox3D.new()
			cap2.size = Vector3(w * 0.6, 0.09, d * 0.8)
			cap2.position.y = 0.12 + h + 0.115
			cap2.material = mat
			root.add_child(cap2)
		3:  # cross
			var bar := CSGBox3D.new()
			bar.size = Vector3(w * 2.2, w * 0.7, d)
			bar.position.y = 0.12 + h * 0.72
			bar.material = mat
			root.add_child(bar)
	# chipped corner
	if _rng.randf() < 0.6:
		var chip := CSGBox3D.new()
		chip.operation = CSGShape3D.OPERATION_SUBTRACTION
		chip.size = Vector3(0.14, 0.14, d + 0.1)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		chip.position = Vector3(side * w * 0.5, 0.12 + h, 0)
		chip.rotation.z = _rng.randf_range(0.3, 0.9)
		chip.material = mat
		root.add_child(chip)
	# engraved panel
	if style != 3:
		var panel := CSGBox3D.new()
		panel.operation = CSGShape3D.OPERATION_SUBTRACTION
		panel.size = Vector3(w * 0.68, h * 0.42, 0.03)
		panel.position = Vector3(0, 0.12 + h * 0.62, d * 0.5)
		panel.material = _recess_mat(mat)
		root.add_child(panel)
	return root


func _build_headstones() -> void:
	var holder := Node3D.new()
	holder.name = "Headstones"
	add_child(holder)
	var z := -2.2
	var row := 0
	while z > -10.5:
		var x := -10.0 + (0.6 if row % 2 else 0.0)
		while x < 10.5:
			var jx := x + _rng.randf_range(-0.25, 0.25)
			var jz := z + _rng.randf_range(-0.3, 0.3)
			if not (abs(jx) < 1.6 and jz > -3.4) and _rng.randf() < 0.82:
				var w := _rng.randf_range(0.42, 0.72)
				var h := _rng.randf_range(0.55, 1.05)
				var d := _rng.randf_range(0.1, 0.18)
				var style := _rng.randi_range(0, 3)
				if style == 3:
					w = 0.14
					d = 0.14
					h = _rng.randf_range(0.9, 1.25)
				var s := _stone(w, h, d, style, _stone_mats[_rng.randi() % _stone_mats.size()])
				s.position = Vector3(jx, 0, jz)
				s.rotation = Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.07, 0.07))
				holder.add_child(s)
			x += _rng.randf_range(1.5, 2.1)
		z -= _rng.randf_range(1.6, 2.0)
		row += 1


func _build_jackson_stone() -> void:
	var s := _stone(0.78, 0.95, 0.2, 2, _stone_mats[2])
	s.name = "JacksonHeadstone"
	s.position = Vector3(0, 0, 0)
	s.rotation.y = 0.12
	add_child(s)
	var name_label := Label3D.new()
	name_label.text = "JACKSON TAVERN"
	name_label.font_size = 40
	name_label.pixel_size = 0.0022
	name_label.modulate = Color("3a3e40")
	name_label.outline_size = 0
	name_label.shaded = true
	name_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	name_label.position = Vector3(0, 0.12 + 0.95 * 0.66, 0.1 - 0.012)
	s.add_child(name_label)
	# dead flowers at the base
	var stem_mat := _flat(Color("4a3b28"))
	var head_mat := _flat(Color("6e4a3a"))
	for i in 6:
		var stem := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, _rng.randf_range(0.18, 0.3), 0.012)
		stem.mesh = bm
		stem.material_override = stem_mat
		stem.position = Vector3(_rng.randf_range(-0.2, 0.2), bm.size.y * 0.5 + 0.12, 0.2 + _rng.randf_range(0, 0.06))
		stem.rotation.z = _rng.randf_range(-0.6, 0.6)
		s.add_child(stem)
		var head := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.045, 0.03, 0.045)
		head.mesh = hb
		head.material_override = head_mat
		head.position = stem.position + Vector3(0, bm.size.y * 0.5, 0).rotated(Vector3(0, 0, 1), stem.rotation.z)
		s.add_child(head)


# ---------- wrought iron fence ----------

func _fence_run(from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var length := dir.length()
	var count := int(length / 0.16)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.022, 1.25, 0.022)
	var tip := BoxMesh.new()
	tip.size = Vector3(0.05, 0.05, 0.022)
	var mm_bar := MultiMesh.new()
	mm_bar.transform_format = MultiMesh.TRANSFORM_3D
	mm_bar.mesh = bar
	mm_bar.instance_count = count
	var mm_tip := MultiMesh.new()
	mm_tip.transform_format = MultiMesh.TRANSFORM_3D
	mm_tip.mesh = tip
	mm_tip.instance_count = count
	var yaw := atan2(-dir.z, dir.x)
	for i in count:
		var p := from + dir * (float(i) / count)
		var lean := _rng.randf_range(-0.03, 0.03)
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), lean)
		mm_bar.set_instance_transform(i, Transform3D(b, p + Vector3(0, 0.625, 0)))
		var tb := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), PI / 4)
		mm_tip.set_instance_transform(i, Transform3D(tb, p + Vector3(0, 1.27, 0)))
	for mm in [mm_bar, mm_tip]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _iron_mat
		add_child(mmi)
	for h in [0.28, 1.08]:
		var rail := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(length, 0.03, 0.035)
		rail.mesh = rb
		rail.material_override = _iron_mat
		rail.position = from + dir * 0.5 + Vector3(0, h, 0)
		rail.rotation.y = yaw
		add_child(rail)
	# square posts every few meters
	var posts := int(length / 2.4) + 1
	for i in posts:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.08, 1.4, 0.08)
		post.mesh = pb
		post.material_override = _iron_mat
		post.position = from + dir * (float(i) / max(1, posts - 1)) + Vector3(0, 0.7, 0)
		add_child(post)


func _build_fence() -> void:
	_fence_run(Vector3(-16, 0, -11.8), Vector3(16, 0, -11.8))
	_fence_run(Vector3(-4.6, 0, 3.5), Vector3(-6.2, 0, -11.8))


# ---------- Douglas fir tree line ----------

func _fir_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 6
	for i in tiers:
		var cone := CylinderMesh.new()
		var t := float(i) / tiers
		cone.top_radius = 0.0
		cone.bottom_radius = lerp(2.0, 0.55, t)
		cone.height = lerp(3.4, 2.0, t)
		cone.radial_segments = 7
		cone.rings = 1
		st.append_from(cone, 0, Transform3D(Basis(Vector3.UP, i * 0.6), Vector3(0, 2.6 + i * 2.1 + cone.height * 0.5, 0)))
	st.generate_normals()
	return st.commit()


func _build_trees() -> void:
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = Color("1b2a20")
	foliage.roughness = 0.95
	var trunk_mat := _flat(Color("2a1f18"))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.38
	trunk.height = 5.0
	trunk.radial_segments = 6
	var positions: Array[Transform3D] = []
	for i in 170:
		var x := _rng.randf_range(-34, 34)
		var z := _rng.randf_range(-13.5, -40)
		var sc := _rng.randf_range(0.8, 1.6)
		positions.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc * _rng.randf_range(0.9, 1.25), sc)), Vector3(x, 0, z)))
	# a few close, on the left, to frame the shot
	for p in [Vector3(-8.5, 0, -1.5), Vector3(-11, 0, -5), Vector3(9.5, 0, -7)]:
		positions.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 1.3, 1.2)), p))
	_fir_mm = MultiMesh.new()
	_fir_mm.transform_format = MultiMesh.TRANSFORM_3D
	_fir_mm.mesh = _fir_mesh()
	_fir_mm.instance_count = positions.size()
	_trunk_mm = MultiMesh.new()
	_trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	_trunk_mm.mesh = trunk
	_trunk_mm.instance_count = positions.size()
	for i in positions.size():
		_fir_mm.set_instance_transform(i, positions[i])
		_fir_base.append(positions[i])
		_trunk_mm.set_instance_transform(i, positions[i] * Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0)))
	var a := MultiMeshInstance3D.new()
	a.multimesh = _fir_mm
	a.material_override = foliage
	add_child(a)
	var b := MultiMeshInstance3D.new()
	b.multimesh = _trunk_mm
	b.material_override = trunk_mat
	add_child(b)


# ---------- leaves ----------

func _build_leaves() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.07)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.6
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = 700
	var palette := [Color("8a3f1e"), Color("a5602a"), Color("6b3a22"), Color("9b7a3a")]
	for i in mm.instance_count:
		var p := Vector3(_rng.randf_range(-12, 12), 0.012, _rng.randf_range(-11, 5))
		var b := Basis(Vector3(1, 0, 0), -PI / 2).rotated(Vector3.UP, _rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(b, p))
		mm.set_instance_color(i, palette[_rng.randi() % palette.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


# ---------- fog & rain ----------

func _build_fog() -> void:
	var fv := FogVolume.new()
	fv.size = Vector3(80, 3.0, 30)
	fv.position = Vector3(0, 1.0, -22)
	var fm := FogMaterial.new()
	fm.density = 0.07
	fm.albedo = Color("b9c4c6")
	fm.edge_fade = 0.6
	fv.material = fm
	add_child(fv)
	var ground_fog := FogVolume.new()
	ground_fog.size = Vector3(40, 0.7, 18)
	ground_fog.position = Vector3(0, 0.2, -5)
	var gm := FogMaterial.new()
	gm.density = 0.09
	gm.albedo = Color("c4ccce")
	gm.edge_fade = 0.8
	ground_fog.material = gm
	add_child(ground_fog)


func _build_rain() -> void:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	p.amount = 3500
	p.lifetime = 1.1
	p.preprocess = 1.0
	p.position = Vector3(0, 9, -2)
	p.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 14)
	pm.direction = Vector3(0.12, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 13.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3(0, -9.8, 0)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.86, 0.16)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
