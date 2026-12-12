extends Control

const SPEAKER_TEXT := "STRANGER"
const SUBTITLE_ONE := "You answered everything correctly..."
const SUBTITLE_TWO := "But did you really understand the rules?"
const TITLE_TEXT := "THE END"
const TAGLINE_TEXT := "Press if True"

const TITLE_SIZE := 96
const SPEAKER_SIZE := 22
const SUBTITLE_SIZE := 40
const TAGLINE_SIZE := 30
const TITLE_BOX_HEIGHT := 140.0
const TAGLINE_BOX_HEIGHT := 200.0
const SUBTITLE_ONE_BOX_HEIGHT := 168.0
const SUBTITLE_TWO_BOX_HEIGHT := 168.0
const SPEAKER_ABOVE_ONE_HEIGHT := 236.0
const SPEAKER_ABOVE_TWO_HEIGHT := 60.0

const START_BACKGROUND := Color(0.035, 0.035, 0.04)
const TITLE_COLOR := Color(0.9, 0.88, 0.85)
const SPEAKER_COLOR := Color(0.5, 0.1, 0.12, 0.85)
const SUBTITLE_COLOR := Color(0.8, 0.82, 0.84)
const SUBTITLE_SHADOW := Color(0.25, 0.02, 0.04, 0.7)
const TAGLINE_COLOR := Color(0.55, 0.5, 0.5)

@export var auto_start: bool = true
@export_range(0.0, 10.0, 0.1) var silence_time: float = 3.0
@export_range(0.0, 10.0, 0.1) var subtitle_fade_time: float = 1.5
@export_range(0.0, 10.0, 0.1) var subtitle_one_hold: float = 3.0
@export_range(0.0, 10.0, 0.1) var subtitle_two_hold: float = 3.0
@export_range(0.0, 5.0, 0.1) var subtitle_gap: float = 0.5
@export_range(0.0, 10.0, 0.1) var black_fade_time: float = 3.0
@export_range(0.0, 10.0, 0.1) var title_fade_time: float = 3.0
@export_range(0.0, 10.0, 0.1) var tagline_delay: float = 1.2
@export_range(0.0, 10.0, 0.1) var tagline_fade_time: float = 2.0

@onready var background := get_node_or_null("Background") as ColorRect
@onready var center_container := get_node_or_null("CenterContainer") as CenterContainer
@onready var ending_text := get_node_or_null("CenterContainer/EndingText") as Label
@onready var subtitle := get_node_or_null("CenterContainer/Subtitle") as Label
@onready var subtitle_two := get_node_or_null("CenterContainer/Subtitle2") as Label

var running: bool = false


func _ready() -> void:
	if ending_text == null or subtitle == null or subtitle_two == null:
		push_error("Ending: EndingText, Subtitle or Subtitle2 was not found under CenterContainer or is not a Label.")
		return
	_configure_layout()
	get_viewport().size_changed.connect(_update_layout)
	if auto_start:
		start_ending()


func _configure_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if background != null:
		background.color = START_BACKGROUND
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if center_container != null:
		center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center_container.use_top_left = false
	for label in [ending_text, subtitle, subtitle_two]:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = false
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.text = ""
		label.modulate.a = 0.0
	_style_subtitle_one()
	_style_subtitle_two()
	_style_speaker(true)
	_update_layout()


func _update_layout() -> void:
	var view := get_viewport_rect().size
	if center_container != null:
		center_container.position = Vector2.ZERO
		center_container.size = view
	for label in [ending_text, subtitle, subtitle_two]:
		if label != null:
			label.custom_minimum_size.x = view.x


func _apply_style(label: Label, font_size: int, color: Color, vertical: VerticalAlignment, box_height: float) -> void:
	label.vertical_alignment = vertical
	label.custom_minimum_size.y = box_height
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if label.label_settings != null:
		label.label_settings.font_size = font_size
		label.label_settings.font_color = color


func _add_shadow(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color", SUBTITLE_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)


func _style_subtitle_one() -> void:
	_apply_style(subtitle, SUBTITLE_SIZE, SUBTITLE_COLOR, VERTICAL_ALIGNMENT_TOP, SUBTITLE_ONE_BOX_HEIGHT)
	_add_shadow(subtitle)


func _style_subtitle_two() -> void:
	_apply_style(subtitle_two, SUBTITLE_SIZE, SUBTITLE_COLOR, VERTICAL_ALIGNMENT_BOTTOM, SUBTITLE_TWO_BOX_HEIGHT)
	_add_shadow(subtitle_two)


func _style_speaker(above_first: bool) -> void:
	var vertical := VERTICAL_ALIGNMENT_TOP if above_first else VERTICAL_ALIGNMENT_BOTTOM
	var height := SPEAKER_ABOVE_ONE_HEIGHT if above_first else SPEAKER_ABOVE_TWO_HEIGHT
	_apply_style(ending_text, SPEAKER_SIZE, SPEAKER_COLOR, vertical, height)
	var variation := FontVariation.new()
	variation.base_font = ending_text.get_theme_font("font")
	variation.spacing_glyph = 10
	ending_text.add_theme_font_override("font", variation)


func _style_title() -> void:
	ending_text.remove_theme_font_override("font")
	_apply_style(ending_text, TITLE_SIZE, TITLE_COLOR, VERTICAL_ALIGNMENT_TOP, TITLE_BOX_HEIGHT)


func _style_tagline() -> void:
	_apply_style(subtitle, TAGLINE_SIZE, TAGLINE_COLOR, VERTICAL_ALIGNMENT_BOTTOM, TAGLINE_BOX_HEIGHT)
	subtitle.remove_theme_color_override("font_shadow_color")
	subtitle.remove_theme_constant_override("shadow_offset_x")
	subtitle.remove_theme_constant_override("shadow_offset_y")


func start_ending() -> void:
	if running:
		return
	if ending_text == null or subtitle == null or subtitle_two == null:
		return
	running = true
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_update_layout()
	_run_sequence()


func _fade(target: CanvasItem, alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, "modulate:a", alpha, duration)
	await tween.finished


func _fade_pair(first: CanvasItem, second: CanvasItem, alpha: float, duration: float) -> void:
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(first, "modulate:a", alpha, duration)
	tween.tween_property(second, "modulate:a", alpha, duration)
	await tween.finished


func _pause(seconds: float) -> void:
	if seconds > 0.0 and is_inside_tree():
		await get_tree().create_timer(seconds).timeout


func _flicker(target: CanvasItem) -> void:
	var tween := create_tween()
	tween.tween_property(target, "modulate:a", 0.55, 0.06)
	tween.tween_property(target, "modulate:a", 1.0, 0.08)
	tween.tween_property(target, "modulate:a", 0.8, 0.05)
	tween.tween_property(target, "modulate:a", 1.0, 0.1)


func _run_sequence() -> void:
	await _pause(silence_time)
	if not is_inside_tree():
		return
	ending_text.text = SPEAKER_TEXT
	_style_speaker(true)
	subtitle.text = SUBTITLE_ONE
	await _fade_pair(ending_text, subtitle, 1.0, subtitle_fade_time)
	if not is_inside_tree():
		return
	_flicker(subtitle)
	await _pause(subtitle_one_hold)
	if not is_inside_tree():
		return
	await _fade_pair(ending_text, subtitle, 0.0, subtitle_fade_time)
	if not is_inside_tree():
		return
	subtitle.text = ""
	await _pause(subtitle_gap)
	if not is_inside_tree():
		return
	_style_speaker(false)
	subtitle_two.text = SUBTITLE_TWO
	await _fade_pair(ending_text, subtitle_two, 1.0, subtitle_fade_time)
	if not is_inside_tree():
		return
	_flicker(subtitle_two)
	await _pause(subtitle_two_hold)
	if not is_inside_tree():
		return
	await _fade_to_black()
	if not is_inside_tree():
		return
	await _show_title()


func _fade_to_black() -> void:
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(subtitle_two, "modulate:a", 0.0, black_fade_time * 0.6)
	tween.tween_property(ending_text, "modulate:a", 0.0, black_fade_time * 0.6)
	if background != null:
		tween.tween_property(background, "color", Color.BLACK, black_fade_time)
	await tween.finished
	await _pause(0.8)


func _show_title() -> void:
	if not is_inside_tree():
		return
	subtitle_two.text = ""
	ending_text.text = TITLE_TEXT
	_style_title()
	subtitle.text = ""
	await _fade(ending_text, 1.0, title_fade_time)
	await _pause(tagline_delay)
	if not is_inside_tree():
		return
	subtitle.text = TAGLINE_TEXT
	_style_tagline()
	await _fade(subtitle, 1.0, tagline_fade_time)
