extends Node3D
## Chapter 1: the cemetery. Slow push-in on Jackson's headstone,
## then the cigarette that the wind won't let her light.

signal finished

enum Step { INTRO, READY_1, BUSY, READY_2, DONE }

const CAM_START := Vector3(1.4, 1.55, 7.6)
const CAM_END := Vector3(0.9, 1.35, 4.6)
const CAM_TARGET := Vector3(-0.35, 0.9, 0.0)
const PUSH_TIME := 30.0
const DIALOGUE_UI := preload("res://scenes/shared/dialogue_ui.gd")

@onready var builder: Node3D = $Set
@onready var camera: Camera3D = $PixelView/SubViewport/Camera3D
@onready var jayden: Sprite3D = $Jayden
@onready var flame: OmniLight3D = $Jayden/Flame
@onready var flame_mesh: MeshInstance3D = $Jayden/Flame/Ember

var step := Step.INTRO
var ui
var _flicker := 0.0


func _ready() -> void:
	ui = DIALOGUE_UI.new()
	add_child(ui)
	_set_flame(false)
	camera.look_at_from_position(CAM_START, CAM_TARGET)
	var push := create_tween()
	push.tween_method(_move_camera, 0.0, 1.0, PUSH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(1.5).timeout
	await ui.think("Jayden", "Jackson Tavern.")
	await ui.think("Jayden", "He never would've wanted to be buried here.")
	await ui.think("Jayden", "Not like all of him's even down there.")
	step = Step.READY_1
	ui.prompt("[E]  light a cigarette")


func _move_camera(t: float) -> void:
	camera.look_at_from_position(CAM_START.lerp(CAM_END, t), CAM_TARGET)


func _process(delta: float) -> void:
	if flame.visible:
		_flicker += delta * 18.0
		flame.light_energy = 1.4 + sin(_flicker) * 0.25 + randf() * 0.3


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	match step:
		Step.READY_1:
			get_viewport().set_input_as_handled()
			_first_try()
		Step.READY_2:
			get_viewport().set_input_as_handled()
			_second_try()


func _first_try() -> void:
	step = Step.BUSY
	ui.prompt("")
	_set_flame(true)
	await ui.say("Jayden", "Fuck you.")
	await _blow_out(1.0)
	await ui.think("Jayden", "Of course.")
	step = Step.READY_2
	ui.prompt("[E]  try again")


func _second_try() -> void:
	step = Step.BUSY
	ui.prompt("")
	_set_flame(true)
	await get_tree().create_timer(1.1).timeout
	await _blow_out(1.4)
	await get_tree().create_timer(0.6).timeout
	await ui.think("Jackson", "Fuck you too, Jayde.")
	await ui.think("Jayden", "...Yeah. Sounds about right.")
	step = Step.DONE
	GameState.set_flag(&"ch1_cemetery_visited")
	finished.emit()
	await get_tree().create_timer(1.2).timeout
	SceneChanger.go("res://scenes/ch1/ranch.tscn")


func _blow_out(strength: float) -> void:
	builder.gust(strength)
	await get_tree().create_timer(0.3).timeout
	_set_flame(false)


func _set_flame(on: bool) -> void:
	flame.visible = on
	flame_mesh.visible = on
