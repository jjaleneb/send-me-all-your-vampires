extends Node
## Base for every 2D story scene. A scene script extends this file, then:
##   _setup() - place backgrounds and actors
##   _play()  - the scene itself, written as a list of beats:
##       await say("Mike", "We're closed.")          spoken out loud
##       await narrate("He swings around...")        narration / inner voice
##       await walk("Mike", 300, 1.0)                walk an actor to x
##       await press("[E]  tighten the bolt")        wait for the player
##       await player_walk_to(420)                   hand control to the player
##       go("res://scenes/ch1/next.tscn")            fade to the next scene
##   Player control:
##       await explore("Jayden", [spot(300, "look at the photos", func(): ...), ...])
##           free walking, [E] on spots; ends when an exit spot is used
##       await timing("[E]  tighten it")              stop the marker in the zone
##       await hold("[E]  hold to lean in", 1.2)       hold [E] until the bar fills
##       await mash("[E]  pull", 8)                    tap [E] until the bar fills
## Renders at 480x270 and scales up with sharp pixels.
## Locations are lit 3D sets (scenes/ch1/sets_ch1.gd) drawn behind the 2D actors:
##   build_set("diner")   in _setup() or inside new_set()
## The 3D camera is lined up so the actors' plane shows PPM pixels per meter.

const DIALOGUE_UI := preload("res://scenes/shared/dialogue_ui.gd")
const PH := "res://art/placeholder/"
const VIEW := Vector2i(480, 270)
const WALK_SPEED := 70.0
const SET_KIT := preload("res://scenes/shared/set_kit.gd")
const SETS := preload("res://scenes/ch1/sets_ch1.gd")
const PALETTE := preload("res://art/shaders/pixel_palette.gdshader")
const OUTLINE := preload("res://art/shaders/pixel_outline.gdshader")
const PPM := 36.0
const FOV := 40.0
const EYE_Y := 1.6

var ground_y := 226
var world_w := VIEW.x
var view: SubViewport
var cam: Camera2D
var ui
var actors := {}
var marker: Polygon2D
var follow: Sprite2D = null
var tint: CanvasModulate
var cam3d: Camera3D
var screen: SubViewportContainer

var _player: Sprite2D = null
var _roam: Sprite2D = null
var _spot_mark: Polygon2D
var _mini: CanvasLayer
var _player_target := INF
var _walk_time := 0.0
signal _arrived


func _ready() -> void:
	_build_view()
	ui = DIALOGUE_UI.new()
	add_child(ui)
	ui.speaking.connect(_on_speaking)
	_setup()
	_build_marker()
	_center_camera()
	await get_tree().process_frame
	await _play()


func _setup() -> void:
	pass


func _play() -> void:
	pass


# ---------- building ----------

func tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))


func _build_view() -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.stretch_shrink = 2
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pal := ShaderMaterial.new()
	pal.shader = PALETTE
	pal.set_shader_parameter("levels", 24.0)
	pal.set_shader_parameter("dither_strength", 0.0)
	pal.set_shader_parameter("saturation", 0.95)
	box.material = pal
	add_child(box)
	screen = box
	view = SubViewport.new()
	view.size = VIEW
	view.own_world_3d = true
	view.snap_2d_transforms_to_pixel = true
	view.snap_2d_vertices_to_pixel = true
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	box.add_child(view)
	tint = CanvasModulate.new()
	tint.color = Color(0.94, 0.96, 0.98)
	view.add_child(tint)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 4.0
	view.add_child(cam)
	_build_cam3d()


## Straight-ahead camera with a shifted frustum (like a tilt-shift lens), so the
## ground line lands on ground_y and nothing keystones.
func _build_cam3d() -> void:
	cam3d = Camera3D.new()
	var dist := (VIEW.y * 0.5 / PPM) / tan(deg_to_rad(FOV * 0.5))
	var center_y := (ground_y - VIEW.y * 0.5) / PPM
	var near := 0.05
	var size := 2.0 * near * tan(deg_to_rad(FOV * 0.5))
	cam3d.set_frustum(size, Vector2(0, (center_y - EYE_Y) * near / dist), near, 200.0)
	cam3d.far = 600.0
	cam3d.position = Vector3(VIEW.x * 0.5 / PPM, EYE_Y, dist)
	cam3d.current = true
	view.add_child(cam3d)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var om := ShaderMaterial.new()
	om.shader = OUTLINE
	om.set_shader_parameter("edge_ratio", 0.12)
	om.set_shader_parameter("darkness", 0.4)
	om.set_shader_parameter("line_tint", Color(0.08, 0.09, 0.1))
	qm.material = om
	q.mesh = qm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 16384.0
	cam3d.add_child(q)


## Build a location from sets_ch1.gd. Returns anything the set marked (e.g. "car").
func build_set(set_name: String) -> Dictionary:
	var r := Node3D.new()
	r.name = "Set_" + set_name
	r.add_to_group("set")
	view.add_child(r)
	var k := SET_KIT.new(r, hash(set_name))
	var sets := SETS.new()
	sets.call(set_name, k)
	world_w = k.width_px
	tint.color = k.tint
	if k.vignette > 0.0:
		_top_shade(k.vignette)
	return sets.marks


## Dark fade down from the top of the frame, under the actors.
func _top_shade(strength: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, strength))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.55, Color(0, 0, 0, strength * 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 128
	var r := TextureRect.new()
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = Vector2(VIEW.x + 64, 150)
	r.position = Vector2(-VIEW.x * 0.5 - 32, -VIEW.y * 0.5)
	r.add_to_group("set")
	cam.add_child(r)  # rides with the camera; drawn before the actors


## A background image. scroll < 1 moves slower than the camera (parallax).
func backdrop(path: String, scroll := 1.0, repeat_w := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(path)
	s.centered = false
	if scroll == 1.0 and repeat_w == 0:
		s.add_to_group("set")
		view.add_child(s)
		world_w = max(world_w, s.texture.get_width())
		return s
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1)
	if repeat_w > 0:
		p.repeat_size = Vector2(repeat_w, 0)
		p.repeat_times = 4
	p.add_child(s)
	p.add_to_group("set")
	view.add_child(p)
	return s


## A prop sprite with its top-left at pos.
func prop(path: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(path)
	s.centered = false
	s.position = pos
	s.add_to_group("set")
	view.add_child(s)
	return s


## A character placeholder standing on the ground at x. tex_name defaults to the name.
func actor(name: String, x: float, face_left := false, tex_name := "") -> Sprite2D:
	var s := Sprite2D.new()
	var file := (tex_name if tex_name != "" else name.to_lower()) + ".png"
	s.texture = tex(PH + file)
	s.offset = Vector2(0, -32)
	s.position = Vector2(x, ground_y)
	s.flip_h = face_left
	s.add_to_group("set")
	view.add_child(s)
	actors[name] = s
	return s


func _build_marker() -> void:
	marker = Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(0, 4)])
	marker.color = Color(0.95, 0.95, 0.93)
	marker.visible = false
	view.add_child(marker)


func rain(amount := 240, alpha := 0.4) -> void:
	var p := GPUParticles2D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.preprocess = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(VIEW.x * 0.7, 2, 0)
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 300.0
	pm.initial_velocity_max = 340.0
	pm.gravity = Vector3.ZERO
	p.process_material = pm
	var img := Image.create(1, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.72, 0.8, 0.85, alpha))
	p.texture = ImageTexture.create_from_image(img)
	p.add_to_group("set")
	cam.add_child(p)
	p.position = Vector2(0, -VIEW.y * 0.5 - 10)


## Warm amber look for memories.
func flashback_grade() -> void:
	screen.modulate = Color(1.0, 0.88, 0.74)


func night_grade() -> void:
	screen.modulate = Color(0.92, 0.95, 1.0)


# ---------- camera ----------

func _center_camera() -> void:
	cam.limit_left = 0
	cam.limit_right = world_w
	cam.limit_top = 0
	cam.limit_bottom = VIEW.y
	cam.position = Vector2(VIEW.x * 0.5, VIEW.y * 0.5)
	cam.reset_smoothing()


func pan_to(x: float) -> void:
	follow = null
	cam.position = Vector2(clampf(x, VIEW.x * 0.5, world_w - VIEW.x * 0.5), VIEW.y * 0.5)


# ---------- per-frame ----------

func _process(delta: float) -> void:
	if marker and marker.visible and marker.has_meta("target"):
		var t: Sprite2D = marker.get_meta("target")
		marker.position = t.position + Vector2(0, -72 + roundf(sin(Time.get_ticks_msec() * 0.006)))
	if _player:
		var dir := Input.get_axis("move_left", "move_right")
		if dir != 0.0:
			ui.prompt("")
			_player.position.x = clampf(_player.position.x + dir * WALK_SPEED * delta, 16, world_w - 16)
			_player.flip_h = dir < 0
			_walk_time += delta
			_player.offset.y = -32 - (1 if fmod(_walk_time, 0.3) < 0.15 else 0)
		else:
			_player.offset.y = -32
		if _player.position.x >= _player_target:
			_player.offset.y = -32
			_player = null
			_arrived.emit()
	if _roam:
		_roam_step(delta)
	if follow:
		cam.position = Vector2(clampf(follow.position.x + 40, VIEW.x * 0.5, world_w - VIEW.x * 0.5), VIEW.y * 0.5)
	cam3d.position.x = cam.get_screen_center_position().x / PPM


# ---------- beats ----------

func say(name: String, line: String) -> void:
	await ui.say(name, line)


func narrate(line: String) -> void:
	await ui.think("", line)


func choose(options: Array) -> int:
	return await ui.choose(options)


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


## Walk an actor to x and wait until they get there.
func walk(name: String, x: float, secs := -1.0) -> void:
	var t := walk_async(name, x, secs)
	if t.is_running():
		await t.finished


## Start a walk without waiting. Await the returned tween later if needed.
func walk_async(name: String, x: float, secs := -1.0) -> Tween:
	var s: Sprite2D = actors[name]
	if secs < 0.0:
		secs = abs(x - s.position.x) / WALK_SPEED
	s.flip_h = x < s.position.x
	var t := create_tween()
	t.tween_property(s, "position:x", x, max(secs, 0.01))
	return t


func face(name: String, left: bool) -> void:
	actors[name].flip_h = left


func hop(name: String, h := 5.0) -> void:
	var s: Sprite2D = actors[name]
	var t := create_tween()
	t.tween_property(s, "position:y", ground_y - h, 0.12)
	t.tween_property(s, "position:y", ground_y, 0.12)
	await t.finished


func show_actor(name: String, on := true) -> void:
	actors[name].visible = on


## Let the player walk the named actor right until x.
func player_walk_to(name: String, x: float, hint := "[A] [D]  walk") -> void:
	_player = actors[name]
	_player_target = x
	follow = _player
	ui.prompt(hint)
	await _arrived
	ui.prompt("")


## Wait for the player to press interact.
func press(hint: String) -> void:
	ui.prompt(hint)
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("interact"):
			break
	ui.prompt("")


## A centered card on black, e.g. a time skip.
func card(text: String, secs := 2.5) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate.a = 0.0
	layer.add_child(bg)
	var l := Label.new()
	l.text = text
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ui._font)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0.85, 0.88, 0.9))
	bg.add_child(l)
	var t := create_tween()
	t.tween_property(bg, "modulate:a", 1.0, 0.6)
	t.tween_interval(secs)
	t.tween_property(bg, "modulate:a", 0.0, 0.6)
	await t.finished
	layer.queue_free()


## Fade to black, clear the location, build a new one with build.call(), fade back in.
func new_set(build: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate.a = 0.0
	layer.add_child(bg)
	var t := create_tween()
	t.tween_property(bg, "modulate:a", 1.0, 0.6)
	await t.finished
	marker.visible = false
	for n in get_tree().get_nodes_in_group("set"):
		n.queue_free()
	actors.clear()
	world_w = VIEW.x
	await get_tree().process_frame
	build.call()
	view.move_child(marker, -1)
	_center_camera()
	var t2 := create_tween()
	t2.tween_property(bg, "modulate:a", 0.0, 0.6)
	await t2.finished
	layer.queue_free()


## Lay an actor flat, for someone knocked down.
func knock_down(name: String) -> void:
	var s: Sprite2D = actors[name]
	var t := create_tween()
	t.tween_property(s, "rotation", -PI / 2 if not s.flip_h else PI / 2, 0.25)
	t.parallel().tween_property(s, "position:y", ground_y - 6, 0.25)
	await t.finished


func go(path: String) -> void:
	await wait(0.8)
	SceneChanger.go(path)


func _on_speaking(speaker: String, thought: bool) -> void:
	if speaker == "" or thought or not actors.has(speaker) or not actors[speaker].visible:
		marker.visible = false
		return
	marker.set_meta("target", actors[speaker])
	marker.visible = true


# ---------- player control ----------

## A place the player can walk up to and press [E] on.
## required: the exit stays hidden until it's done. exit: using it ends explore().
## once: disappears after use.
func spot(x: float, hint: String, action: Callable = Callable(), required := false, once := true, exit := false) -> Dictionary:
	return {"x": x, "hint": hint, "action": action, "required": required, "once": once, "exit": exit, "done": false}


func exit_spot(x: float, hint: String, action: Callable = Callable()) -> Dictionary:
	return spot(x, hint, action, false, true, true)


var _spots: Array = []
var _near: Dictionary = {}
var _busy := false
signal _roam_done


## Free walking left and right; [E] uses the nearest spot. Returns when an exit spot is used.
func explore(name: String, spots: Array) -> void:
	_spots = spots
	_roam = actors[name]
	follow = _roam
	_busy = false
	if SceneChanger.test_mode:  # automated playthrough: use every spot, then the exit
		for sp in spots:
			if not sp.exit:
				_roam.position.x = sp.x
				await _use(sp)
		for sp in spots:
			if sp.exit:
				_roam.position.x = sp.x
				await _use(sp)
				break
		_roam = null
		return
	if _spot_mark == null:
		_spot_mark = Polygon2D.new()
		_spot_mark.polygon = PackedVector2Array([Vector2(0, -4), Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0)])
		_spot_mark.color = Color(0.95, 0.9, 0.7)
		view.add_child(_spot_mark)
	view.move_child(_spot_mark, -1)
	await _roam_done
	_spot_mark.visible = false
	ui.prompt("")
	_roam = null


func _spot_open(sp: Dictionary) -> bool:
	if sp.done and sp.once:
		return false
	if sp.exit:
		for o in _spots:
			if o.required and not o.done:
				return false
	return true


func _roam_step(delta: float) -> void:
	if _busy:
		return
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		_roam.position.x = clampf(_roam.position.x + dir * WALK_SPEED * delta, 12, world_w - 12)
		_roam.flip_h = dir < 0
		_walk_time += delta
		_roam.offset.y = -32 - (1 if fmod(_walk_time, 0.3) < 0.15 else 0)
	else:
		_roam.offset.y = -32
	_near = {}
	var best := 26.0
	for sp in _spots:
		if _spot_open(sp) and absf(sp.x - _roam.position.x) < best:
			best = absf(sp.x - _roam.position.x)
			_near = sp
	if _near.is_empty():
		_spot_mark.visible = false
		ui.prompt("[A] [D]  walk")
	else:
		_spot_mark.visible = true
		_spot_mark.position = Vector2(_near.x, ground_y - 84 + roundf(sin(Time.get_ticks_msec() * 0.006) * 1.5))
		ui.prompt("[E]  " + _near.hint)
		if Input.is_action_just_pressed("interact"):
			_use(_near)


func _use(sp: Dictionary) -> void:
	_busy = true
	_roam.offset.y = -32
	ui.prompt("")
	if _spot_mark:
		_spot_mark.visible = false
	if sp.action.is_valid():
		await sp.action.call()
	sp.done = true
	await get_tree().process_frame
	_busy = false
	if sp.exit:
		_roam_done.emit()


## Sit an actor down (lower them a little) or stand them up.
func sit(name: String, on := true) -> void:
	var s: Sprite2D = actors[name]
	var t := create_tween()
	t.tween_property(s, "position:y", float(ground_y) + (10.0 if on else 0.0), 0.2)
	await t.finished


# ---------- minigames ----------

func _mini_panel(hint: String) -> Dictionary:
	_mini = CanvasLayer.new()
	_mini.layer = 12
	add_child(_mini)
	# Centered near the top of the 960x540 screen. Anchors are left at the
	# top-left on purpose: a center anchor plus this position pushed it off screen.
	var root := Control.new()
	root.position = Vector2(480 - 170, 70)
	_mini.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.05, 0.88)
	bg.size = Vector2(340, 58)
	root.add_child(bg)
	var l := Label.new()
	l.text = hint
	l.position = Vector2(0, 2)
	l.size = Vector2(340, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ui._font)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(0.85, 0.87, 0.88))
	root.add_child(l)
	var track := ColorRect.new()
	track.color = Color(0.2, 0.21, 0.23)
	track.position = Vector2(16, 32)
	track.size = Vector2(308, 14)
	root.add_child(track)
	return {"root": root, "track": track, "label": l}


func _mini_close() -> void:
	if _mini:
		_mini.queue_free()
		_mini = null


## A marker sweeps back and forth; press [E] while it's in the zone.
## Returns how many tries it took.
func timing(hint: String, zone := 0.2, speed := 1.1) -> int:
	var p := _mini_panel(hint)
	var track: ColorRect = p.track
	var z := ColorRect.new()
	var z0 := randf_range(0.25, 0.75 - zone)
	z.color = Color(0.45, 0.7, 0.5)
	z.position = Vector2(z0 * track.size.x, 0)
	z.size = Vector2(zone * track.size.x, track.size.y)
	track.add_child(z)
	var m := ColorRect.new()
	m.color = Color(0.95, 0.93, 0.88)
	m.size = Vector2(4, track.size.y + 6)
	m.position.y = -3
	track.add_child(m)
	var t := 0.0
	var tries := 0
	await get_tree().create_timer(0.25).timeout
	while true:
		await get_tree().process_frame
		t += get_process_delta_time() * speed
		var u := pingpong(t, 1.0)
		m.position.x = u * (track.size.x - 4)
		if Input.is_action_just_pressed("interact"):
			tries += 1
			if u >= z0 and u <= z0 + zone:
				z.color = Color(0.7, 0.95, 0.7)
				await get_tree().create_timer(0.3).timeout
				break
			z.color = Color(0.85, 0.3, 0.3)
			await get_tree().create_timer(0.35).timeout
			z.color = Color(0.45, 0.7, 0.5)
	_mini_close()
	return tries


## Hold [E] until the bar fills. Letting go drains it.
func hold(hint: String, secs := 1.2) -> void:
	var p := _mini_panel(hint)
	var track: ColorRect = p.track
	var bar := ColorRect.new()
	bar.color = Color(0.9, 0.75, 0.45)
	bar.size = Vector2(0, track.size.y)
	track.add_child(bar)
	var v := 0.0
	while v < 1.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		v = clampf(v + (d / secs if Input.is_action_pressed("interact") else -d * 0.4), 0.0, 1.0)
		bar.size.x = v * track.size.x
	await get_tree().create_timer(0.2).timeout
	_mini_close()


## Tap [E] n times (it drains slowly).
func mash(hint: String, n := 8) -> void:
	var p := _mini_panel(hint)
	var track: ColorRect = p.track
	var bar := ColorRect.new()
	bar.color = Color(0.85, 0.5, 0.4)
	bar.size = Vector2(0, track.size.y)
	track.add_child(bar)
	var v := 0.0
	while v < 1.0:
		await get_tree().process_frame
		v = maxf(0.0, v - get_process_delta_time() * 0.12)
		if Input.is_action_just_pressed("interact"):
			v += 1.0 / n
		bar.size.x = minf(v, 1.0) * track.size.x
	await get_tree().create_timer(0.2).timeout
	_mini_close()

