extends Node
## Chapter 1: the Flores ranch. 2D side view, rendered at 480x270 and scaled up.
## Jayden walks up the driveway, Mike doesn't see her yet, Mari storms out,
## Syd catches her on the porch, and the player decides how much to tell them.

signal finished

const DIALOGUE_UI := preload("res://scenes/shared/dialogue_ui.gd")
const ART := "res://art/environment/ranch/"
const PH := "res://art/placeholder/"
const VIEW := Vector2i(480, 270)
const GROUND := 226
const WORLD_W := 1280
const WALK_SPEED := 70.0
const TRIGGER_X := 420.0
const DOOR_X := 960.0

var view: SubViewport
var cam: Camera2D
var ui
var jayden: Sprite2D
var mike: Sprite2D
var syd: Sprite2D
var mari: Sprite2D
var car: Sprite2D
var hay: Sprite2D
var marker: Polygon2D
var actors := {}

var can_move := false
var _triggered := false
var _walk_time := 0.0


func _ready() -> void:
	_build_view()
	_build_set()
	_build_cast()
	ui = DIALOGUE_UI.new()
	add_child(ui)
	ui.speaking.connect(_on_speaking)
	_intro()


# ---------- setup ----------

func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))


func _build_view() -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.stretch_shrink = 2
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	view = SubViewport.new()
	view.size = VIEW
	view.snap_2d_transforms_to_pixel = true
	view.snap_2d_vertices_to_pixel = true
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	box.add_child(view)
	var tint := CanvasModulate.new()
	tint.color = Color(0.9, 0.93, 0.97)
	view.add_child(tint)
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = WORLD_W
	cam.limit_top = 0
	cam.limit_bottom = VIEW.y
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 4.0
	view.add_child(cam)


func _layer(tex_name: String, scroll: float, repeat_w := 0) -> void:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1)
	if repeat_w > 0:
		p.repeat_size = Vector2(repeat_w, 0)
		p.repeat_times = 4
	var s := Sprite2D.new()
	s.texture = _tex(ART + tex_name)
	s.centered = false
	p.add_child(s)
	view.add_child(p)


func _build_set() -> void:
	_layer("sky.png", 0.05, 480)
	_layer("hills.png", 0.35)
	_layer("treeline.png", 0.7)
	var ranch := Sprite2D.new()
	ranch.texture = _tex(ART + "ranch.png")
	ranch.centered = false
	view.add_child(ranch)
	car = Sprite2D.new()
	car.texture = _tex(ART + "car.png")
	car.centered = false
	car.position = Vector2(640, GROUND - 33)
	view.add_child(car)
	_build_rain()


func _actor(name: String, x: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(PH + name.to_lower() + ".png")
	s.offset = Vector2(0, -32)   # origin at the feet
	s.position = Vector2(x, GROUND)
	view.add_child(s)
	actors[name] = s
	return s


func _build_cast() -> void:
	mike = _actor("Mike", 500)
	hay = Sprite2D.new()
	hay.texture = _tex(ART + "hay_bale.png")
	hay.position = Vector2(8, -30)
	mike.add_child(hay)
	syd = _actor("Syd", DOOR_X)
	syd.visible = false
	mari = _actor("Mari", DOOR_X)
	mari.visible = false
	jayden = _actor("Jayden", 40)
	marker = Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(0, 4)])
	marker.color = Color(0.95, 0.95, 0.93)
	marker.visible = false
	view.add_child(marker)


func _build_rain() -> void:
	var p := GPUParticles2D.new()
	p.amount = 260
	p.lifetime = 0.9
	p.preprocess = 1.0
	p.position = Vector2(VIEW.x * 0.5, -10)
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
	img.fill(Color(0.75, 0.82, 0.86, 0.45))
	p.texture = ImageTexture.create_from_image(img)
	cam.add_child(p)
	p.position = Vector2(0, -VIEW.y * 0.5 - 10)


# ---------- play ----------

func _intro() -> void:
	cam.position = Vector2(VIEW.x * 0.5, VIEW.y * 0.5)
	cam.reset_smoothing()
	await get_tree().create_timer(0.8).timeout
	await ui.think("Jayden", "Can't go home yet. Jason's definitely drunk by now.")
	await ui.think("Jayden", "Ranch it is.")
	ui.prompt("[A] [D]  walk")
	can_move = true


func _process(delta: float) -> void:
	if marker.visible and marker.has_meta("target"):
		var t: Sprite2D = marker.get_meta("target")
		marker.position = t.position + Vector2(0, -72 + roundf(sin(Time.get_ticks_msec() * 0.006)))
	var dir := 0.0
	if can_move:
		dir = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		jayden.position.x = clampf(jayden.position.x + dir * WALK_SPEED * delta, 16, WORLD_W - 16)
		jayden.flip_h = dir < 0
		_walk_time += delta
		jayden.offset.y = -32 - (1 if fmod(_walk_time, 0.3) < 0.15 else 0)
		ui.prompt("")
	else:
		jayden.offset.y = -32
	cam.position = Vector2(clampf(jayden.position.x + 60, VIEW.x * 0.5, WORLD_W - VIEW.x * 0.5), VIEW.y * 0.5)
	if can_move and not _triggered and jayden.position.x >= TRIGGER_X:
		_triggered = true
		can_move = false
		_reunion()


func _on_speaking(speaker: String, thought: bool) -> void:
	if speaker == "" or thought or not actors.has(speaker):
		marker.visible = false
		return
	marker.set_meta("target", actors[speaker])
	marker.visible = true


func _move(s: Sprite2D, x: float, secs: float) -> void:
	await _start_move(s, x, secs).finished


## Starts a walk without waiting for it. Await the returned tween's finished later.
func _start_move(s: Sprite2D, x: float, secs: float) -> Tween:
	s.flip_h = x < s.position.x
	var t := create_tween()
	t.tween_property(s, "position:x", x, secs)
	return t


func _hop(s: Sprite2D, height := 5.0) -> void:
	var t := create_tween()
	t.tween_property(s, "position:y", GROUND - height, 0.12)
	t.tween_property(s, "position:y", GROUND, 0.12)
	await t.finished


func _reunion() -> void:
	await ui.say("Mike", "We're closed.")
	await ui.say("Jayden", "You sure? Wanted to buy some eggs. I'll pay good money.")
	# he spins around, drops the hay, and grabs her
	mike.flip_h = true
	await get_tree().create_timer(0.3).timeout
	var drop := create_tween()
	hay.reparent(view)
	drop.tween_property(hay, "position:y", GROUND - 7, 0.18)
	await _move(mike, jayden.position.x + 14, 0.35)
	_hop(jayden, 7)
	await _hop(mike, 7)
	await get_tree().create_timer(0.4).timeout
	await _move(mike, jayden.position.x + 26, 0.25)
	mike.flip_h = true
	await ui.say("Mike", "Jayde, what the hell are y' doin' here?")
	await ui.say("Mike", "I mean, y' know 'm happy to see y', but... are y' alright?")
	await ui.think("Jayden", "His hair's longer. Few more freckles across his nose. He looks tired.")
	await ui.say("Jayden", "Well...")

	# the front door bangs open
	syd.position.x = DOOR_X
	syd.visible = true
	syd.flip_h = true
	mari.position.x = DOOR_X - 14
	mari.visible = true
	await ui.say("Syd", "Mari, y' get back here right now!")
	var to_car := _start_move(mari, 700, 2.2)
	await get_tree().create_timer(0.6).timeout
	mike.flip_h = false
	await ui.say("Mike", "Where y' goin', Mar?")
	if to_car.is_running():
		await to_car.finished
	mari.flip_h = true
	await get_tree().create_timer(0.3).timeout
	await ui.say("Mari", "Is that- ugh.")
	await _hop(jayden, 3)    # a little wave
	mari.flip_h = false
	await get_tree().create_timer(0.3).timeout
	mari.visible = false
	var drive := create_tween()
	drive.tween_property(car, "position:x", -120.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# Syd comes down off the porch
	await _move(syd, jayden.position.x + 70, 2.6)
	await ui.say("Jayden", "I see you've found a replacement for me.")
	await ui.say("Syd", "So one of my problem children leaves in a fit n' the other just shows up on my porch, huh?")
	await _move(syd, jayden.position.x + 14, 0.3)
	await _hop(syd, 4)
	await ui.say("Jayden", "Bad timing, I guess.")
	await _move(syd, jayden.position.x + 50, 0.3)
	syd.flip_h = true
	await ui.say("Syd", "Well? You gonna tell us why you're here, or do I gotta pour you a drink first?")

	var pick: int = await ui.choose(["Tell them about UCLA", "\"Long drive. Later, okay?\""])
	if pick == 0:
		await ui.say("Jayden", "...I got kicked off the team. Lost the scholarship.")
		await ui.say("Syd", "Christ, kid.")
		await ui.say("Mike", "C'mere.")
		GameState.set_flag(&"told_truth_at_ranch")
		GameState.change_relationship(&"syd", 1)
		GameState.change_relationship(&"mike", 1)
	else:
		await ui.say("Jayden", "Long drive. Later, okay?")
		await ui.say("Syd", "Mm-hm. Inside. Both of you.")
		await ui.think("Jayden", "She's gonna get it out of me anyway.")
		GameState.set_flag(&"told_truth_at_ranch", false)
	await ui.think("Jayden", "One week. Then I'll go see Jason.")
	GameState.set_flag(&"ch1_ranch_done")
	finished.emit()
	# end of the playable slice for now: save and return to the title
	await get_tree().create_timer(1.2).timeout
	GameState.current_scene = "res://scenes/ch1/ranch.tscn"
	GameState.save_game()
	SceneChanger.go("res://scenes/title.tscn", false)
