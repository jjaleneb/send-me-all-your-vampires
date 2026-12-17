class_name DialogueUI
extends CanvasLayer
## Shared dialogue presentation, styled after Until Then's box:
## a rounded dark panel at the bottom, centered pixel text, a small arrow to continue.
##
##   say(line)   - spoken out loud: bright text in quotation marks, solid box.
##   think(line) - inner thought: dimmer blue-gray text, no quotes, see-through box.
##
## Both typewrite, then wait for [E] / Space / click.

const FONT_PATH := "res://art/fonts/PixelifySans.ttf"
const FONT_SIZE := 24
const CHARS_PER_SEC := 38.0
const SAY_BG := Color(0.04, 0.04, 0.05, 0.88)
const THINK_BG := Color(0.04, 0.05, 0.07, 0.6)
const SAY_TEXT := Color(0.96, 0.96, 0.95)
const THINK_TEXT := Color(0.66, 0.74, 0.8)

var _box: PanelContainer
var _box_style: StyleBoxFlat
var _text: Label
var _next: Label
var _prompt: Label
var _font: Font
var _typing := false
var _waiting := false
var _accept_after := 0

signal _advanced
signal _chosen(index: int)
## Emitted when a line starts, so a scene can point at whoever is talking.
signal speaking(speaker: String, thought: bool)

var _choices: VBoxContainer
var _choice_labels: Array[Label] = []
var _choice_index := 0
var _choosing := false


func _ready() -> void:
	layer = 10
	_font = _load_pixel_font(FONT_PATH)
	_build()


## Loads the font with smoothing off so it renders as hard pixels.
func _load_pixel_font(path: String) -> Font:
	var f: FontFile
	if ResourceLoader.exists(path):
		f = (load(path) as FontFile).duplicate()
	else:
		f = FontFile.new()
		f.load_dynamic_font(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	return f


func _build() -> void:
	_box = PanelContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.offset_left = -300
	_box.offset_right = 300
	_box.offset_top = -92
	_box.offset_bottom = -10
	_box_style = StyleBoxFlat.new()
	_box_style.bg_color = SAY_BG
	_box_style.set_corner_radius_all(12)
	_box_style.corner_detail = 3
	_box_style.anti_aliasing = false
	_box_style.content_margin_left = 27
	_box_style.content_margin_right = 27
	_box_style.content_margin_top = 8
	_box_style.content_margin_bottom = 8
	_box.add_theme_stylebox_override("panel", _box_style)
	_box.visible = false
	add_child(_box)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_override("font", _font)
	_text.add_theme_font_size_override("font_size", FONT_SIZE)
	_box.add_child(_text)

	_next = Label.new()
	_next.text = ">"
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_next.add_theme_font_override("font", _font)
	_next.add_theme_font_size_override("font_size", FONT_SIZE)
	_next.add_theme_color_override("font_color", Color(0.85, 0.87, 0.88))
	_next.visible = false
	_box.add_child(_next)

	_prompt = Label.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_prompt.offset_left = -330
	_prompt.offset_right = -18
	_prompt.offset_top = 12
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt.add_theme_font_override("font", _font)
	_prompt.add_theme_font_size_override("font_size", FONT_SIZE)
	_prompt.add_theme_color_override("font_color", Color(0.75, 0.8, 0.82))
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_prompt.add_theme_constant_override("shadow_offset_x", 1)
	_prompt.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_prompt)


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		_choice_input(event)
		return
	if not (_waiting or _typing) or Time.get_ticks_msec() < _accept_after:
		return
	if event.is_echo():
		return
	if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
		else:
			_advanced.emit()


## Spoken out loud. The speaker argument is kept for later scenes (sound, camera), not shown.
func say(speaker: String, line: String) -> void:
	speaking.emit(speaker, false)
	await _show("\u201c%s\u201d" % line, false)


## Inner thought.
func think(speaker: String, line: String) -> void:
	speaking.emit(speaker, true)
	await _show(line, true)


func _show(line: String, thought: bool) -> void:
	_box_style.bg_color = THINK_BG if thought else SAY_BG
	_text.add_theme_color_override("font_color", THINK_TEXT if thought else SAY_TEXT)
	_next.add_theme_color_override("font_color", THINK_TEXT if thought else SAY_TEXT)
	_box.visible = true
	_next.visible = false
	_text.text = line
	_text.visible_characters = 0
	_accept_after = Time.get_ticks_msec() + 200
	_typing = true
	var shown := 0.0
	var total := line.length()
	while _typing and _text.visible_characters < total:
		shown += get_process_delta_time() * CHARS_PER_SEC
		_text.visible_characters = int(shown)
		await get_tree().process_frame
	_typing = false
	_text.visible_characters = -1
	_next.visible = true
	_waiting = true
	await _advanced
	_waiting = false
	_box.visible = false


## Shows options inside the box. Up/Down (or W/S) to move, E/Space/click to pick.
## Returns the picked index.
func choose(options: Array) -> int:
	speaking.emit("", false)
	_box_style.bg_color = SAY_BG
	_text.visible = false
	_next.visible = false
	_choices = VBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("separation", 2)
	_box.add_child(_choices)
	_choice_labels.clear()
	for i in options.size():
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", _font)
		l.add_theme_font_size_override("font_size", FONT_SIZE)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_entered.connect(func(): _set_choice(i))
		l.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _chosen.emit(i))
		_choices.add_child(l)
		_choice_labels.append(l)
		l.set_meta("text", str(options[i]))
	_set_choice(0)
	_box.visible = true
	_accept_after = Time.get_ticks_msec() + 250
	_choosing = true
	var picked: int = await _chosen
	_choosing = false
	_choices.queue_free()
	_text.visible = true
	_box.visible = false
	return picked


func _set_choice(i: int) -> void:
	_choice_index = i
	for k in _choice_labels.size():
		var l := _choice_labels[k]
		var t: String = l.get_meta("text")
		l.text = ("> %s <" % t) if k == i else t
		l.add_theme_color_override("font_color", SAY_TEXT if k == i else Color(0.55, 0.6, 0.62))


func _choice_input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _accept_after or event.is_echo():
		return
	if event.is_action_pressed("ui_up") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_W):
		_set_choice(wrapi(_choice_index - 1, 0, _choice_labels.size()))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_S):
		_set_choice(wrapi(_choice_index + 1, 0, _choice_labels.size()))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_chosen.emit(_choice_index)


func prompt(text: String) -> void:
	_prompt.text = text
