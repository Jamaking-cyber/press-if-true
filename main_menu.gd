extends Control

const SHADER_CODE := """
shader_type canvas_item;

uniform vec3 tint : source_color = vec3(0.4, 0.0, 0.03);
uniform float flicker = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 centered = UV - 0.5;
	float dist = length(centered * vec2(1.0, 0.85));
	float vignette = smoothstep(0.2, 0.85, dist);
	float grain = hash(UV * vec2(1920.0, 1080.0) + vec2(fract(TIME) * 100.0));
	float alpha = clamp(vignette * 0.9 + grain * 0.07 + flicker * 0.03, 0.0, 1.0);
	vec3 color = tint * vignette * (0.35 + flicker * 0.25);
	COLOR = vec4(color, alpha);
}
"""

const TITLE_TEXT := "PRESS IF TRUE"
const BUTTON_TEXT := "PLAY"
const BACKGROUND_COLOR := Color(0.012, 0.006, 0.009)
const TEXT_COLOR := Color(0.82, 0.8, 0.78)
const TEXT_HOVER := Color(1.0, 0.93, 0.9)
const BLOOD_DARK := Color(0.32, 0.02, 0.04)
const BLOOD_BRIGHT := Color(0.78, 0.07, 0.09)
const FILL_IDLE := Color(0.04, 0.0, 0.008, 0.55)
const FILL_HOVER := Color(0.22, 0.015, 0.03, 0.85)

@export var game_scene: PackedScene
@export var version_text: String = "v0.1.0"
@export_range(0.0, 5.0, 0.1) var fade_in_time: float = 1.4
@export_range(0.0, 5.0, 0.1) var fade_out_time: float = 1.0

@onready var background := get_node_or_null("Background") as Control
@onready var menu_container := get_node_or_null("MenuContainer") as Control
@onready var title := get_node_or_null("MenuContainer/MenuItems/GameTitle") as Label
@onready var play_button := get_node_or_null("MenuContainer/MenuItems/PlayButton") as Button
@onready var click_sound := get_node_or_null("ClickSound") as AudioStreamPlayer

var title_font: FontVariation
var title_settings: LabelSettings
var button_style: StyleBoxFlat
var vignette: ColorRect
var fade_layer: ColorRect
var version_label: Label
var hover_tween: Tween
var flicker_tween: Tween
var starting: bool = false
var elapsed: float = 0.0
var flicker_countdown: float = 3.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if click_sound == null:
		push_warning("MainMenu: ClickSound was not found or is not an AudioStreamPlayer.")
	_style_background()
	_style_title()
	_style_button()
	_create_version_label()
	_create_vignette()
	_create_fade_layer()
	_connect_signals()
	_update_layout()
	_play_intro()


func _process(delta: float) -> void:
	elapsed += delta
	if vignette != null:
		var level := 0.5 + 0.5 * sin(elapsed * 9.0) * sin(elapsed * 2.3 + 1.0)
		(vignette.material as ShaderMaterial).set_shader_parameter("flicker", level)
	if starting or title == null:
		return
	flicker_countdown -= delta
	if flicker_countdown <= 0.0:
		flicker_countdown = randf_range(2.5, 7.0)
		_flicker_title()


func _style_background() -> void:
	if background is ColorRect:
		(background as ColorRect).color = BACKGROUND_COLOR


func _style_title() -> void:
	if title == null:
		push_warning("MainMenu: GameTitle was not found or is not a Label.")
		return
	var base := SystemFont.new()
	base.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "Serif"])
	base.font_weight = 600
	title_font = FontVariation.new()
	title_font.base_font = base
	title_settings = LabelSettings.new()
	title_settings.font = title_font
	title_settings.font_color = TEXT_COLOR
	title_settings.shadow_color = Color(BLOOD_BRIGHT, 0.45)
	title_settings.shadow_size = 12
	title_settings.shadow_offset = Vector2.ZERO
	title.label_settings = title_settings
	title.text = TITLE_TEXT
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var glow := create_tween().set_loops()
	glow.tween_property(title_settings, "shadow_color:a", 0.15, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glow.tween_property(title_settings, "shadow_color:a", 0.5, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _style_button() -> void:
	if play_button == null:
		push_warning("MainMenu: PlayButton was not found or is not a Button.")
		return
	button_style = StyleBoxFlat.new()
	button_style.bg_color = FILL_IDLE
	button_style.border_color = BLOOD_DARK
	button_style.set_border_width_all(2)
	button_style.set_corner_radius_all(2)
	button_style.set_content_margin_all(12)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		play_button.add_theme_stylebox_override(style_name, button_style)
	play_button.add_theme_color_override("font_color", TEXT_COLOR)
	play_button.add_theme_color_override("font_hover_color", TEXT_HOVER)
	play_button.add_theme_color_override("font_pressed_color", TEXT_HOVER)
	play_button.add_theme_color_override("font_focus_color", TEXT_HOVER)
	play_button.add_theme_color_override("font_disabled_color", TEXT_COLOR)
	var button_font := FontVariation.new()
	button_font.base_font = title_font.base_font if title_font != null else SystemFont.new()
	button_font.spacing_glyph = 8
	play_button.add_theme_font_override("font", button_font)
	play_button.text = BUTTON_TEXT
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.focus_mode = Control.FOCUS_ALL
	play_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _create_version_label() -> void:
	version_label = Label.new()
	version_label.name = "VersionLabel"
	version_label.text = version_text
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_label.add_theme_color_override("font_color", Color(0.5, 0.45, 0.45, 0.55))
	version_label.add_theme_font_size_override("font_size", 14)
	add_child(version_label)
	version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	version_label.offset_top = -40.0
	version_label.offset_bottom = -12.0


func _create_vignette() -> void:
	var shader := Shader.new()
	shader.code = SHADER_CODE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	vignette = ColorRect.new()
	vignette.name = "VignetteOverlay"
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = shader_material
	add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _create_fade_layer() -> void:
	fade_layer = ColorRect.new()
	fade_layer.name = "FadeLayer"
	fade_layer.color = Color.BLACK
	fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_layer)
	fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _connect_signals() -> void:
	get_viewport().size_changed.connect(_update_layout)
	if play_button == null:
		return
	if not play_button.pressed.is_connected(_on_play_button_pressed):
		play_button.pressed.connect(_on_play_button_pressed)
	play_button.mouse_entered.connect(_on_button_hover.bind(true))
	play_button.mouse_exited.connect(_on_button_hover.bind(false))
	play_button.focus_entered.connect(_on_button_hover.bind(true))
	play_button.focus_exited.connect(_on_button_hover.bind(false))
	play_button.button_down.connect(_on_button_down)
	play_button.button_up.connect(_on_button_up)
	play_button.resized.connect(_update_pivot)


func _update_layout() -> void:
	var view := get_viewport_rect().size
	if title != null and title_settings != null:
		var font_size := int(clampf(minf(view.y * 0.13, view.x * 0.075), 40.0, 170.0))
		title_settings.font_size = font_size
		title_font.spacing_glyph = int(font_size * 0.08)
		title_settings.shadow_size = maxi(int(font_size * 0.12), 6)
	if play_button != null:
		var button_font_size := int(clampf(view.y * 0.034, 20.0, 40.0))
		play_button.add_theme_font_size_override("font_size", button_font_size)
		play_button.custom_minimum_size = Vector2(
			clampf(view.x * 0.18, 200.0, 380.0),
			clampf(view.y * 0.085, 52.0, 92.0)
		)
		_update_pivot()


func _update_pivot() -> void:
	if play_button != null:
		play_button.pivot_offset = play_button.size * 0.5


func _play_intro() -> void:
	if menu_container != null:
		menu_container.modulate.a = 0.0
	fade_layer.color.a = 1.0
	var intro := create_tween().set_parallel(true)
	intro.tween_property(fade_layer, "color:a", 0.0, fade_in_time)
	if menu_container != null:
		intro.tween_property(menu_container, "modulate:a", 1.0, fade_in_time).set_delay(0.4)


func _flicker_title() -> void:
	if flicker_tween != null:
		flicker_tween.kill()
	title.modulate.a = 1.0
	flicker_tween = create_tween()
	flicker_tween.tween_property(title, "modulate:a", 0.25, 0.04)
	flicker_tween.tween_property(title, "modulate:a", 1.0, 0.05)
	flicker_tween.tween_property(title, "modulate:a", 0.5, 0.03)
	flicker_tween.tween_property(title, "modulate:a", 1.0, 0.07)


func _on_button_hover(active: bool) -> void:
	if starting or play_button.disabled:
		return
	if hover_tween != null:
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	hover_tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(play_button, "scale", Vector2.ONE * (1.06 if active else 1.0), 0.18)
	hover_tween.tween_property(button_style, "bg_color", FILL_HOVER if active else FILL_IDLE, 0.22)
	hover_tween.tween_property(button_style, "border_color", BLOOD_BRIGHT if active else BLOOD_DARK, 0.22)


func _on_button_down() -> void:
	if starting:
		return
	if hover_tween != null:
		hover_tween.kill()
	hover_tween = create_tween()
	hover_tween.tween_property(play_button, "scale", Vector2.ONE * 0.96, 0.06)


func _on_button_up() -> void:
	if starting:
		return
	if hover_tween != null:
		hover_tween.kill()
	var target := 1.06 if play_button.is_hovered() else 1.0
	hover_tween = create_tween()
	hover_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(play_button, "scale", Vector2.ONE * target, 0.14)


func _wait_for_click_sound() -> void:
	if click_sound == null or click_sound.stream == null:
		return
	var limit := click_sound.stream.get_length() + 1.0
	var waited := 0.0
	while click_sound.playing and waited < limit and is_inside_tree():
		await get_tree().process_frame
		waited += get_process_delta_time()


func _on_play_button_pressed() -> void:
	if starting:
		return
	if game_scene == null:
		push_error("MainMenu: game_scene is not assigned. Drag game.tscn into the Game Scene property.")
		return
	starting = true
	play_button.disabled = true
	fade_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	if click_sound != null:
		click_sound.play()
	var fade := create_tween()
	fade.tween_property(fade_layer, "color:a", 1.0, fade_out_time)
	await fade.finished
	await _wait_for_click_sound()
	if not is_inside_tree():
		return
	get_tree().change_scene_to_packed(game_scene)
