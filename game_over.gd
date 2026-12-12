extends Control

const TITLE_TEXT := "GAME OVER"
const PUNISHMENT_TEXT := "Lying means punishment."
const SUBTITLE_TEXT := "Press if True"
const BUTTON_TEXT := "MAIN MENU"
const CLICK_SOUND_PATH := "res://Audio/button-click.mp3"

const TITLE_SIZE := 110
const PUNISHMENT_SIZE := 34
const SUBTITLE_SIZE := 22
const BUTTON_SIZE := 26

const BACKGROUND_COLOR := Color(0.0, 0.0, 0.0)
const TITLE_COLOR := Color(0.9, 0.88, 0.85)
const PUNISHMENT_COLOR := Color(0.55, 0.06, 0.08)
const SUBTITLE_COLOR := Color(0.45, 0.42, 0.42)
const BUTTON_TEXT_COLOR := Color(0.75, 0.72, 0.7)
const BUTTON_HOVER_COLOR := Color(1.0, 0.93, 0.9)
const BLOOD_DARK := Color(0.3, 0.02, 0.04)
const BLOOD_BRIGHT := Color(0.75, 0.07, 0.09)
const FILL_IDLE := Color(0.03, 0.0, 0.005, 0.6)
const FILL_HOVER := Color(0.2, 0.012, 0.025, 0.9)

@export_file("*.tscn") var main_menu_path: String = ""
@export var main_menu_scene: PackedScene
@export_range(0.0, 10.0, 0.1) var initial_delay: float = 1.0
@export_range(0.0, 10.0, 0.1) var fade_time: float = 2.0
@export_range(0.0, 10.0, 0.1) var step_delay: float = 1.2
@export_range(0.0, 5.0, 0.1) var leave_fade_time: float = 1.0

@onready var background := get_node_or_null("Background") as ColorRect
@onready var center_container := get_node_or_null("CenterContainer") as CenterContainer
@onready var box := get_node_or_null("CenterContainer/VBoxContainer") as VBoxContainer
@onready var title := get_node_or_null("CenterContainer/VBoxContainer/GameOverTitle") as Label
@onready var punishment := get_node_or_null("CenterContainer/VBoxContainer/PunishmentText") as Label
@onready var subtitle := get_node_or_null("CenterContainer/VBoxContainer/GameOverSubtitle") as Label
@onready var menu_button := get_node_or_null("CenterContainer/VBoxContainer/MainMenuButton") as Button

var button_style: StyleBoxFlat
var hover_tween: Tween
var fade_layer: ColorRect
var click_player: AudioStreamPlayer
var leaving: bool = false


func _ready() -> void:
	if title == null or punishment == null or subtitle == null or menu_button == null or box == null:
		push_error("GameOver: a node from the expected tree is missing or has the wrong type.")
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_configure_layout()
	_style_labels()
	_style_button()
	_create_fade_layer()
	_create_click_player()
	_connect_signals()
	_update_layout()
	_play_intro()


func _configure_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if background != null:
		background.color = BACKGROUND_COLOR
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if center_container != null:
		center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center_container.use_top_left = false
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)


func _style_label(label: Label, text: String, font_size: int, color: Color) -> void:
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if label.label_settings != null:
		label.label_settings.font_size = font_size
		label.label_settings.font_color = color
	label.modulate.a = 0.0


func _style_labels() -> void:
	_style_label(title, TITLE_TEXT, TITLE_SIZE, TITLE_COLOR)
	_style_label(punishment, PUNISHMENT_TEXT, PUNISHMENT_SIZE, PUNISHMENT_COLOR)
	_style_label(subtitle, SUBTITLE_TEXT, SUBTITLE_SIZE, SUBTITLE_COLOR)
	var spaced := FontVariation.new()
	spaced.base_font = title.get_theme_font("font")
	spaced.spacing_glyph = 12
	title.add_theme_font_override("font", spaced)
	title.add_theme_color_override("font_shadow_color", Color(0.4, 0.02, 0.04, 0.5))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 3)


func _style_button() -> void:
	button_style = StyleBoxFlat.new()
	button_style.bg_color = FILL_IDLE
	button_style.border_color = BLOOD_DARK
	button_style.set_border_width_all(2)
	button_style.set_corner_radius_all(2)
	button_style.set_content_margin_all(14)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		menu_button.add_theme_stylebox_override(style_name, button_style)
	menu_button.add_theme_color_override("font_color", BUTTON_TEXT_COLOR)
	menu_button.add_theme_color_override("font_hover_color", BUTTON_HOVER_COLOR)
	menu_button.add_theme_color_override("font_pressed_color", BUTTON_HOVER_COLOR)
	menu_button.add_theme_color_override("font_focus_color", BUTTON_HOVER_COLOR)
	menu_button.add_theme_color_override("font_disabled_color", BUTTON_TEXT_COLOR)
	menu_button.add_theme_font_size_override("font_size", BUTTON_SIZE)
	menu_button.text = BUTTON_TEXT
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_button.custom_minimum_size = Vector2(300.0, 64.0)
	menu_button.focus_mode = Control.FOCUS_ALL
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	menu_button.modulate.a = 0.0
	menu_button.disabled = true


func _create_fade_layer() -> void:
	fade_layer = ColorRect.new()
	fade_layer.name = "FadeLayer"
	fade_layer.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_layer)
	fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _create_click_player() -> void:
	if not ResourceLoader.exists(CLICK_SOUND_PATH):
		push_warning("GameOver: click sound not found at %s." % CLICK_SOUND_PATH)
		return
	var stream := load(CLICK_SOUND_PATH) as AudioStream
	if stream == null:
		push_warning("GameOver: the file at %s is not a valid audio stream." % CLICK_SOUND_PATH)
		return
	click_player = AudioStreamPlayer.new()
	click_player.name = "ClickPlayer"
	click_player.stream = stream
	add_child(click_player)


func _connect_signals() -> void:
	get_viewport().size_changed.connect(_update_layout)
	menu_button.pressed.connect(_on_main_menu_pressed)
	menu_button.mouse_entered.connect(_on_button_hover.bind(true))
	menu_button.mouse_exited.connect(_on_button_hover.bind(false))
	menu_button.focus_entered.connect(_on_button_hover.bind(true))
	menu_button.focus_exited.connect(_on_button_hover.bind(false))
	menu_button.resized.connect(_update_pivot)


func _update_layout() -> void:
	var view := get_viewport_rect().size
	if center_container != null:
		center_container.position = Vector2.ZERO
		center_container.size = view
	box.custom_minimum_size.x = view.x
	var scale_factor := clampf(view.y / 1080.0, 0.5, 1.5)
	title.add_theme_font_size_override("font_size", int(TITLE_SIZE * scale_factor))
	punishment.add_theme_font_size_override("font_size", int(PUNISHMENT_SIZE * scale_factor))
	subtitle.add_theme_font_size_override("font_size", int(SUBTITLE_SIZE * scale_factor))
	menu_button.add_theme_font_size_override("font_size", int(BUTTON_SIZE * scale_factor))
	_update_pivot()


func _update_pivot() -> void:
	menu_button.pivot_offset = menu_button.size * 0.5


func _fade_in(target: CanvasItem, duration: float) -> Tween:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, "modulate:a", 1.0, duration)
	return tween


func _play_intro() -> void:
	await get_tree().create_timer(initial_delay).timeout
	if not is_inside_tree():
		return
	await _fade_in(title, fade_time).finished
	await get_tree().create_timer(step_delay).timeout
	if not is_inside_tree():
		return
	await _fade_in(punishment, fade_time).finished
	await get_tree().create_timer(step_delay * 0.6).timeout
	if not is_inside_tree():
		return
	await _fade_in(subtitle, fade_time).finished
	await get_tree().create_timer(step_delay * 0.6).timeout
	if not is_inside_tree():
		return
	menu_button.disabled = false
	await _fade_in(menu_button, fade_time * 0.7).finished


func _on_button_hover(active: bool) -> void:
	if leaving or menu_button.disabled:
		return
	if hover_tween != null:
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	hover_tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(menu_button, "scale", Vector2.ONE * (1.05 if active else 1.0), 0.18)
	hover_tween.tween_property(button_style, "bg_color", FILL_HOVER if active else FILL_IDLE, 0.22)
	hover_tween.tween_property(button_style, "border_color", BLOOD_BRIGHT if active else BLOOD_DARK, 0.22)


func _resolve_main_menu() -> String:
	if not main_menu_path.is_empty() and ResourceLoader.exists(main_menu_path):
		return main_menu_path
	if main_menu_scene != null and not main_menu_scene.resource_path.is_empty():
		return main_menu_scene.resource_path
	var fallback := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if not fallback.is_empty() and ResourceLoader.exists(fallback):
		push_warning("GameOver: main_menu_path is not set, using the project's main scene: %s" % fallback)
		return fallback
	return ""


func _on_main_menu_pressed() -> void:
	if leaving:
		return
	var target := _resolve_main_menu()
	if target.is_empty():
		push_error("GameOver: no Main Menu scene found. Set Main Menu Path in the Inspector.")
		return
	leaving = true
	menu_button.disabled = true
	if click_player != null:
		click_player.play()
	fade_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade := create_tween()
	fade.tween_property(fade_layer, "color:a", 1.0, leave_fade_time)
	await fade.finished
	if not is_inside_tree():
		return
	var error := get_tree().change_scene_to_file(target)
	if error != OK:
		push_error("GameOver: could not change to %s (error %d)." % [target, error])
