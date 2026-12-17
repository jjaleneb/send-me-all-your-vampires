class_name DialogueUI
extends CanvasLayer
## Shared dialogue presentation.
##   say(speaker, line)   - spoken line in the bottom box, shown as Name: line.
##   think(speaker, line) - inner thought in the same box, in italics.
## The box border takes the speaker's color from scripts/characters.gd.
## Both typewrite, then wait for [E] / Space / click.

const CAST := preload("res://scripts/characters.gd")
const CHARS_PER_SEC := 38.0
const BOX_BG := Color(0.07, 0.09, 0.1, 0.88)
const TEXT := Color(0.92, 0.94, 0.94)
const THOUGHT_TEXT := Color(0.8, 0.85, 0.87)

var _box: PanelContainer
var _box_style: StyleBoxFlat
var _text: RichTextLabel
var _next: Label
var _prompt: Label
var _italic: Font
var _regular: Font
var _typing := false
var _waiting := false
var _accept_after := 0

signal _advanced


func _ready() -> void:
	layer = 10
	_regular = _font("res://art/fonts/FiraSans-Regular.ttf")
	_italic = _font("res://art/fonts/FiraSans-Italic.ttf")
	_build()


func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	var f := FontFile.new()
	f.load_dynamic_font(path)
	return f


func _build() -> void:
	_box = PanelContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.offset_left = -250
	_box.offset_right = 250
	_box.offset_top = -78
	_box.offset_bottom = -14
	_box_style = StyleBoxFlat.new()
	_box_style.bg_color = BOX_BG
	_box_style.set_border_width_all(2)
	_box_style.content_margin_left = 12
	_box_style.content_margin_right = 12
	_box_style.content_margin_top = 10
	_box_style.content_margin_bottom = 8
	_box.add_theme_stylebox_override("panel", _box_style)
	_box.visible = false
	add_child(_box)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_override("normal_font", _regular)
	_text.add_theme_font_override("italics_font", _italic)
	_text.add_theme_font_size_override("normal_font_size", 13)
	_text.add_theme_font_size_override("italics_font_size", 13)
	_box.add_child(_text)

	_next = Label.new()
	_next.text = "\u25be"
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_next.add_theme_font_size_override("font_size", 10)
	_next.visible = false
	_box.add_child(_next)

	_prompt = Label.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_prompt.offset_left = -200
	_prompt.offset_right = -12
	_prompt.offset_top = 10
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt.add_theme_font_override("font", _regular)
	_prompt.add_theme_font_size_override("font_size", 10)
	_prompt.add_theme_color_override("font_color", Color(0.72, 0.78, 0.8))
	add_child(_prompt)


func _unhandled_input(event: InputEvent) -> void:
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


## Spoken line.
func say(speaker: String, line: String) -> void:
	await _show(speaker, line, false)


## Inner thought: same box, italic text.
func think(speaker: String, line: String) -> void:
	await _show(speaker, line, true)


func _show(speaker: String, line: String, thought: bool) -> void:
	var c: Color = CAST.color_of(speaker)
	# keep very dark colors readable as a border against the dark box
	_box_style.border_color = c if c.get_luminance() > 0.12 else c.lightened(0.35)
	_next.add_theme_color_override("font_color", _box_style.border_color)
	var prefix_len := 0
	var bb := ""
	if thought:
		_text.add_theme_color_override("default_color", THOUGHT_TEXT)
		bb = "[i]%s[/i]" % _escape(line)
	else:
		_text.add_theme_color_override("default_color", TEXT)
		var prefix := "%s: " % speaker
		prefix_len = prefix.length()
		bb = "[color=#%s]%s[/color]%s" % [_box_style.border_color.to_html(false), _escape(prefix), _escape(line)]
	_box.visible = true
	_next.visible = false
	_text.text = bb
	_text.visible_characters = prefix_len
	_accept_after = Time.get_ticks_msec() + 200
	_typing = true
	var shown := float(prefix_len)
	var total := _text.get_total_character_count()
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


func _escape(t: String) -> String:
	return t.replace("[", "[lb]")


func prompt(text: String) -> void:
	_prompt.text = text
