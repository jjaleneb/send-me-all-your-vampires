@tool
extends Node3D
## Builds the Tamarack cemetery set from pixel-art textures in
## art/environment/cemetery: headstones, ground, iron fence, the fir tree line,
## grass and weeds, painted fog bands and rain.
## Texture density is about 16 texture pixels per meter so the low-res render
## shows each texture pixel as a screen pixel.
## Runs in the editor too. Generated nodes are not saved into the scene.

const TEX := "res://art/environment/cemetery/"
const PX_PER_M := 16.0

## Building the whole set (about 100 CSG headstones, trees, grass) inside the editor
## is heavy enough to freeze it, so the editor preview is off unless you tick this.
@export var preview_in_editor := false:
	set(v):
		preview_in_editor = v
		if is_inside_tree():
			rebuild()

@export var seed_value: int = 7:
	set(v):
		seed_value = v
		if is_inside_tree():
			rebuild()

var _rng := RandomNumberGenerator.new()
var _trees: Array[Dictionary] = []   # {mm: MultiMesh, base: Array[Transform3D]}
var _gust := 0.0
var _time := 0.0

var _stone_mats: Array[StandardMaterial3D] = []
var _iron_mat: StandardMaterial3D


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_rng.seed = seed_value
	_trees.clear()
	_make_materials()
	_build_ground()
	_build_headstones()
	_build_jackson_stone()
	_build_fence()
	_build_trees()
	_build_grass()
	_build_fog()
	if not Engine.is_editor_hint():
		_build_rain()


## Wind gust: bends the tree line for a moment.
func gust(strength: float = 1.0) -> void:
	var t := create_tween()
	t.tween_property(self, "_gust", strength, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_gust", 0.0, 1.6).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	var sway := 0.01 + _gust * 0.07
	var k := 0
	for t in _trees:
		var mm: MultiMesh = t.mm
		var base: Array = t.base
		for i in base.size():
			var a := sin(_time * 1.3 + float(k) * 0.37) * sway
			mm.set_instance_transform(i, base[i] * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO))
			k += 1


# ---------- textures & materials ----------

func _tex(name: String) -> Texture2D:
	var path := TEX + name
	if ResourceLoader.exists(path):
		return load(path)
	# not imported yet (fresh files): read the PNG directly
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img)


func _pixel_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.9
	return m


func _make_materials() -> void:
	_stone_mats.clear()
	for n in ["stone_a.png", "stone_b.png", "stone_c.png"]:
		var m := _pixel_mat(_tex(n))
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (PX_PER_M / 32.0)
		m.roughness = 0.75
		_stone_mats.append(m)
	_iron_mat = StandardMaterial3D.new()
	_iron_mat.albedo_color = Color("15171a")
	_iron_mat.metallic = 0.5
	_iron_mat.roughness = 0.5


func _recess_mat(mat: StandardMaterial3D) -> StandardMaterial3D:
	var m := mat.duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.62, 0.64, 0.64)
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
	pm.size = Vector2(96, 96)
	mi.mesh = pm
	var m := _pixel_mat(_tex("ground.png"))
	m.uv1_scale = Vector3(96.0 * PX_PER_M / 64.0, 96.0 * PX_PER_M / 64.0, 1)
	m.roughness = 0.55  # wet
	mi.material_override = m
	add_child(mi)


# ---------- headstones ----------

func _stone(w: float, h: float, d: float, style: int, mat: StandardMaterial3D) -> CSGCombiner3D:
	var root := CSGCombiner3D.new()
	var base := CSGBox3D.new()
	base.size = Vector3(w + 0.18, 0.12, d + 0.18)
	base.position.y = 0.06
	base.material = mat
	root.add_child(base)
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
	if _rng.randf() < 0.6:
		var chip := CSGBox3D.new()
		chip.operation = CSGShape3D.OPERATION_SUBTRACTION
		chip.size = Vector3(0.14, 0.14, d + 0.1)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		chip.position = Vector3(side * w * 0.5, 0.12 + h, 0)
		chip.rotation.z = _rng.randf_range(0.3, 0.9)
		chip.material = mat
		root.add_child(chip)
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
				_weeds_at(Vector3(jx, 0, jz + d * 0.5 + 0.05))
			x += _rng.randf_range(1.5, 2.1)
		z -= _rng.randf_range(1.6, 2.0)
		row += 1


func _build_jackson_stone() -> void:
	var s := _stone(0.78, 0.95, 0.2, 2, _stone_mats[2])
	s.name = "JacksonHeadstone"
	s.rotation.y = 0.12
	add_child(s)
	var name_label := Label3D.new()
	name_label.text = "JACKSON TAVERN"
	name_label.font = load("res://art/fonts/PixelifySans.ttf") if ResourceLoader.exists("res://art/fonts/PixelifySans.ttf") else null
	name_label.font_size = 32
	name_label.pixel_size = 0.004
	name_label.modulate = Color("2c3133")
	name_label.outline_size = 0
	name_label.shaded = true
	name_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	name_label.position = Vector3(0, 0.12 + 0.95 * 0.66, 0.1 - 0.012)
	s.add_child(name_label)
	var stem_mat := _flat(Color("4a3b28"))
	var head_mat := _flat(Color("6e4a3a"))
	for i in 6:
		var stem := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, _rng.randf_range(0.18, 0.3), 0.03)
		stem.mesh = bm
		stem.material_override = stem_mat
		stem.position = Vector3(_rng.randf_range(-0.2, 0.2), bm.size.y * 0.5 + 0.12, 0.2 + _rng.randf_range(0, 0.06))
		stem.rotation.z = _rng.randf_range(-0.6, 0.6)
		s.add_child(stem)
		var head := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.07, 0.05, 0.07)
		head.mesh = hb
		head.material_override = head_mat
		head.position = stem.position + Vector3(0, bm.size.y * 0.5, 0).rotated(Vector3(0, 0, 1), stem.rotation.z)
		s.add_child(head)
	_weeds_at(Vector3(-0.35, 0, 0.18))
	_weeds_at(Vector3(0.4, 0, 0.15))


# ---------- wrought iron fence ----------

func _fence_run(from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var length := dir.length()
	var count := int(length / 0.18)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.05, 1.25, 0.05)
	var tip := BoxMesh.new()
	tip.size = Vector3(0.09, 0.09, 0.05)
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
		rb.size = Vector3(length, 0.06, 0.06)
		rail.mesh = rb
		rail.material_override = _iron_mat
		rail.position = from + dir * 0.5 + Vector3(0, h, 0)
		rail.rotation.y = yaw
		add_child(rail)
	var posts := int(length / 2.4) + 1
	for i in posts:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.12, 1.45, 0.12)
		post.mesh = pb
		post.material_override = _iron_mat
		post.position = from + dir * (float(i) / max(1, posts - 1)) + Vector3(0, 0.72, 0)
		add_child(post)


func _build_fence() -> void:
	_fence_run(Vector3(-16, 0, -11.8), Vector3(16, 0, -11.8))
	_fence_run(Vector3(-4.6, 0, 3.5), Vector3(-6.2, 0, -11.8))


# ---------- billboard sprites (trees, grass, weeds) ----------

## Two pixel-art planes crossed at +/-28 degrees so a painted sprite has some
## depth but still reads cleanly from the front, where the camera is.
func _card_mesh(tex: Texture2D, width_m: float, height_m: float, unshaded := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ang in [-0.49, 0.49]:
		var b := Basis(Vector3.UP, ang)
		var hw := width_m * 0.5
		var c := [b * Vector3(-hw, 0, 0), b * Vector3(hw, 0, 0), b * Vector3(hw, height_m, 0), b * Vector3(-hw, height_m, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[idx])
			st.add_vertex(c[idx])
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, m)
	return mesh


func _scatter(mesh: Mesh, xforms: Array[Transform3D], sway := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	if sway:
		_trees.append({"mm": mm, "base": xforms})


func _build_trees() -> void:
	var variants := [
		{"tex": "fir_a.png", "w": 64, "h": 160},
		{"tex": "fir_b.png", "w": 56, "h": 140},
	]
	for v in variants:
		var t := _tex(v.tex)
		var mesh := _card_mesh(t, v.w / PX_PER_M * 1.6, v.h / PX_PER_M * 1.6)
		var xf: Array[Transform3D] = []
		for i in 85:
			var x := _rng.randf_range(-36, 36)
			var z := _rng.randf_range(-13.5, -42)
			var sc := _rng.randf_range(0.85, 1.5)
			xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), Vector3(x, 0, z)))
		_scatter(mesh, xf, true)
	# a few close firs to frame the shot
	var near := _card_mesh(_tex("fir_a.png"), 64 / PX_PER_M * 1.8, 160 / PX_PER_M * 1.8)
	var nxf: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-8.5, 0, -1.5)),
		Transform3D(Basis.IDENTITY, Vector3(-11, 0, -5)),
		Transform3D(Basis.IDENTITY, Vector3(9.5, 0, -7)),
	]
	_scatter(near, nxf, true)


var _weed_spots: Array[Vector3] = []

func _weeds_at(p: Vector3) -> void:
	_weed_spots.append(p)


func _build_grass() -> void:
	# small: tufts poke a few pixels above the ground, they don't hide it
	var clump := _card_mesh(_tex("grass_clump.png"), 16 / PX_PER_M * 0.45, 12 / PX_PER_M * 0.45, false)
	var weeds := _card_mesh(_tex("weeds.png"), 14 / PX_PER_M * 0.5, 16 / PX_PER_M * 0.5, false)
	var cx: Array[Transform3D] = []
	while cx.size() < 320:
		var p := Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-11.5, 2.5))
		if Vector2(p.x + 0.6, p.z - 0.5).length() < 1.4:
			continue  # keep the grave and Jayden clear
		cx.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.2)), p))
	_scatter(clump, cx)
	var wx: Array[Transform3D] = []
	for p in _weed_spots:
		for k in 2:
			wx.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)), p + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(0, 0.1))))
	_weed_spots.clear()
	_scatter(weeds, wx)


# ---------- fog & rain ----------

func _build_fog() -> void:
	# painted fog bands drifting between the tree rows
	var tex := _tex("fog_band.png")
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(3, 1, 1)
	for i in 5:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(70, 5)
		q.mesh = qm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(_rng.randf_range(-6, 6), _rng.randf_range(0.6, 2.4), -12.5 - i * 5.0)
		add_child(q)
	var ground_fog := FogVolume.new()
	ground_fog.size = Vector3(40, 0.7, 18)
	ground_fog.position = Vector3(0, 0.2, -5)
	var gm := FogMaterial.new()
	gm.density = 0.08
	gm.albedo = Color("c4ccce")
	gm.edge_fade = 0.8
	ground_fog.material = gm
	add_child(ground_fog)


func _build_rain() -> void:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	p.amount = 2500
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
	q.size = Vector2(0.04, 0.35)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.8, 0.84, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
