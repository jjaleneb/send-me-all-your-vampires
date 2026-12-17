extends Node3D
## Chapter 1: the cemetery (3D). Two visits:
##   arrival - Jayden's first stop home; the wind won't let her light the cigarette.
##   morning - the morning after the Lion's Den (GameState flag "cemetery_morning").
## All lines are from the Chapter 1 text.

signal finished

const CAM_START := Vector3(1.4, 1.55, 7.6)
const CAM_END := Vector3(0.9, 1.35, 4.6)
const CAM_TARGET := Vector3(-0.35, 0.9, 0.0)
const PUSH_TIME := 40.0
const DIALOGUE_UI := preload("res://scenes/shared/dialogue_ui.gd")

@onready var builder: Node3D = $Set
@onready var camera: Camera3D = $PixelView/SubViewport/Camera3D
@onready var jayden: Sprite3D = $Jayden
@onready var flame: OmniLight3D = $Jayden/Flame
@onready var flame_mesh: MeshInstance3D = $Jayden/Flame/Ember

var ui
var _flicker := 0.0


func _ready() -> void:
	ui = DIALOGUE_UI.new()
	add_child(ui)
	_set_flame(false)
	camera.look_at_from_position(CAM_START, CAM_TARGET)
	var push := create_tween()
	push.tween_method(_move_camera, 0.0, 1.0, PUSH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(1.0).timeout
	if GameState.has_flag(&"cemetery_morning"):
		await _morning()
	else:
		await _arrival()


func _move_camera(t: float) -> void:
	camera.look_at_from_position(CAM_START.lerp(CAM_END, t), CAM_TARGET)


func _process(delta: float) -> void:
	if flame.visible:
		_flicker += delta * 18.0
		flame.light_energy = 1.4 + sin(_flicker) * 0.25 + randf() * 0.3


func narrate(line: String) -> void:
	await ui.think("", line)


func _press(hint: String) -> void:
	ui.prompt(hint)
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("interact"):
			break
	ui.prompt("")


func _arrival() -> void:
	await _card("Chapter One\nHomecoming", 2.5)
	await narrate("Jayden Tavern made one rule for herself when she left her hometown for the city life and opportunity Los Angeles had to offer: I am never coming back.")
	await narrate("Turns out, she's not very great at following the rules.")
	await narrate("The cemetery is her first stop no matter how hard she tries to avoid it.")
	await narrate("It feels odd to be back here after all this time, after all she left for a reason. This town was fucking creepy.")
	await narrate("Jackson Tavern, the headstone reads. It's a shame really, he never would have wanted to be buried here.")
	await narrate("She stares at it for a moment, the words feeling almost foreign to her.")
	await narrate("All of him isn't even down there, parts of him buried deep under the dirt in the woods, not cared enough about to be uncovered.")
	await narrate("He was never supposed to stay. Neither was she.")
	await ui.say("Jayden", "Fuck you")
	await _press("[E]  light a cigarette")
	_set_flame(true)
	await get_tree().create_timer(0.9).timeout
	builder.gust(1.2)
	await get_tree().create_timer(0.3).timeout
	_set_flame(false)
	await narrate("She goes to light it, but a gust of wind puts the flame out.")
	await narrate("She chuckles bitterly. Fuck you too, she thinks he says.")
	await narrate("She sits next to the grave for a while, figuring out where she's going to spend the night.")
	await narrate("Jason is undoubtedly drunk at this hour, she could sneak in without him knowing but she'd have to face him in the morning.")
	await narrate("So her next stop is the ranch, also known as the Flores residence.")
	GameState.set_flag(&"ch1_cemetery_visited")
	finished.emit()
	SceneChanger.go("res://scenes/ch1/ranch.tscn")


func _morning() -> void:
	await narrate("The next morning, Jayden drives out to the cemetery before she opens up the shop.")
	await narrate("She stops by her mom first, like she always does, and leaves a handful of grocery store daisies that she actually paid for this time.")
	await narrate("She doesn't say much. She never has to, with her mom. The words usually just kind of pour out on their own.")
	await narrate("Then she walks the twelve rows over.")
	await narrate("Jackson Tavern, the headstone still reads. It looks exactly the same as it did the first day she came back.")
	await narrate("Same chipped corner, same dead flowers that nobody but her ever bothers to replace. She stares at it until the words start to feel foreign again.")
	await narrate("She goes to say it, the same thing she always says. Fuck you. It's easy. It's practically a greeting at this point.")
	await narrate("It doesn't come out.")
	builder.gust(0.6)
	await narrate("She stands there for a long time, hands shoved in her jacket pockets, while the wind moves through the trees at the edge of the cemetery.")
	await narrate("The woods are right there. They've always been right there.")
	await narrate("For the first time since she came home, Jayden isn't sure who she'd be talking to.")
	GameState.set_flag(&"ch1_done")
	GameState.chapter = 2
	finished.emit()
	await _end_card()
	GameState.save_game()
	SceneChanger.go("res://scenes/title.tscn", false)


func _end_card() -> void:
	await _card("End of Chapter One\nHomecoming", 3.0, false)


## Text on black. With fade_out off, the screen stays black for the scene change.
func _card(text: String, hold: float, fade_out := true) -> void:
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
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.85, 0.88, 0.9))
	bg.add_child(l)
	var t := create_tween()
	t.tween_property(bg, "modulate:a", 1.0, 1.2)
	t.tween_interval(hold)
	if fade_out:
		t.tween_property(bg, "modulate:a", 0.0, 1.0)
	await t.finished
	if fade_out:
		layer.queue_free()


func _set_flame(on: bool) -> void:
	flame.visible = on
	flame_mesh.visible = on
