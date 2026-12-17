extends Node
## Title screen: rainy cemetery fence at night, the title, and the menu.
## Everything renders in the 480x270 pixel view so the text is chunky too.

const VIEW := Vector2i(480, 270)
const FONT_PATH := "res://art/fonts/PixelifySans.ttf"
const FIRST_SCENE := "res://scenes/ch1/cemetery.tscn"
const ON := Color(0.95, 0.95, 0.93)
const OFF := Color(0.55, 0.6, 0.63)
const DISABLED := Color(0.3, 0.33, 0.35)

var view: SubViewport
var _font: Font
var _items: Array[Dictionary] = []   # {label, text, enabled, action}
var _index := 0
var _locked := false


func _ready() -> void:
	_font = _pixel_font()
	_build_view()
	_build_background()
	_build_title()
	_build_menu()
	_select(0 if not GameState.has_save() else 1)


func _pixel_font() -> Font:
	var f: FontFile
	if ResourceLoader.exists(FONT_PATH):
		f = (load(FONT_PATH) as FontFile).duplicate()
	else:
		f = FontFile.new()
		f.load_dynamic_font(FONT_PATH)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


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
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	box.add_child(view)


func _build_background() -> void:
	var bg := Sprite2D.new()
	bg.texture = _tex("res://art/ui/title_bg.png")
	bg.centered = false
	view.add_child(bg)
	var rain := GPUParticles2D.new()
	rain.amount = 220
	rain.lifetime = 0.9
	rain.preprocess = 1.0
	rain.position = Vector2(VIEW.x * 0.5, -8)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(VIEW.x * 0.7, 2, 0)
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 300.0
	pm.initial_velocity_max = 340.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var img := Image.create(1, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.6, 0.68, 0.72, 0.35))
	rain.texture = ImageTexture.create_from_image(img)
	view.add_child(rain)


func _label(text: String, size: int, color: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	view.add_child(l)
	return l


func _build_title() -> void:
	_label("Send Me All", 32, Color(0.9, 0.92, 0.92), Vector2(28, 34))
	_label("Your Vampires", 32, Color(0.9, 0.92, 0.92), Vector2(28, 66))
	var rule := ColorRect.new()
	rule.color = Color(0.61, 0.23, 0.21)
	rule.position = Vector2(30, 108)
	rule.size = Vector2(36, 2)
	view.add_child(rule)
	_label("Tamarack, Oregon", 16, Color(0.6, 0.67, 0.7), Vector2(29, 114))


func _build_menu() -> void:
	var entries := [
		{"text": "New Game", "enabled": true, "action": _new_game},
		{"text": "Load Game", "enabled": GameState.has_save(), "action": _load_game},
		{"text": "Quit", "enabled": true, "action": _quit},
	]
	for i in entries.size():
		var e: Dictionary = entries[i]
		var l := _label(e.text, 16, OFF, Vector2(30, 160 + i * 20))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_entered.connect(func(): if e.enabled: _select(i))
		l.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _activate(i))
		e["label"] = l
		_items.append(e)


func _select(i: int) -> void:
	_index = i
	for k in _items.size():
		var e: Dictionary = _items[k]
		var l: Label = e.label
		if not e.enabled:
			l.text = e.text
			l.add_theme_color_override("font_color", DISABLED)
		elif k == i:
			l.text = "> " + e.text
			l.add_theme_color_override("font_color", ON)
		else:
			l.text = e.text
			l.add_theme_color_override("font_color", OFF)


func _step(dir: int) -> void:
	var i := _index
	for _n in _items.size():
		i = wrapi(i + dir, 0, _items.size())
		if _items[i].enabled:
			_select(i)
			return


func _unhandled_input(event: InputEvent) -> void:
	if _locked or event.is_echo():
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_left") \
			or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_W):
		_step(-1)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_right") \
			or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_S):
		_step(1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_activate(_index)


func _activate(i: int) -> void:
	if _locked or not _items[i].enabled:
		return
	_select(i)
	_items[i].action.call()


func _new_game() -> void:
	_locked = true
	GameState.new_game()
	SceneChanger.go(FIRST_SCENE)


func _load_game() -> void:
	if not GameState.load_game() or GameState.current_scene == "":
		return
	_locked = true
	SceneChanger.go(GameState.current_scene, false)


func _quit() -> void:
	get_tree().quit()
