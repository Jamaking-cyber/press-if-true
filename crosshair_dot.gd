
extends ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(8, 8)
	position = get_viewport_rect().size / 2.0 - Vector2(4, 4)
	color = Color.WHITE
