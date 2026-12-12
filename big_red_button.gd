
extends StaticBody3D

@export var press_distance: float = 0.06
@export var press_duration: float = 0.08
@export var return_duration: float = 0.12

@onready var button_sound: AudioStreamPlayer3D = $ButtonSound
@onready var button_mesh: MeshInstance3D = $MeshInstance3D

var original_position: Vector3
var is_animating: bool = false


func _ready() -> void:
	original_position = button_mesh.position


func press() -> void:
	if is_animating:
		return

	is_animating = true

	if button_sound.stream != null:
		button_sound.play()

	var tween := create_tween()
	tween.tween_property(
		button_mesh,
		"position:y",
		original_position.y - press_distance,
		press_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		button_mesh,
		"position:y",
		original_position.y,
		return_duration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished
	is_animating = false
