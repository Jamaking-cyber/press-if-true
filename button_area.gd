
extends Area3D


func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	pass


func _on_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			print("BUTTON PRESSED!")
