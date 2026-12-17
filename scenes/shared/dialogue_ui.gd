class_name DialogueUI
extends CanvasLayer
## Shared dialogue presentation, styled after Until Then's box:
## a rounded dark panel at the bottom, centered pixel text, a small arrow to continue.
##
##   say(line)   - spoken out loud: bright text in quotation marks, solid box.
##   think(line) - inner thought: dimmer blue-gray text, no quotes, see-through box.
##
## Both typewrite, then wait for [E] / Space / click.
## The box grows to fit up to MAX_LINES lines. Longer text is split into pages
## (at sentence or comma breaks when it can), each advanced with [E].
## Speech is drawn in the speaker's cast color (scripts/characters.gd).

const FONT_PATH := "res://art/fonts/PixelifySans.ttf"
const FONT_SIZE := 24
const CHARS_PER_SEC := 38.0
const SAY_BG := Color(0.04, 0.04, 0.05, 0.88)
const THINK_BG := Color(0.04, 0.05, 0.07, 0.6)
const SAY_TEXT := Color(0.96, 0.96, 0.95)
const THINK_TEXT := Color(0.66, 0.74, 0.8)
const CAST := preload("res://scripts/characters.gd")
## Jayden's red is softened for text so it isn't harsh on the dark box.
const JAYDEN_TEXT := Color("e8868c")
const BOX_W := 720.0
const PAD_X := 27.0
const PAD_Y := 9.0
const MAX_LINES := 3
const BOTTOM := 10.0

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
	_box.offset_left = -BOX_W * 0.5
	_box.offset_right = BOX_W * 0.5
	_box.offset_bottom = -BOTTOM
	_fit_box(2)
	_box_style = StyleBoxFlat.new()
	_box_style.bg_color = SAY_BG
	_box_style.set_corner_radius_all(12)
	_box_style.corner_detail = 3
	_box_style.anti_aliasing = false
	_box_style.content_margin_left = PAD_X
	_box_style.content_margin_right = PAD_X
	_box_style.content_margin_top = PAD_Y
	_box_style.content_margin_bottom = PAD_Y
	_box.add_theme_stylebox_override("panel", _box_style)
	_box.visible = false
	add_child(_box)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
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


## Spoken out loud, in the speaker's color. No name is shown.
func say(speaker: String, line: String) -> void:
	speaking.emit(speaker, false)
	var pages := _pages(line)
	for i in pages.size():
		var open := "\u201c" if i == 0 else "\u2026"
		var close := "\u201d" if i == pages.size() - 1 else "\u2026"
		await _show(open + pages[i] + close, false, speech_color(speaker))


## Inner thought / narration.
func think(speaker: String, line: String) -> void:
	speaking.emit(speaker, true)
	for page in _pages(line):
		await _show(page, true, THINK_TEXT)


## Cast color made readable on the dark box: dark colors are lifted toward white.
static func speech_color(speaker: String) -> Color:
	if speaker == "Jayden":
		return JAYDEN_TEXT
	if not CAST.COLORS.has(speaker):
		return SAY_TEXT
	var c: Color = CAST.COLORS[speaker]
	var l := c.get_luminance()
	if l < 0.5:
		c = c.lerp(Color(0.93, 0.93, 0.95), clampf(0.3 + (0.5 - l), 0.0, 0.75))
	return c


## Narrower than the box so the continue arrow never touches the text.
func _text_width() -> float:
	return BOX_W - PAD_X * 2.0 - 48.0


## Breaks text into lines that fit _text_width().
func _wrap(t: String) -> String:
	var lines := PackedStringArray()
	var cur := ""
	for w in t.split(" ", false):
		var trial := w if cur == "" else cur + " " + w
		if cur != "" and _font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > _text_width():
			lines.append(cur)
			cur = w
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	return "\n".join(lines)


func _line_count(t: String) -> int:
	return _wrap(t).count("\n") + 1


## Splits text into pages of at most MAX_LINES lines, preferring to break
## after a sentence or a comma.
func _pages(t: String) -> PackedStringArray:
	var out := PackedStringArray()
	var rest := t.strip_edges()
	while rest != "":
		if _line_count(rest) <= MAX_LINES:
			out.append(rest)
			break
		var words := rest.split(" ")
		var fit := ""
		var n := 0
		for w in words:
			var trial := w if fit == "" else fit + " " + w
			if _line_count(trial) > MAX_LINES:
				break
			fit = trial
			n += 1
		if n == 0:
			out.append(rest)
			break
		var cut := fit.length()
		for mark in [". ", "? ", "! ", "; ", ", ", " - "]:
			var at := fit.rfind(mark)
			if at > fit.length() * 0.45:
				cut = at + mark.length() - 1
				break
		out.append(fit.substr(0, cut).strip_edges())
		rest = rest.substr(cut).strip_edges()
	return out


func _fit_box(lines: int) -> void:
	var h := lines * _font.get_height(FONT_SIZE) + PAD_Y * 2.0 + 4.0
	_box.offset_top = -BOTTOM - h


func _show(line: String, thought: bool, color: Color) -> void:
	_box_style.bg_color = THINK_BG if thought else SAY_BG
	_text.add_theme_color_override("font_color", color)
	_next.add_theme_color_override("font_color", color)
	line = _wrap(line)
	_fit_box(line.count("\n") + 1)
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
	_fit_box(options.size())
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
