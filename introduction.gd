extends Control

const SENTENCES: Array[String] = [
	"Have you ever been questioned in the dark?",
	"Have you ever been punished for wrong answer?",
	"How do you react if there is stranger in front of you?",
	"What if you can't see his face?",
	"Press if you think it is correct",
	"Do not press if you think it is not",
]

const FONT_SIZE := 32

@export var game_scene: PackedScene
@export_range(0.0, 10.0, 0.1) var fade_in_time: float = 1.5
@export_range(0.0, 20.0, 0.1) var hold_time: float = 5.0
@export_range(0.0, 10.0, 0.1) var fade_out_time: float = 1.5
@export_range(0.0, 5.0, 0.1) var gap_time: float = 0.3
@export_range(0.0, 5.0, 0.1) var final_wait_time: float = 0.5

@onready var background := get_node_or_null("Background") as ColorRect
@onready var center_container := get_node_or_null("CenterContainer") as CenterContainer
@onready var intro_text := get_node_or_null("CenterContainer/IntroText") as Label


func _ready() -> void:
	if intro_text == null:
		push_error("Introduction: CenterContainer/IntroText was not found or is not a Label.")
		return
	_configure_layout()
	get_viewport().size_changed.connect(_update_text_width)
	intro_text.modulate.a = 0.0
	intro_text.text = ""
	_run_sequence()


func _configure_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if background != null:
		background.color = Color.BLACK
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if center_container != null:
		center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center_container.use_top_left = false
	intro_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	intro_text.clip_text = false
	intro_text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	intro_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	intro_text.add_theme_font_size_override("font_size", FONT_SIZE)
	if intro_text.label_settings != null:
		intro_text.label_settings.font_size = FONT_SIZE
	_update_text_width()


func _update_text_width() -> void:
	if intro_text == null:
		return
	intro_text.custom_minimum_size.x = get_viewport_rect().size.x


func _run_sequence() -> void:
	for i in SENTENCES.size():
		await _show_sentence(SENTENCES[i])
		if not is_inside_tree():
			return
		var is_last := i == SENTENCES.size() - 1
		await get_tree().create_timer(final_wait_time if is_last else gap_time).timeout
		if not is_inside_tree():
			return
	_start_game()


func _show_sentence(sentence: String) -> void:
	intro_text.text = sentence
	intro_text.modulate.a = 0.0
	var fade_in := create_tween()
	fade_in.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_in.tween_property(intro_text, "modulate:a", 1.0, fade_in_time)
	await fade_in.finished
	if not is_inside_tree():
		return
	await get_tree().create_timer(hold_time).timeout
	if not is_inside_tree():
		return
	var fade_out := create_tween()
	fade_out.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_out.tween_property(intro_text, "modulate:a", 0.0, fade_out_time)
	await fade_out.finished


func _start_game() -> void:
	if game_scene == null:
		push_error("Introduction: game_scene is not assigned. Drag game.tscn into the Game Scene property.")
		return
	get_tree().change_scene_to_packed(game_scene)
