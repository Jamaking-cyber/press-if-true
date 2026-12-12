
extends Node3D

@export var mouse_sensitivity: float = 0.002
@export var vertical_limit: float = 80.0

@onready var camera: Camera3D = $PlayerCamera
@onready var interaction_ray: RayCast3D = $PlayerCamera/InteractionRay
@onready var question_manager: Node = get_node("../QuestionManager")

var vertical_rotation: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED



func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * mouse_sensitivity)
			vertical_rotation -= event.relative.y * mouse_sensitivity
			vertical_rotation = clamp(
				vertical_rotation,
				deg_to_rad(-vertical_limit),
				deg_to_rad(vertical_limit)
			)
			camera.rotation.x = vertical_rotation

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return

			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_interact()




func _interact() -> void:
	interaction_ray.force_raycast_update()

	if not interaction_ray.is_colliding():
		print("Nothing")
		return

	var collider := interaction_ray.get_collider() as Node

	if collider == null:
		return

	print(collider.name)

	if collider.name == "ButtonArea":
		var button: Node = collider

		while button != null and not button.has_method("press"):
			button = button.get_parent()

		if button != null:
			button.press()

		question_manager.press_button()
		print("Button pressed!")
