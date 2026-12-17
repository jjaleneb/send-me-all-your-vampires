extends RefCounted
## Tools for building a lit, low-res 3D set behind the 2D actors.
## The camera is lined up so the actor plane (z = 0) shows PPM screen pixels per
## meter and the ground (y = 0) sits on the actors' ground line. Things behind
## the actors use z < 0. Positions are in meters; use px() to convert a screen x.
## Textures are made here as small pixel-art images (TEXEL texture pixels per
## meter), sampled with nearest filtering so they stay crisp after the low-res render.

const PPM := 36.0
const TEXEL := 20.0
const FONT := preload("res://art/fonts/PixelifySans.ttf")

var root: Node3D
var rng := RandomNumberGenerator.new()
var width_px := 480
## Multiplies the 2D actors so they sit in the set's light.
var tint := Color(1, 1, 1)
## Darkens the top of the frame (0..1), so interior ceilings fall into shadow.
var vignette := 0.0
var _tex := {}
var _mats := {}


func _init(r: Node3D, seed_value := 1) -> void:
	root = r
	rng.seed = seed_value


static func px(x: float) -> float:
	return x / PPM


## World width in meters.
func w() -> float:
	return width_px / PPM


# ---------------------------------------------------------------- textures

func _var(c: Color, r: RandomNumberGenerator, amt: float) -> Color:
	var v := r.randf_range(-amt, amt)
	return Color(clampf(c.r + v, 0, 1), clampf(c.g + v, 0, 1), clampf(c.b + v * 0.9, 0, 1), c.a)


## A small pixel-art pattern. kind: noise, planks, vplanks, tile, brick, block,
## stripes, siding, shingle, ceiling, carpet, rain, damask, metal.
func img(kind: String, a: Color, b: Color, size := 32) -> ImageTexture:
	var key := "%s_%s_%s_%d" % [kind, a.to_html(), b.to_html(), size]
	if _tex.has(key):
		return _tex[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var im := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := size
	match kind:
		"planks", "vplanks":
			var bh := 5 if kind == "planks" else 6
			var shades := []
			var joints := []
			for i in n / bh + 1:
				shades.append(r.randf_range(-0.07, 0.07))
				joints.append(r.randi_range(0, n - 1))
			for y in n:
				for x in n:
					var u := y if kind == "planks" else x
					var v := x if kind == "planks" else y
					var i := u / bh
					var c := a.lightened(shades[i]) if shades[i] > 0 else a.darkened(-shades[i])
					c = _var(c, r, 0.025)
					if r.randf() < 0.12:
						c = c.lerp(b, 0.35)
					if u % bh == 0:
						c = a.darkened(0.42)
					elif v == joints[i]:
						c = a.darkened(0.3)
					im.set_pixel(x, y, c)
		"tile":
			var cell := 8
			for y in n:
				for x in n:
					var odd := ((x / cell) + (y / cell)) % 2 == 1
					var c := b if odd else a
					c = _var(c, r, 0.02)
					if x % cell == 0 or y % cell == 0:
						c = c.darkened(0.25)
					im.set_pixel(x, y, c)
		"brick", "block":
			var bw := 8 if kind == "brick" else 16
			var bhh := 4 if kind == "brick" else 8
			var shade := {}
			for y in n:
				var row := y / bhh
				var off := (bw / 2) * (row % 2)
				for x in n:
					var col := (x + off) / bw
					var k := Vector2i(col, row)
					if not shade.has(k):
						shade[k] = r.randf_range(-0.09, 0.09)
					var c: Color = a.lightened(shade[k]) if shade[k] > 0 else a.darkened(-shade[k])
					c = _var(c, r, 0.03)
					if y % bhh == 0 or (x + off) % bw == 0:
						c = _var(b, r, 0.03)
					im.set_pixel(x, y, c)
		"stripes":
			for y in n:
				for x in n:
					var c := a if (x % 8) < 5 else b
					if x % 8 == 6 and y % 4 == 0:
						c = a.lerp(b, 0.5)
					im.set_pixel(x, y, _var(c, r, 0.02))
		"damask":
			for y in n:
				for x in n:
					var dx := absi((x % 16) - 8)
					var dy := absi((y % 16) - 8)
					var c := b if dx + dy == 5 or (dx + dy < 2) else a
					im.set_pixel(x, y, _var(c, r, 0.02))
		"siding", "shingle":
			var rh := 6 if kind == "siding" else 4
			var shade2 := {}
			for y in n:
				var row := y / rh
				for x in n:
					var col := 0 if kind == "siding" else (x + (row % 2) * 3) / 6
					var k := Vector2i(col, row)
					if not shade2.has(k):
						shade2[k] = r.randf_range(-0.06, 0.06)
					var c: Color = a.lightened(shade2[k]) if shade2[k] > 0 else a.darkened(-shade2[k])
					c = c.lightened(0.04 * float(y % rh) / rh)
					if y % rh == rh - 1:
						c = b
					elif kind == "shingle" and (x + (row % 2) * 3) % 6 == 0:
						c = b
					im.set_pixel(x, y, _var(c, r, 0.02))
		"ceiling":
			for y in n:
				for x in n:
					var c := a
					if r.randf() < 0.18:
						c = a.darkened(0.12)
					if x % 16 == 0 or y % 16 == 0:
						c = b
					im.set_pixel(x, y, c)
		"carpet":
			for y in n:
				for x in n:
					var c := _var(a, r, 0.05)
					if (x + y * 3) % 7 == 0:
						c = c.lerp(b, 0.6)
					im.set_pixel(x, y, c)
		"rain":
			im.fill(a)
			for y in n:
				for x in n:
					im.set_pixel(x, y, _var(a, r, 0.04))
			for i in n:
				var x := r.randi_range(0, n - 1)
				var y := r.randi_range(0, n - 1)
				for j in r.randi_range(2, 4):
					im.set_pixel(x, (y + j) % n, b)
		"metal":
			for y in n:
				for x in n:
					var c := _var(a, r, 0.03)
					if y % 16 == 0:
						c = b
					if (x % 16 == 2 or x % 16 == 13) and (y % 16 == 3):
						c = a.lightened(0.25)
					im.set_pixel(x, y, c)
		_:  # noise
			for y in n:
				for x in n:
					var c := a.lerp(b, r.randf() * 0.4)
					if r.randf() < 0.05:
						c = b
					im.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(im)
	_tex[key] = t
	return t


# ---------------------------------------------------------------- materials

## Patterned material laid over everything in world space at TEXEL px/m.
func mat(kind: String, a: Color, b := Color.BLACK, rough := 0.85, metal := 0.0, size := 32) -> StandardMaterial3D:
	var key := "%s_%s_%s_%.2f_%.2f_%d" % [kind, a.to_html(), b.to_html(), rough, metal, size]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = img(kind, a, b, size)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (TEXEL / float(size))
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


func flat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f" % [c.to_html(), rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


## Something that gives off light: bulbs, screens, neon, windows at night.
func glow(c: Color, energy := 2.0, pattern: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	if pattern:
		m.albedo_texture = pattern
		m.emission_texture = pattern
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * (TEXEL / float(pattern.get_width()))
	return m


# ---------------------------------------------------------------- geometry

## A box given by its min and max corners. Sharp edges, real thickness.
func blk(lo: Vector3, hi: Vector3, m: Material, shadow := true, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (hi - lo).abs()
	mi.mesh = bm
	mi.position = (lo + hi) * 0.5
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else root).add_child(mi)
	return mi


## A box by center and size.
func box(center: Vector3, size: Vector3, m: Material, shadow := true, parent: Node3D = null) -> MeshInstance3D:
	return blk(center - size * 0.5, center + size * 0.5, m, shadow, parent)


func cyl(base: Vector3, radius: float, height: float, m: Material, sides := 8, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.position = base + Vector3(0, height * 0.5, 0)
	mi.material_override = m
	(parent if parent else root).add_child(mi)
	return mi


## Floor, back wall, ceiling and side walls. The front is open toward the camera.
func room(x0: float, x1: float, depth: float, h: float, wall: Material, floor_m: Material, ceil_m: Material) -> void:
	var front := 12.0
	vignette = 0.9
	blk(Vector3(x0 - 0.3, -0.3, -depth - 0.3), Vector3(x1 + 0.3, 0, front), floor_m)
	blk(Vector3(x0 - 0.3, 0, -depth - 0.3), Vector3(x1 + 0.3, h, -depth), wall)
	blk(Vector3(x0 - 0.3, h, -depth - 0.3), Vector3(x1 + 0.3, h + 0.3, front), ceil_m, false)
	blk(Vector3(x0 - 0.3, 0, -depth), Vector3(x0, h, front), wall)
	blk(Vector3(x1, 0, -depth), Vector3(x1 + 0.3, h, front), wall)


## Strip along the bottom of a wall.
func baseboard(x0: float, x1: float, z: float, m: Material, h := 0.12) -> void:
	blk(Vector3(x0, 0, z), Vector3(x1, h, z + 0.03), m)


## Lower wall paneling with a cap rail.
func wainscot(x0: float, x1: float, z: float, h: float, m: Material, cap: Material) -> void:
	blk(Vector3(x0, 0, z), Vector3(x1, h, z + 0.04), m)
	blk(Vector3(x0, h, z), Vector3(x1, h + 0.05, z + 0.07), cap)


# ---------------------------------------------------------------- lights

func omni(pos: Vector3, c: Color, energy := 1.0, rng_m := 5.0, shadow := false, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = fog
	root.add_child(l)
	return l


func spot(pos: Vector3, target: Vector3, c: Color, energy := 2.0, rng_m := 8.0, angle := 35.0, shadow := true, fog := 1.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP if absf((target - pos).normalized().y) < 0.99 else Vector3.FORWARD), pos)
	l.light_color = c
	l.light_energy = energy
	l.spot_range = rng_m
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.7
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = fog
	root.add_child(l)
	return l


func sun(rot_deg: Vector3, c: Color, energy := 0.8, shadow := true) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot_deg
	l.light_color = c
	l.light_energy = energy
	l.shadow_enabled = shadow
	l.light_angular_distance = 3.0
	l.directional_shadow_max_distance = 40.0
	root.add_child(l)
	return l


## Look of the set: background, ambient light, fog, haze, glow.
func env(o: Dictionary) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = o.get("bg", Color(0.05, 0.05, 0.06))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = o.get("ambient", Color(0.4, 0.42, 0.45))
	e.ambient_light_energy = o.get("ambient_energy", 0.35)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.ssao_intensity = 2.0
	e.ssil_enabled = true
	e.ssil_intensity = 0.7
	e.glow_enabled = true
	e.glow_intensity = o.get("glow", 0.7)
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.9
	e.fog_enabled = true
	e.fog_light_color = o.get("fog", Color(0.3, 0.32, 0.35))
	e.fog_density = o.get("fog_density", 0.01)
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = o.get("haze", 0.02)
	e.volumetric_fog_albedo = o.get("haze_color", Color(0.8, 0.8, 0.8))
	e.volumetric_fog_length = 40.0
	e.volumetric_fog_ambient_inject = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = o.get("contrast", 1.08)
	e.adjustment_saturation = o.get("saturation", 0.85)
	var we := WorldEnvironment.new()
	we.environment = e
	root.add_child(we)
	return e


# ---------------------------------------------------------------- dressing

## A sign or painted words. Bright if energy > 1 (neon).
func words(text: String, pos: Vector3, c: Color, size := 32, energy := 1.0, light := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = FONT
	l.font_size = size
	l.pixel_size = 1.0 / (TEXEL * 1.6)
	l.position = pos
	l.modulate = c
	l.outline_size = 0
	l.shaded = energy <= 1.0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	root.add_child(l)
	if light > 0.0:
		omni(pos + Vector3(0, 0, 0.6), c, light, 4.0)
	return l


## A window: frame, cross bars and a glass pane showing the outside.
func window(x0: float, x1: float, y0: float, y1: float, z: float, outside: Color, frame: Material, rainy := true, energy := 0.8) -> void:
	var pat := img("rain", outside, outside.lightened(0.35), 32) if rainy else null
	blk(Vector3(x0, y0, z - 0.02), Vector3(x1, y1, z), glow(outside, energy, pat), false)
	var t := 0.07
	blk(Vector3(x0 - t, y0 - t, z), Vector3(x1 + t, y0, z + 0.1), frame)
	blk(Vector3(x0 - t, y1, z), Vector3(x1 + t, y1 + t, z + 0.1), frame)
	blk(Vector3(x0 - t, y0, z), Vector3(x0, y1, z + 0.1), frame)
	blk(Vector3(x1, y0, z), Vector3(x1 + t, y1, z + 0.1), frame)
	var mx := (x0 + x1) * 0.5
	var my := (y0 + y1) * 0.5
	blk(Vector3(mx - 0.025, y0, z), Vector3(mx + 0.025, y1, z + 0.05), frame)
	blk(Vector3(x0, my - 0.025, z), Vector3(x1, my + 0.025, z + 0.05), frame)
	blk(Vector3(x0 - 0.1, y0 - 0.1, z), Vector3(x1 + 0.1, y0 - 0.05, z + 0.2), frame)  # sill


## Hanging lamp: cord, shade and a warm bulb.
func pendant(pos: Vector3, ceiling_y: float, c: Color, energy := 1.6, rng_m := 6.0, shade: Material = null, shadow := true) -> void:
	blk(Vector3(pos.x - 0.01, pos.y, pos.z - 0.01), Vector3(pos.x + 0.01, ceiling_y, pos.z + 0.01), flat(Color(0.05, 0.05, 0.05)), false)
	var sm := shade if shade else flat(Color(0.12, 0.13, 0.12), 0.5, 0.4)
	blk(pos + Vector3(-0.22, -0.02, -0.22), pos + Vector3(0.22, 0.14, 0.22), sm)
	box(pos + Vector3(0, -0.05, 0), Vector3(0.1, 0.07, 0.1), glow(c, 4.0), false)
	omni(pos + Vector3(0, -0.2, 0), c, energy, rng_m, shadow)


## Fluorescent tube fixture, with a light every couple of meters.
func tubes(x0: float, x1: float, y: float, z: float, c := Color(0.85, 0.95, 1.0), energy := 0.9) -> void:
	blk(Vector3(x0, y, z - 0.18), Vector3(x1, y + 0.06, z + 0.18), flat(Color(0.75, 0.76, 0.74)), false)
	blk(Vector3(x0 + 0.05, y - 0.03, z - 0.12), Vector3(x1 - 0.05, y, z + 0.12), glow(c, 3.0), false)
	var count := maxi(1, int((x1 - x0) / 2.5))
	for i in count:
		var x := lerpf(x0, x1, (i + 0.5) / count)
		omni(Vector3(x, y - 0.3, z), c, energy, 6.0, i == 0)


## Picture frame with a muddy little painting or photo inside.
func frame(cx: float, cy: float, z: float, fw: float, fh: float, fc: Color, a: Color, b: Color) -> void:
	blk(Vector3(cx - fw * 0.5, cy - fh * 0.5, z), Vector3(cx + fw * 0.5, cy + fh * 0.5, z + 0.04), flat(fc, 0.6))
	var inner := mat("noise", a, b, 0.7, 0.0, 16)
	blk(Vector3(cx - fw * 0.5 + 0.05, cy - fh * 0.5 + 0.05, z + 0.04), Vector3(cx + fw * 0.5 - 0.05, cy + fh * 0.5 - 0.05, z + 0.05), inner)


func poster(cx: float, cy: float, z: float, pw: float, ph: float, a: Color, b: Color, kind := "noise") -> void:
	blk(Vector3(cx - pw * 0.5, cy - ph * 0.5, z), Vector3(cx + pw * 0.5, cy + ph * 0.5, z + 0.01), mat(kind, a, b, 0.9, 0.0, 16), false)


## Rows of small boxes and bottles on a shelf, random colors from palette.
func goods(x0: float, x1: float, y: float, z0: float, z1: float, palette: Array, tall := 0.3, gloss := false) -> void:
	var x := x0
	while x < x1 - 0.06:
		var gw := rng.randf_range(0.06, 0.18)
		var gh := rng.randf_range(tall * 0.5, tall)
		var c: Color = palette[rng.randi() % palette.size()]
		c = _var(c, rng, 0.06)
		blk(Vector3(x, y, z0 + rng.randf_range(0, 0.05)), Vector3(minf(x + gw, x1), y + gh, z1), flat(c, 0.2 if gloss else 0.75), false)
		x += gw + rng.randf_range(0.0, 0.03)


## Bottles that catch the bar lights.
func bottles(x0: float, x1: float, y: float, z: float, palette: Array) -> void:
	var x := x0
	while x < x1 - 0.06:
		var c: Color = palette[rng.randi() % palette.size()]
		var h := rng.randf_range(0.22, 0.34)
		var m := glow(c, rng.randf_range(0.15, 0.5))
		m.roughness = 0.1
		blk(Vector3(x, y, z - 0.04), Vector3(x + 0.07, y + h, z + 0.04), m, false)
		blk(Vector3(x + 0.025, y + h, z - 0.012), Vector3(x + 0.045, y + h + 0.08, z + 0.012), m, false)
		x += rng.randf_range(0.09, 0.14)


## Shelf unit: sides, boards, and goods on every board.
func shelf(x0: float, x1: float, z0: float, z1: float, h: float, boards: int, wood: Material, palette: Array, tall := 0.3) -> void:
	blk(Vector3(x0, 0, z0), Vector3(x0 + 0.05, h, z1), wood)
	blk(Vector3(x1 - 0.05, 0, z0), Vector3(x1, h, z1), wood)
	blk(Vector3(x0, 0, z0), Vector3(x1, h, z0 + 0.03), wood)
	for i in boards:
		var y := 0.1 + (h - 0.15) * float(i) / float(boards - 1) if boards > 1 else 0.1
		blk(Vector3(x0, y - 0.04, z0), Vector3(x1, y, z1), wood)
		if i < boards - 1:
			goods(x0 + 0.06, x1 - 0.06, y, z0 + 0.04, z1 - 0.04, palette, minf(tall, (h - 0.15) / (boards - 1) - 0.05))


func table(x0: float, x1: float, z0: float, z1: float, h: float, top: Material, legs: Material) -> void:
	blk(Vector3(x0, h - 0.05, z0), Vector3(x1, h, z1), top)
	for p in [Vector2(x0 + 0.04, z0 + 0.04), Vector2(x1 - 0.09, z0 + 0.04), Vector2(x0 + 0.04, z1 - 0.09), Vector2(x1 - 0.09, z1 - 0.09)]:
		blk(Vector3(p.x, 0, p.y), Vector3(p.x + 0.05, h - 0.05, p.y + 0.05), legs)


func chair(x: float, z: float, m: Material, back_toward := -1.0) -> void:
	blk(Vector3(x - 0.22, 0.42, z - 0.22), Vector3(x + 0.22, 0.47, z + 0.22), m)
	for p in [Vector2(-0.2, -0.2), Vector2(0.16, -0.2), Vector2(-0.2, 0.16), Vector2(0.16, 0.16)]:
		blk(Vector3(x + p.x, 0, z + p.y), Vector3(x + p.x + 0.04, 0.42, z + p.y + 0.04), m)
	var bz := z + 0.18 * back_toward
	blk(Vector3(x - 0.22, 0.47, bz - 0.02), Vector3(x + 0.22, 0.95, bz + 0.02), m)


func stool(x: float, z: float, seat: Material, leg: Material, h := 0.75) -> void:
	cyl(Vector3(x, h - 0.06, z), 0.19, 0.08, seat, 10)
	cyl(Vector3(x, 0, z), 0.03, h - 0.06, leg, 6)
	cyl(Vector3(x, 0, z), 0.17, 0.03, leg, 10)
	cyl(Vector3(x, 0.28, z), 0.14, 0.025, leg, 10)


## A plain sedan or pickup. Returns its root so it can drive.
func car(pos: Vector3, body_c: Color, length := 4.4, truck := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	root.add_child(n)
	var body := flat(body_c, 0.3, 0.4)
	var dark := flat(Color(0.05, 0.05, 0.06), 0.6)
	var glass := glow(Color(0.25, 0.3, 0.34), 0.15)
	glass.roughness = 0.05
	var hl := length * 0.5
	blk(Vector3(-hl, 0.32, -0.85), Vector3(hl, 0.95, 0.85), body, true, n)
	if truck:
		blk(Vector3(-hl + 0.3, 0.95, -0.8), Vector3(0.2, 1.6, 0.8), body, true, n)
		blk(Vector3(-hl + 0.4, 1.0, 0.8), Vector3(0.1, 1.5, 0.81), glass, false, n)
		blk(Vector3(0.4, 0.95, -0.85), Vector3(hl, 1.15, -0.78), body, true, n)
		blk(Vector3(0.4, 0.95, 0.78), Vector3(hl, 1.15, 0.85), body, true, n)
	else:
		blk(Vector3(-hl * 0.5, 0.95, -0.78), Vector3(hl * 0.42, 1.45, 0.78), body, true, n)
		blk(Vector3(-hl * 0.45, 1.0, 0.78), Vector3(hl * 0.37, 1.4, 0.79), glass, false, n)
		blk(Vector3(-0.02, 1.0, 0.785), Vector3(0.04, 1.4, 0.8), body, false, n)
	for wx in [-hl + 0.75, hl - 0.75]:
		blk(Vector3(wx - 0.36, 0, -0.9), Vector3(wx + 0.36, 0.66, 0.9), dark, true, n)
		blk(Vector3(wx - 0.16, 0.18, 0.9), Vector3(wx + 0.16, 0.48, 0.92), flat(Color(0.55, 0.56, 0.58), 0.3, 0.8), false, n)
	blk(Vector3(hl - 0.02, 0.62, 0.45), Vector3(hl + 0.02, 0.78, 0.75), glow(Color(1, 0.95, 0.8), 1.5), false, n)
	blk(Vector3(-hl - 0.02, 0.62, 0.45), Vector3(-hl + 0.02, 0.78, 0.75), glow(Color(0.8, 0.08, 0.06), 1.2), false, n)
	blk(Vector3(-hl - 0.05, 0.3, -0.86), Vector3(hl + 0.05, 0.4, 0.86), flat(Color(0.5, 0.5, 0.52), 0.35, 0.8), false, n)
	return n


## Pixel-art sprite standing in the set: trees, far hills, the sky.
## pos is the bottom center. ppm is texture pixels per meter.
func sprite(path: String, pos: Vector3, ppm := 16.0, shaded := true, flip := false) -> Sprite3D:
	var s := Sprite3D.new()
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))
	s.texture = t
	s.pixel_size = 1.0 / ppm
	s.centered = true
	s.position = pos + Vector3(0, t.get_height() / ppm * 0.5, 0)
	s.shaded = shaded
	s.flip_h = flip
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(s)
	return s


func tree(x: float, z: float, scale := 1.0) -> void:
	var p := "res://art/environment/cemetery/fir_%s.png" % ("a" if rng.randf() < 0.5 else "b")
	var s := sprite(p, Vector3(x, 0, z), 16.0 / scale, true, rng.randf() < 0.5)
	s.modulate = Color(1, 1, 1).darkened(rng.randf_range(0.0, 0.25))


## Rain falling through a box of space (outdoors seen through doors, or the lot).
func rain3d(center: Vector3, extents: Vector3, amount := 600, c := Color(0.75, 0.82, 0.88, 0.5)) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.6
	p.preprocess = 1.0
	p.position = center + Vector3(0, extents.y, 0)
	p.visibility_aabb = AABB(-extents * 2.0, extents * 4.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(extents.x, 0.1, extents.z)
	pm.direction = Vector3(0.1, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 9.0
	pm.initial_velocity_max = 11.0
	pm.gravity = Vector3.ZERO
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.02, 0.28)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


## A flat puddle that mirrors the lights.
func puddle(x0: float, x1: float, z0: float, z1: float) -> void:
	var m := flat(Color(0.05, 0.06, 0.07), 0.03, 0.3)
	blk(Vector3(x0, 0, z0), Vector3(x1, 0.005, z1), m, false)
