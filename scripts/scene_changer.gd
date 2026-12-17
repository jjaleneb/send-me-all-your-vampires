extends CanvasLayer
## Autoloaded as `SceneChanger`. Fades to black, swaps scenes, fades back in.
## Every gameplay scene change also autosaves, so Load Game resumes at the
## start of the scene the player last reached.

const FADE_TIME := 0.8

var _black: ColorRect
var _busy := false

## For automated playthrough tests: record the requested scene instead of changing.
var test_mode := false
var last_target := ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	add_child(_black)


## Go to a scene. With autosave on, it becomes the save point.
func go(path: String, autosave := true) -> void:
	if test_mode:
		last_target = path
		return
	if _busy:
		return
	_busy = true
	_black.mouse_filter = Control.MOUSE_FILTER_STOP
	var out := create_tween()
	out.tween_property(_black, "modulate:a", 1.0, FADE_TIME)
	await out.finished
	if autosave:
		GameState.current_scene = path
		GameState.save_game()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(_black, "modulate:a", 0.0, FADE_TIME)
	await back.finished
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
