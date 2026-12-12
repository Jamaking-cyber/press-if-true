extends Node3D

enum Mode { NONE, TILT, LAUGH }

const GENERATED_META := "stranger_generated"
const FRONT := Vector3(0.0, 0.0, 1.0)
const EYE_RADIUS := 0.015
const EYE_SINK := 0.92
const UPPER_ARM := 0.68
const FOREARM := 0.62
const SHOULDER_X := 0.385
const SHOULDER_DROP := 0.18
const NECK_DROP := 0.47
const TORSO_HEIGHT := 1.1
const HIP_PIVOT_Z := -0.05
const HEAD_BOTTOM := -0.254
const HEAD_TOP := 0.228
const HEAD_PITCH_RATIO := 0.3
const HAND_LENGTH := 0.3
const BUTTON_GAP := 0.06
const CLASP_REACH := 0.26
const CLASP_GAP := 0.03
const CLASP_ROLL := 0.87
const SETTLE_TIME := 1.0

const SURFACE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform float roughness_value : hint_range(0.0, 1.0) = 0.8;
uniform float specular_value : hint_range(0.0, 1.0) = 0.08;
uniform float brightness : hint_range(0.0, 2.0) = 0.75;
uniform vec3 rim_color : source_color = vec3(0.16, 0.19, 0.25);
uniform float rim_strength = 0.08;
uniform float rim_power = 3.5;

void fragment() {
    vec3 base_color = min(COLOR.rgb, vec3(0.12));
    ALBEDO = base_color * brightness;
    ROUGHNESS = roughness_value;
    SPECULAR = specular_value;
    float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
    EMISSION = rim_color * fres * rim_strength;
}
"""

const SKIN := Color(0.075, 0.065, 0.07)
const SKIN_NECK := Color(0.035, 0.03, 0.035)
const SKIN_HAND := Color(0.055, 0.048, 0.052)
const SKIN_SHADOW := Color(0.001, 0.001, 0.002)
const SKIN_HOLLOW := Color(0.009, 0.007, 0.011)
const LIP := Color(0.018, 0.009, 0.013)
const MOUTH_DARK := Color(0.001, 0.001, 0.002)
const STUBBLE := Color(0.012, 0.01, 0.014)
const LID := Color(0.004, 0.003, 0.005)
const LID_EDGE := Color(0.001, 0.001, 0.002)
const EYE_WHITE := Color(0.009, 0.009, 0.01)
const IRIS_CENTER := Color(0.012, 0.016, 0.02)
const IRIS_EDGE := Color(0.002, 0.003, 0.004)
const BLACK := Color(0.001, 0.001, 0.001)
const HAIR := Color(0.018, 0.016, 0.019)
const BROW := Color(0.006, 0.005, 0.007)
const JACKET := Color(0.035, 0.037, 0.043)
const LAPEL := Color(0.055, 0.057, 0.065)
const SHIRT := Color(0.16, 0.16, 0.17)
const TIE := Color(0.012, 0.012, 0.015)
const TROUSERS := Color(0.025, 0.027, 0.032)
const SHOE := Color(0.012, 0.012, 0.015)
const BUTTON := Color(0.035, 0.035, 0.04)

const HEAD_KEYS := [
	Vector4(-0.254, 0.008, 0.012, 0.01),
	Vector4(-0.248, 0.04, 0.07, 0.05),
	Vector4(-0.238, 0.062, 0.115, 0.075),
	Vector4(-0.22, 0.085, 0.145, 0.105),
	Vector4(-0.19, 0.105, 0.158, 0.13),
	Vector4(-0.15, 0.124, 0.166, 0.152),
	Vector4(-0.09, 0.143, 0.176, 0.172),
	Vector4(-0.03, 0.152, 0.182, 0.185),
	Vector4(0.04, 0.155, 0.183, 0.19),
	Vector4(0.1, 0.15, 0.172, 0.188),
	Vector4(0.15, 0.135, 0.15, 0.175),
	Vector4(0.19, 0.1, 0.11, 0.14),
	Vector4(0.215, 0.05, 0.06, 0.08),
	Vector4(0.228, 0.01, 0.01, 0.01),
]

const TORSO_KEYS := [
	Vector4(-1.1, 0.31, 0.21, 0.0),
	Vector4(-0.95, 0.31, 0.2, 0.0),
	Vector4(-0.8, 0.29, 0.19, 0.002),
	Vector4(-0.62, 0.27, 0.18, 0.006),
	Vector4(-0.45, 0.295, 0.185, 0.01),
	Vector4(-0.3, 0.335, 0.195, 0.012),
	Vector4(-0.19, 0.378, 0.185, 0.004),
	Vector4(-0.12, 0.4, 0.165, -0.008),
	Vector4(-0.08, 0.372, 0.152, -0.018),
	Vector4(-0.045, 0.29, 0.135, -0.027),
	Vector4(-0.018, 0.19, 0.118, -0.034),
	Vector4(0.0, 0.135, 0.108, -0.036),
	Vector4(0.04, 0.115, 0.1, -0.038),
]

@export var faces_positive_z := true
@export var table_path: NodePath
@export var table_height := 0.7
@export var table_edge_z := 1.25
@export var hand_spacing := 0.17
@export var wrist_advance := 0.08
@export var min_lean_degrees := 8.0
@export var max_lean_degrees := 26.0
@export_range(0.0, 1.0, 0.05) var rim_strength := 0.12
@export_range(0.2, 1.5, 0.05) var skin_brightness := 0.75

@export_group("Animation")
@export var idle_enabled := true
@export_range(0.0, 60.0, 0.5) var idle_first_delay := 4.0
@export_range(1.0, 120.0, 0.5) var idle_min_interval := 6.0
@export_range(1.0, 120.0, 0.5) var idle_max_interval := 14.0
@export_range(1.0, 25.0, 0.5) var tilt_degrees := 9.0
@export_range(5.0, 45.0, 0.5) var laugh_head_back_degrees := 45.0
@export_range(1.0, 15.0, 0.5) var laugh_rock_degrees := 6.0
@export_range(0.5, 6.0, 0.1) var laugh_rock_rate := 2.4
@export_range(0.5, 10.0, 0.1) var laugh_hold_time := 2.6
@export var stop_idle_after_laugh := true

var facing := 1.0
var head_c := Vector3(0.0, 1.9, 0.0)
var neck_y := 1.43
var hem_y := 0.33
var table_y := 0.7
var table_edge := 1.25
var wrist_z := 1.28
var lean := 8.0
var torso_pose := Transform3D.IDENTITY
var head_pose := Transform3D.IDENTITY

var surface_shader: Shader
var skin_mat: ShaderMaterial
var cloth_mat: ShaderMaterial
var hair_mat: ShaderMaterial
var eye_mat: StandardMaterial3D
var iris_mat: StandardMaterial3D

var head_pitch := 0.0
var head_yaw := 0.0
var head_roll := 0.0
var head_bob := 0.0
var torso_pitch := 0.0
var torso_roll := 0.0
var laugh_weight := 0.0
var laugh_time := 0.0
var laugh_active := false
var terminal := false
var mode: Mode = Mode.NONE
var idle_timer := 0.0
var rig_ready := false
var arms_dirty := false
var hip_pivot := Vector3.ZERO
var neck_pivot := Vector3.ZERO
var torso_nodes: Array[MeshInstance3D] = []
var torso_rest: Array[Transform3D] = []
var head_nodes: Array[MeshInstance3D] = []
var head_rest: Array[Transform3D] = []
var arm_right: MeshInstance3D
var arm_left: MeshInstance3D
var last_head_key := Vector3(999.0, 999.0, 999.0)
var last_torso_key := Vector3(999.0, 999.0, 999.0)
var tilt_tween: Tween
var laugh_tween: Tween
var settle_tween: Tween


func _ready() -> void:
	facing = 1.0 if faces_positive_z else -1.0
	_clear_generated()
	_read_head_center()
	_resolve_table()
	_fit_pose()
	_create_materials()
	_build_head()
	_build_hair()
	_build_eyes()
	_build_neck()
	_build_body()
	_build_legs()
	_build_arm(1.0)
	_build_arm(-1.0)
	var original_head := get_node_or_null("Head") as Node3D
	if original_head != null:
		original_head.visible = false
	_setup_rig()


func _process(delta: float) -> void:
	if not rig_ready:
		return
	if mode == Mode.NONE and idle_enabled and not terminal:
		idle_timer -= delta
		if idle_timer <= 0.0:
			if not play_head_tilt():
				_schedule_idle()
	if laugh_active:
		_update_laugh(delta)
	_apply_pose(false)


func _setup_rig() -> void:
	torso_nodes.clear()
	torso_rest.clear()
	head_nodes.clear()
	head_rest.clear()
	hip_pivot = Vector3(0.0, hem_y, HIP_PIVOT_Z)
	neck_pivot = head_pose * (head_c + Vector3(0.0, -0.2, -0.045))
	var body := get_node_or_null("Body") as MeshInstance3D
	var body_name := "Body" if body != null else "BodyMesh"
	_register_part(body_name, torso_nodes, torso_rest)
	_register_part("Neck", torso_nodes, torso_rest)
	for part_name in ["HeadMesh", "Hair", "Eyes", "Irises"]:
		_register_part(part_name, head_nodes, head_rest)
	arm_right = get_node_or_null("Arm_R") as MeshInstance3D
	arm_left = get_node_or_null("Arm_L") as MeshInstance3D
	rig_ready = true
	idle_timer = idle_first_delay


func _register_part(part_name: String, nodes: Array[MeshInstance3D], rests: Array[Transform3D]) -> void:
	var node := get_node_or_null(part_name) as MeshInstance3D
	if node == null:
		return
	nodes.append(node)
	rests.append(node.transform)


func _schedule_idle() -> void:
	var low := minf(idle_min_interval, idle_max_interval)
	var high := maxf(idle_min_interval, idle_max_interval)
	idle_timer = randf_range(low, high)


func _to_node_space(design: Transform3D) -> Transform3D:
	if facing > 0.0:
		return design
	var mirror := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	return mirror * design * mirror


func _apply_pose(force: bool) -> void:
	var head_key := Vector3(head_pitch + head_bob, head_yaw, head_roll)
	var torso_key := Vector3(torso_pitch, torso_roll, 0.0)
	if not force and not arms_dirty and head_key == last_head_key and torso_key == last_torso_key:
		return
	last_head_key = head_key
	last_torso_key = torso_key
	var torso_rotation := Basis(Vector3.RIGHT, torso_pitch) * Basis(Vector3(0.0, 0.0, 1.0), torso_roll)
	var torso_anim := Transform3D(torso_rotation, hip_pivot - torso_rotation * hip_pivot)
	var head_rotation := Basis.from_euler(head_key)
	var head_anim := Transform3D(head_rotation, neck_pivot - head_rotation * neck_pivot)
	var torso_node_xform := _to_node_space(torso_anim)
	var head_node_xform := _to_node_space(torso_anim * head_anim)
	for i in torso_nodes.size():
		if is_instance_valid(torso_nodes[i]):
			torso_nodes[i].transform = torso_node_xform * torso_rest[i]
	for i in head_nodes.size():
		if is_instance_valid(head_nodes[i]):
			head_nodes[i].transform = head_node_xform * head_rest[i]
	var torso_active := absf(torso_pitch) > 0.00005 or absf(torso_roll) > 0.00005
	if torso_active or arms_dirty:
		_refresh_arm(arm_right, 1.0, torso_anim)
		_refresh_arm(arm_left, -1.0, torso_anim)
		arms_dirty = torso_active


func _refresh_arm(node: MeshInstance3D, side: float, torso_anim: Transform3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	var rest: Vector3 = torso_pose * Vector3(side * SHOULDER_X, neck_y - SHOULDER_DROP, 0.0)
	var shift: Vector3 = torso_anim * rest - rest
	var mesh := _make_arm_builder(side, shift).build()
	if mesh == null:
		return
	mesh.surface_set_material(0, cloth_mat)
	node.mesh = mesh


func _update_laugh(delta: float) -> void:
	laugh_time += delta
	var phase := laugh_time * TAU * laugh_rock_rate
	var amplitude := deg_to_rad(laugh_rock_degrees)
	torso_pitch = amplitude * (sin(phase) * 0.5 + 0.2) * laugh_weight
	torso_roll = amplitude * 0.18 * sin(phase * 0.5 + 0.7) * laugh_weight
	head_bob = amplitude * 0.45 * sin(phase + 1.1) * laugh_weight


func _kill_tweens() -> void:
	for tween in [tilt_tween, laugh_tween, settle_tween]:
		if tween != null and tween.is_valid():
			tween.kill()


func play_head_tilt(direction: float = 0.0, strength: float = 1.0, forced: bool = false) -> bool:
	if not rig_ready or terminal or mode == Mode.LAUGH:
		return false
	if mode == Mode.TILT and not forced:
		return false
	_kill_tweens()
	mode = Mode.TILT
	var side_sign := signf(direction)
	if is_zero_approx(side_sign):
		side_sign = 1.0 if randf() < 0.5 else -1.0
	var roll := deg_to_rad(tilt_degrees * strength * randf_range(0.8, 1.15)) * side_sign
	var yaw := -roll * 0.3
	var out_time := randf_range(1.6, 2.4)
	var hold_time := randf_range(1.0, 2.5)
	var back_time := randf_range(1.6, 2.4)
	tilt_tween = create_tween()
	tilt_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tilt_tween.set_parallel(true)
	tilt_tween.tween_property(self, "head_roll", roll, out_time)
	tilt_tween.tween_property(self, "head_yaw", yaw, out_time)
	tilt_tween.chain().tween_interval(hold_time)
	tilt_tween.chain().tween_property(self, "head_roll", 0.0, back_time)
	tilt_tween.tween_property(self, "head_yaw", 0.0, back_time)
	tilt_tween.chain().tween_callback(_finish_tilt)
	return true


func _finish_tilt() -> void:
	mode = Mode.NONE
	_schedule_idle()


func play_evil_laugh() -> void:
	if not rig_ready or laugh_active:
		return
	_kill_tweens()
	laugh_active = true
	mode = Mode.LAUGH
	laugh_time = 0.0
	laugh_weight = 0.0
	var back := deg_to_rad(laugh_head_back_degrees)
	laugh_tween = create_tween()
	laugh_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	laugh_tween.set_parallel(true)
	laugh_tween.tween_property(self, "head_pitch", -back, 1.4)
	laugh_tween.tween_property(self, "head_roll", 0.0, 0.8)
	laugh_tween.tween_property(self, "head_yaw", 0.0, 0.8)
	laugh_tween.tween_property(self, "laugh_weight", 1.0, 0.8)
	laugh_tween.chain().tween_interval(laugh_hold_time)
	laugh_tween.chain().tween_property(self, "laugh_weight", 0.0, 0.7)
	laugh_tween.tween_property(self, "head_pitch", 0.0, 1.2)
	laugh_tween.chain().tween_callback(_finish_laugh)


func _finish_laugh() -> void:
	laugh_active = false
	laugh_weight = 0.0
	torso_pitch = 0.0
	torso_roll = 0.0
	head_bob = 0.0
	mode = Mode.NONE
	if stop_idle_after_laugh:
		terminal = true
	_schedule_idle()


func stop_animation() -> void:
	terminal = true
	if not rig_ready or laugh_active:
		return
	_kill_tweens()
	mode = Mode.NONE
	settle_tween = create_tween()
	settle_tween.set_parallel(true)
	settle_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for property_name in ["head_roll", "head_yaw", "head_pitch", "head_bob", "torso_pitch", "torso_roll"]:
		settle_tween.tween_property(self, property_name, 0.0, SETTLE_TIME)


func reset_animation() -> void:
	if not rig_ready:
		return
	_kill_tweens()
	mode = Mode.NONE
	terminal = false
	laugh_active = false
	laugh_weight = 0.0
	laugh_time = 0.0
	head_pitch = 0.0
	head_yaw = 0.0
	head_roll = 0.0
	head_bob = 0.0
	torso_pitch = 0.0
	torso_roll = 0.0
	arms_dirty = true
	_apply_pose(true)
	_schedule_idle()


func _clear_generated() -> void:
	for child in get_children():
		if child.has_meta(GENERATED_META):
			remove_child(child)
			child.queue_free()


func _read_head_center() -> void:
	var head := get_node_or_null("Head") as Node3D
	if head != null:
		head_c = head.position


func _resolve_table() -> void:
	table_y = table_height
	table_edge = table_edge_z
	var target: Node = null
	if not table_path.is_empty():
		target = get_node_or_null(table_path)
	if target == null:
		var scene := get_tree().current_scene
		if scene != null:
			target = scene.find_child("Table", true, false)
	if target == null:
		return
	var candidates: Array = target.find_children("*", "GeometryInstance3D", true, false)
	if target is GeometryInstance3D:
		candidates.append(target)
	var best_box := AABB()
	var best_top := -INF
	var best_volume := 0.0
	for item in candidates:
		var geometry := item as GeometryInstance3D
		var box: AABB = geometry.global_transform * geometry.get_aabb()
		var volume := box.size.x * box.size.y * box.size.z
		var higher := box.end.y > best_top + 0.001
		var same_level := absf(box.end.y - best_top) <= 0.001
		if higher or (same_level and volume > best_volume):
			best_box = box
			best_top = box.end.y
			best_volume = volume
	if best_top == -INF:
		return
	var anchor := global_position
	table_y = to_local(Vector3(anchor.x, best_top, anchor.z)).y
	var near_a := to_local(Vector3(anchor.x, best_top, best_box.position.z)).z * facing
	var near_b := to_local(Vector3(anchor.x, best_top, best_box.end.z)).z * facing
	var edge := minf(near_a, near_b)
	if edge > 0.3:
		table_edge = edge


func _button_limit() -> float:
	var scene := get_tree().current_scene
	if scene == null:
		return INF
	var node := scene.find_child("BigRedButton", true, false)
	if node == null:
		return INF
	var near := INF
	for item in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := item as MeshInstance3D
		var box: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		var z_a := to_local(Vector3(global_position.x, box.position.y, box.position.z)).z * facing
		var z_b := to_local(Vector3(global_position.x, box.position.y, box.end.z)).z * facing
		near = minf(near, minf(z_a, z_b))
	return near


func _wrist_depth() -> float:
	var depth := table_edge + wrist_advance
	var limit := _button_limit()
	if limit < INF:
		depth = minf(depth, limit - HAND_LENGTH - BUTTON_GAP)
	return maxf(depth, table_edge - 0.12)


func _lean_pose(degrees: float) -> Transform3D:
	var pivot := Vector3(0.0, hem_y, HIP_PIVOT_Z)
	var rotation_basis := Basis(Vector3.RIGHT, deg_to_rad(degrees))
	return Transform3D(rotation_basis, pivot - rotation_basis * pivot)


func _fit_pose() -> void:
	neck_y = head_c.y - NECK_DROP
	hem_y = neck_y - TORSO_HEIGHT
	wrist_z = _wrist_depth()
	var wrist := Vector3(hand_spacing, table_y + 0.064, wrist_z)
	var shoulder_rest := Vector3(SHOULDER_X, neck_y - SHOULDER_DROP, 0.0)
	lean = min_lean_degrees
	while lean < max_lean_degrees:
		var candidate := _lean_pose(lean)
		var shoulder: Vector3 = candidate * shoulder_rest
		if (wrist - shoulder).length() <= (UPPER_ARM + FOREARM) * 0.93:
			break
		lean += 0.5
	torso_pose = _lean_pose(lean)
	var head_basis := Basis(Vector3.RIGHT, deg_to_rad(lean) * HEAD_PITCH_RATIO)
	var head_target: Vector3 = torso_pose * head_c
	head_pose = Transform3D(head_basis, head_target - head_basis * head_c)


func _create_materials() -> void:
	surface_shader = Shader.new()
	surface_shader.code = SURFACE_SHADER
	skin_mat = _surface_material(0.88, 0.06, rim_strength * 0.35, 1.15)
	cloth_mat = _surface_material(0.95, 0.15, rim_strength * 0.7, 1.0)
	hair_mat = _surface_material(0.9, 0.04, rim_strength * 0.15, 0.8)
	eye_mat = _vertex_material(0.95, 0.0)
	iris_mat = _vertex_material(0.95, 0.0)


func _surface_material(roughness: float, specular: float, rim: float, brightness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = surface_shader
	material.set_shader_parameter("roughness_value", roughness)
	material.set_shader_parameter("specular_value", specular)
	material.set_shader_parameter("rim_strength", rim)
	material.set_shader_parameter("brightness", brightness)
	return material


func _vertex_material(roughness: float, specular: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = Color.WHITE
	material.roughness = roughness
	material.metallic_specular = specular
	return material


func _install_existing(part_name: String, builder: MeshBuilder, material: Material) -> void:
	var existing := get_node_or_null(part_name)
	var node := existing as MeshInstance3D
	if node == null:
		node = MeshInstance3D.new()
		if existing == null:
			node.name = part_name
		else:
			node.name = part_name + "Mesh"
		node.set_meta(GENERATED_META, true)
		add_child(node)
	var mesh := builder.build(node.transform.affine_inverse())
	if mesh == null:
		return
	mesh.surface_set_material(0, material)
	node.mesh = mesh
	node.material_override = null
	node.set_surface_override_material(0, null)


func _add_generated(part_name: String, builder: MeshBuilder, material: Material) -> void:
	var mesh := builder.build()
	if mesh == null:
		return
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.set_meta(GENERATED_META, true)
	add_child(node)


func _shade(color: Color, factor: float) -> Color:
	return Color(color.r * factor, color.g * factor, color.b * factor)


func _floor_point(point: Vector3, min_y: float) -> Vector3:
	return Vector3(point.x, maxf(point.y, min_y), point.z)


func _gauss(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
	var nx := (x - cx) / sx
	var ny := (y - cy) / sy
	return exp(-0.5 * (nx * nx + ny * ny))


func _sample(keys: Array, y: float) -> Vector3:
	var last := keys.size() - 1
	var i := 0
	while i < last - 1:
		var next_key: Vector4 = keys[i + 1]
		if next_key.x >= y:
			break
		i += 1
	var k0: Vector4 = keys[maxi(i - 1, 0)]
	var k1: Vector4 = keys[i]
	var k2: Vector4 = keys[i + 1]
	var k3: Vector4 = keys[mini(i + 2, last)]
	var w := clampf(inverse_lerp(k1.x, k2.x, y), 0.0, 1.0)
	var v0 := Vector3(k0.y, k0.z, k0.w)
	var v1 := Vector3(k1.y, k1.z, k1.w)
	var v2 := Vector3(k2.y, k2.z, k2.w)
	var v3 := Vector3(k3.y, k3.z, k3.w)
	return v1.cubic_interpolate(v2, v0, v3, w)


func _head_exponent(y: float) -> float:
	return lerpf(2.1, 3.0, 1.0 - smoothstep(-0.17, 0.0, y))


func _ring_point(y: float, u: float) -> Vector3:
	var s := _sample(HEAD_KEYS, y)
	var pw := 2.0 / _head_exponent(y)
	var sx := sin(u)
	var cz := cos(u)
	var x := s.x * signf(sx) * pow(absf(sx), pw)
	var rz := signf(cz) * pow(absf(cz), pw)
	var z := rz * (s.y if rz >= 0.0 else s.z)
	return Vector3(x, y, z)


func _mouth_line(x: float, y: float) -> float:
	var ax := absf(x)
	var offset := y - (-0.152 - 0.1 * ax * ax)
	return exp(-pow(offset / 0.0042, 2.0)) * exp(-pow(ax / 0.052, 4.0))


func _face_disp(x: float, y: float) -> float:
	var ax := absf(x)
	var d := 0.0
	d += 0.034 * _gauss(ax, y, 0.065, 0.045, 0.055, 0.015)
	d += 0.012 * _gauss(ax, y, 0.0, 0.05, 0.03, 0.02)
	d -= 0.05 * _gauss(ax, y, 0.062, -0.012, 0.034, 0.024)
	d -= 0.01 * _gauss(ax, y, 0.06, -0.05, 0.04, 0.012)
	d += 0.02 * _gauss(ax, y, 0.0, -0.035, 0.014, 0.04)
	d += 0.05 * _gauss(ax, y, 0.0, -0.088, 0.022, 0.017)
	d += 0.026 * _gauss(ax, y, 0.032, -0.092, 0.015, 0.014)
	d -= 0.012 * _gauss(ax, y, 0.017, -0.108, 0.009, 0.006)
	d -= 0.01 * _gauss(ax, y, 0.0, -0.112, 0.034, 0.007)
	d += 0.003 * _gauss(ax, y, 0.105, -0.07, 0.035, 0.025)
	d -= 0.04 * _gauss(ax, y, 0.092, -0.125, 0.034, 0.04)
	d -= 0.02 * _gauss(ax, y, 0.145, 0.03, 0.02, 0.045)
	d -= 0.012 * _gauss(ax, y, 0.052, -0.11, 0.01, 0.03)
	d += 0.007 * _gauss(ax, y, 0.0, -0.138, 0.04, 0.006)
	d -= 0.009 * _mouth_line(x, y)
	d += 0.008 * _gauss(ax, y, 0.0, -0.165, 0.035, 0.007)
	d -= 0.014 * _gauss(ax, y, 0.0, -0.19, 0.03, 0.008)
	d += 0.024 * _gauss(ax, y, 0.0, -0.222, 0.04, 0.02)
	return d


func _ear_disp(z: float, y: float) -> float:
	return 0.03 * _gauss(z, y, -0.015, -0.04, 0.03, 0.05)


func _face_z(x: float, y: float) -> float:
	var s := _sample(HEAD_KEYS, y)
	var n := _head_exponent(y)
	var t := clampf(absf(x) / s.x, 0.0, 0.999)
	return s.y * pow(1.0 - pow(t, n), 1.0 / n) + _face_disp(x, y)


func _skin_color(x: float, y: float, front: float) -> Color:
	var ax := absf(x)
	var color := SKIN

	var cheek := _gauss(ax, y, 0.092, -0.125, 0.034, 0.04)
	var temple := _gauss(ax, y, 0.145, 0.03, 0.02, 0.045)
	var forehead := _gauss(ax, y, 0.0, 0.13, 0.11, 0.045)
	var nose_bridge := _gauss(ax, y, 0.0, -0.035, 0.018, 0.055)
	var nose_tip := _gauss(ax, y, 0.0, -0.09, 0.023, 0.018)
	var under_nose := _gauss(ax, y, 0.0, -0.115, 0.026, 0.012)
	var jaw := _gauss(ax, y, 0.0, -0.205, 0.12, 0.035)

	color = color.lerp(SKIN_HOLLOW, clampf(cheek * 0.85 + temple * 0.7, 0.0, 1.0) * front)
	color = color.lerp(SKIN_HOLLOW, forehead * 0.25 * front)
	color = color.lerp(_shade(SKIN, 1.3), nose_bridge * 0.28 * front)
	color = color.lerp(_shade(SKIN, 1.2), nose_tip * 0.3 * front)
	color = color.lerp(SKIN_SHADOW, under_nose * 0.85 * front)
	color = color.lerp(STUBBLE, jaw * 0.75 * front)

	var jaw_zone := (1.0 - smoothstep(-0.2, -0.1, y)) * (1.0 - smoothstep(0.1, 0.15, ax))
	color = color.lerp(STUBBLE, 0.5 * jaw_zone * front)

	var lips := clampf(_gauss(ax, y, 0.0, -0.138, 0.036, 0.006) + _gauss(ax, y, 0.0, -0.165, 0.032, 0.007), 0.0, 1.0)
	color = color.lerp(LIP, lips * 0.75 * front)
	color = color.lerp(MOUTH_DARK, _mouth_line(x, y) * 0.9 * front)
	color = color.lerp(MOUTH_DARK, _gauss(ax, y, 0.017, -0.108, 0.008, 0.005) * front)

	var socket := _gauss(ax, y, 0.062, -0.012, 0.04, 0.029)
	var upper_lid := _gauss(ax, y, 0.062, 0.018, 0.046, 0.018)
	var bag := _gauss(ax, y, 0.058, -0.05, 0.04, 0.016)
	var brow := _gauss(ax, y, 0.07, 0.047, 0.075, 0.022)
	var nose_side := _gauss(ax, y, 0.025, -0.065, 0.012, 0.04)
	var lower := 1.0 - smoothstep(-0.17, -0.03, y)

	var dim := clampf(socket * 1.2 + upper_lid * 0.9 + bag * 0.9 + brow * 0.65 + lower * 0.55 + nose_side * 0.3, 0.0, 0.99)
	return color.lerp(SKIN_SHADOW, dim * front)


func _eye_center(side: float) -> Vector3:
	var x := 0.062
	var y := -0.012
	return head_c + Vector3(side * x, y, _face_z(x, y) - EYE_RADIUS * EYE_SINK)


func _build_head() -> void:
	var b := MeshBuilder.new(facing, head_pose)
	var rows := 88
	var cols := 96
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for r in rows:
		var y := lerpf(HEAD_BOTTOM, HEAD_TOP, float(r) / float(rows - 1))
		for c in cols:
			var u := TAU * float(c) / float(cols)
			var p := _ring_point(y, u)
			var front := smoothstep(0.0, 0.5, cos(u))
			var side := smoothstep(0.75, 0.95, absf(sin(u)))
			p.z += _face_disp(p.x, y) * front
			p.x += signf(p.x) * _ear_disp(p.z, y) * side
			points.append(head_c + p)
			point_colors.append(_skin_color(p.x, y, front))
	b.add_grid(points, point_colors, rows, cols)
	for side in [-1.0, 1.0]:
		_add_lids(b, side)
	_add_generated("HeadMesh", b, skin_mat)


func _add_lids(b: MeshBuilder, side: float) -> void:
	var center := _eye_center(side)
	var radius := EYE_RADIUS * 1.3
	var upper := Vector3(side * 0.12, 1.0, 0.12)
	var lower := Vector3(0.0, -1.0, 0.12)
	_sphere_patch(b, center, radius, upper, deg_to_rad(90.0), LID, LID_EDGE, 20, 8)
	_sphere_patch(b, center, radius, lower, deg_to_rad(62.0), LID, LID_EDGE, 20, 6)


func _build_eyes() -> void:
	var eyes := MeshBuilder.new(facing, head_pose)
	var irises := MeshBuilder.new(facing, head_pose)
	var pitch := deg_to_rad(lean) * HEAD_PITCH_RATIO
	for side in [-1.0, 1.0]:
		var center := _eye_center(side)
		var gaze := Vector3(-side * 0.03, sin(pitch), cos(pitch)).normalized()
		_sphere_patch(eyes, center, EYE_RADIUS, FRONT, deg_to_rad(88.0), EYE_WHITE, EYE_WHITE, 20, 12)
		_sphere_patch(irises, center, EYE_RADIUS * 1.012, gaze, deg_to_rad(30.0), IRIS_CENTER, IRIS_EDGE, 20, 5)
		_sphere_patch(eyes, center, EYE_RADIUS * 1.02, gaze, deg_to_rad(11.0), BLACK, BLACK, 12, 3)
	_add_generated("Eyes", eyes, eye_mat)
	_add_generated("Irises", irises, iris_mat)


func _hairline(ang: float) -> float:
	var h := lerpf(0.105, 0.05, smoothstep(0.3, 1.4, ang))
	h = lerpf(h, -0.11, smoothstep(1.9, 2.9, ang))
	h -= 0.075 * exp(-pow((ang - 1.4) / 0.14, 2.0))
	return h


func _build_hair() -> void:
	var b := MeshBuilder.new(facing, head_pose)
	var rows := 22
	var cols := 64
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for r in rows:
		var rt := float(r) / float(rows - 1)
		for c in cols:
			var u := TAU * float(c) / float(cols)
			var ang := absf(wrapf(u, -PI, PI))
			var y := lerpf(HEAD_TOP - 0.004, _hairline(ang), rt)
			var base := _ring_point(y, u)
			var radial := Vector3(base.x, 0.0, base.z)
			var dir := radial.normalized() if radial.length() > 0.001 else FRONT
			var thick := lerpf(0.016, 0.006, pow(rt, 1.5)) + 0.0015 * sin(u * 36.0 + rt * 5.0)
			var lift := smoothstep(0.05, 0.22, y)
			var pomp := pow(maxf(cos(u), 0.0), 3.0) * sin(PI * rt) * 0.007
			var pos := base + dir * thick + Vector3(0.0, thick * 0.9 * lift + pomp * 0.6, pomp)
			points.append(head_c + pos)
			var shine := 0.75 + 0.2 * (0.5 + 0.5 * sin(u * 36.0 + rt * 6.0))
			point_colors.append(_shade(HAIR, shine))
	b.add_grid(points, point_colors, rows, cols)
	for side in [-1.0, 1.0]:
		_add_brow(b, side)
	_add_generated("Hair", b, hair_mat)


func _add_brow(b: MeshBuilder, side: float) -> void:
	var xs: Array[float] = [0.02, 0.05, 0.085, 0.115, 0.14]
	var ys: Array[float] = [0.012, 0.019, 0.031, 0.041, 0.046]
	var points: Array = []
	for i in xs.size():
		var x := xs[i]
		var y := ys[i]
		points.append(head_c + Vector3(side * x, y, _face_z(x, y) + 0.009))
	var sizes := [
		Vector2(0.012, 0.007),
		Vector2(0.014, 0.008),
		Vector2(0.014, 0.008),
		Vector2(0.011, 0.007),
		Vector2(0.005, 0.004),
	]
	_tube(b, points, sizes, BROW, 8, FRONT, 2, true, 0.8, 0.8)


func _build_neck() -> void:
	var b := MeshBuilder.new(facing)
	var start: Vector3 = torso_pose * Vector3(0.0, neck_y - 0.1, -0.036)
	var finish: Vector3 = head_pose * (head_c + Vector3(0.0, -0.2, -0.045))
	var middle := start.lerp(finish, 0.5) + Vector3(0.0, 0.0, 0.008)
	var neck_sizes := [Vector2(0.104, 0.098), Vector2(0.092, 0.088), Vector2(0.094, 0.09)]
	_tube(b, [start, middle, finish], neck_sizes, SKIN_NECK, 18, FRONT, 4)
	for side in [-1.0, 1.0]:
		var top: Vector3 = finish + Vector3(side * 0.058, 0.04, 0.075)
		var bottom: Vector3 = start + Vector3(side * 0.03, 0.1, 0.085)
		_tube(b, [top, bottom], [Vector2(0.011, 0.009), Vector2(0.01, 0.008)], SKIN_NECK.lightened(0.04), 8, FRONT, 3, true)
	_add_generated("Neck", b, skin_mat)


func _torso_exponent(dy: float) -> float:
	return lerpf(2.2, 2.7, smoothstep(-0.7, -0.15, dy))


func _torso_front(y: float, x: float) -> float:
	var dy := y - neck_y
	var shape := _sample(TORSO_KEYS, dy)
	var n := _torso_exponent(dy)
	var t := clampf(absf(x) / shape.x, 0.0, 0.985)
	return shape.z + shape.y * pow(1.0 - pow(t, n), 1.0 / n)


func _v_width(dy: float) -> float:
	return clampf((dy + 0.55) / 0.52, 0.0, 1.0) * 0.11


func _build_body() -> void:
	var b := MeshBuilder.new(facing, torso_pose)
	_add_jacket_shell(b)
	_add_collar(b)
	_add_front_details(b)
	_add_pockets(b)
	_install_existing("Body", b, cloth_mat)


func _add_jacket_shell(b: MeshBuilder) -> void:
	var rows := 40
	var cols := 40
	var top := neck_y + 0.04
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for r in rows:
		var y := lerpf(hem_y, top, float(r) / float(rows - 1))
		var dy := y - neck_y
		var shape := _sample(TORSO_KEYS, dy)
		var pw := 2.0 / _torso_exponent(dy)
		var shade := 0.8 + 0.3 * smoothstep(-1.0, -0.2, dy)
		var ripple := 1.0 - smoothstep(-0.9, -0.35, dy)
		for c in cols:
			var u := TAU * float(c) / float(cols)
			var sx := sin(u)
			var cz := cos(u)
			var x := shape.x * signf(sx) * pow(absf(sx), pw)
			var z := shape.z + shape.y * signf(cz) * pow(absf(cz), pw)
			z += 0.0035 * sin(y * 48.0 + u * 2.0) * ripple
			points.append(Vector3(x, y, z))
			point_colors.append(_shade(JACKET, shade))
	b.add_grid(points, point_colors, rows, cols)


func _add_collar(b: MeshBuilder) -> void:
	var jacket_points := [
		Vector3(0.0, neck_y - 0.08, -0.036),
		Vector3(0.0, neck_y - 0.03, -0.037),
		Vector3(0.0, neck_y + 0.012, -0.038),
	]
	var jacket_sizes := [Vector2(0.16, 0.14), Vector2(0.138, 0.128), Vector2(0.126, 0.118)]
	_tube(b, jacket_points, jacket_sizes, JACKET, 20, FRONT, 2)
	var shirt_points := [Vector3(0.0, neck_y - 0.02, -0.036), Vector3(0.0, neck_y + 0.075, -0.04)]
	_tube(b, shirt_points, [Vector2(0.12, 0.113), Vector2(0.112, 0.106)], SHIRT, 20, FRONT, 1)


func _front_strip(b: MeshBuilder, spans: Array, offset: float, color: Color) -> void:
	var cols := 5
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for item in spans:
		var span: Vector3 = item
		for c in cols:
			var x := lerpf(span.x, span.y, float(c) / float(cols - 1))
			points.append(Vector3(x, span.z, _torso_front(span.z, x) + offset))
			point_colors.append(color)
	b.add_grid(points, point_colors, spans.size(), cols, false, FRONT)


func _add_front_details(b: MeshBuilder) -> void:
	var shirt_spans: Array = []
	for i in 10:
		var dy := lerpf(-0.03, -0.55, float(i) / 9.0)
		var w := _v_width(dy)
		shirt_spans.append(Vector3(-w, w, neck_y + dy))
	_front_strip(b, shirt_spans, 0.008, SHIRT)
	var tie_dys: Array[float] = [-0.045, -0.085, -0.13, -0.25, -0.38, -0.5]
	var tie_ws: Array[float] = [0.028, 0.034, 0.026, 0.036, 0.04, 0.04]
	var tie_spans: Array = []
	for i in tie_dys.size():
		var w := maxf(minf(tie_ws[i], _v_width(tie_dys[i]) - 0.004), 0.003)
		tie_spans.append(Vector3(-w, w, neck_y + tie_dys[i]))
	_front_strip(b, tie_spans, 0.016, TIE)
	var lapel_right: Array = []
	var lapel_left: Array = []
	for i in 8:
		var t := float(i) / 7.0
		var dy := lerpf(-0.04, -0.55, t)
		var inner := _v_width(dy) + 0.003
		var outer := inner + lerpf(0.09, 0.025, t)
		lapel_right.append(Vector3(inner, outer, neck_y + dy))
		lapel_left.append(Vector3(-outer, -inner, neck_y + dy))
	_front_strip(b, lapel_right, 0.012, LAPEL)
	_front_strip(b, lapel_left, 0.012, LAPEL)
	var closure: Array = []
	for i in 5:
		var dy := lerpf(-0.55, -0.98, float(i) / 4.0)
		closure.append(Vector3(-0.004, 0.004, neck_y + dy))
	_front_strip(b, closure, 0.006, _shade(JACKET, 0.4))
	for dy in [-0.64, -0.82]:
		var y: float = neck_y + dy
		var center := Vector3(0.0, y, _torso_front(y, 0.0) + 0.008)
		_sphere_patch(b, center, 0.013, FRONT, PI * 0.5, BUTTON, BUTTON, 8, 4)


func _add_pockets(b: MeshBuilder) -> void:
	var flap_color := _shade(JACKET, 1.4)
	for item in [-1.0, 1.0]:
		var side: float = item
		var inner: float = minf(side * 0.1, side * 0.27)
		var outer: float = maxf(side * 0.1, side * 0.27)
		var flap_rows := [
			Vector3(inner, outer, neck_y - 0.86),
			Vector3(inner, outer, neck_y - 0.9),
		]
		_front_strip(b, flap_rows, 0.007, flap_color)
	var welt_rows := [
		Vector3(0.12, 0.27, neck_y - 0.31),
		Vector3(0.12, 0.27, neck_y - 0.327),
	]
	_front_strip(b, welt_rows, 0.006, flap_color)


func _build_legs() -> void:
	var b := MeshBuilder.new(facing)
	var floor_y := to_local(Vector3(global_position.x, 0.0, global_position.z)).y
	var hip_y := hem_y + 0.1
	for side in [-1.0, 1.0]:
		var hip := Vector3(side * 0.14, hip_y, -0.02)
		var knee := Vector3(side * 0.16, hip_y - 0.03, 0.78)
		var ankle := Vector3(side * 0.16, floor_y + 0.06, 0.86)
		var heel := Vector3(side * 0.16, floor_y + 0.04, 0.82)
		var toe := Vector3(side * 0.16, floor_y + 0.035, 1.1)
		_tube(b, [hip, knee], [Vector2(0.115, 0.1), Vector2(0.085, 0.082)], TROUSERS, 12, Vector3.UP, 4, true)
		_tube(b, [knee, ankle], [Vector2(0.085, 0.085), Vector2(0.058, 0.058)], TROUSERS, 12, FRONT, 4, true)
		_tube(b, [heel, toe], [Vector2(0.056, 0.04), Vector2(0.05, 0.034)], SHOE, 10, Vector3.UP, 2, true)
	_add_generated("Legs", b, cloth_mat)


func _solve_elbow(shoulder: Vector3, wrist: Vector3, side: float) -> Vector3:
	var reach := wrist - shoulder
	var dist := clampf(reach.length(), absf(UPPER_ARM - FOREARM) + 0.02, UPPER_ARM + FOREARM - 0.01)
	var dir := reach.normalized()
	var along := (UPPER_ARM * UPPER_ARM - FOREARM * FOREARM + dist * dist) / (2.0 * dist)
	var height := sqrt(maxf(UPPER_ARM * UPPER_ARM - along * along, 0.0))
	var pole := Vector3(side * 0.6, -1.0, -0.1)
	var perp := (pole - dir * pole.dot(dir)).normalized()
	return shoulder + dir * along + perp * height


func _make_arm_builder(side: float, shoulder_shift: Vector3) -> MeshBuilder:
	var shoulder: Vector3 = torso_pose * Vector3(side * SHOULDER_X, neck_y - SHOULDER_DROP, 0.0) + shoulder_shift
	var wrist := Vector3(side * hand_spacing, table_y + 0.064, wrist_z)
	var elbow := _solve_elbow(shoulder, wrist, side)
	var forearm_dir := (wrist - elbow).normalized()
	var sleeve_end := wrist - forearm_dir * 0.07
	var arm := MeshBuilder.new(facing)
	var sleeve_points := [
		shoulder + Vector3(-side * 0.03, 0.015, 0.0),
		shoulder.lerp(elbow, 0.5),
		elbow,
		elbow.lerp(sleeve_end, 0.5),
		sleeve_end,
	]
	var sleeve_sizes := [
		Vector2(0.112, 0.108),
		Vector2(0.09, 0.086),
		Vector2(0.077, 0.074),
		Vector2(0.068, 0.065),
		Vector2(0.06, 0.056),
	]
	_tube(arm, sleeve_points, sleeve_sizes, JACKET, 16, Vector3.UP, 3, true, 1.0, 0.25)
	var cuff_points := [wrist - forearm_dir * 0.1, wrist + forearm_dir * 0.015]
	_tube(arm, cuff_points, [Vector2(0.054, 0.05), Vector2(0.052, 0.048)], SHIRT, 14, Vector3.UP, 1)
	return arm


func _build_arm(side: float) -> void:
	var tag := "R" if side > 0.0 else "L"
	var shoulder: Vector3 = torso_pose * Vector3(side * SHOULDER_X, neck_y - SHOULDER_DROP, 0.0)
	var wrist := Vector3(side * hand_spacing, table_y + 0.064, wrist_z)
	var elbow := _solve_elbow(shoulder, wrist, side)
	var forearm_dir := (wrist - elbow).normalized()
	_add_generated("Arm_" + tag, _make_arm_builder(side, Vector3.ZERO), cloth_mat)
	_build_hand(side, tag, wrist, forearm_dir)


func _build_hand(side: float, tag: String, wrist: Vector3, forearm_dir: Vector3) -> void:
	var rest := table_y + 0.003
	var toward := Vector3(side * CLASP_GAP - wrist.x, 0.0, CLASP_REACH)
	var f := toward.normalized()
	var n := f.cross(Vector3.UP) * side
	var b := n * cos(CLASP_ROLL) + Vector3.UP * sin(CLASP_ROLL)
	var depth := n * sin(CLASP_ROLL) - Vector3.UP * cos(CLASP_ROLL)
	var ref := b.cross(f)
	var flat := Vector3(forearm_dir.x, 0.0, forearm_dir.z).normalized()
	var origin := Vector3(wrist.x, rest, wrist.z)
	var hand := MeshBuilder.new(facing)
	var palm_points := [
		Vector3(wrist.x, wrist.y, wrist.z) - flat * 0.05,
		origin + f * 0.05 + Vector3(0.0, 0.05, 0.0),
		origin + f * 0.12 + Vector3(0.0, 0.054, 0.0),
		origin + f * 0.19 + Vector3(0.0, 0.056, 0.0),
	]
	var palm_sizes := [Vector2(0.044, 0.036), Vector2(0.056, 0.03), Vector2(0.064, 0.027), Vector2(0.064, 0.025)]
	_tube(hand, palm_points, palm_sizes, SKIN_HAND, 12, ref, 2, true, 0.3, 0.3)
	var knuckle := origin + f * 0.19 + Vector3(0.0, 0.056, 0.0)
	var offsets: Array[float] = [0.046, 0.016, -0.015, -0.044]
	var lengths: Array[float] = [0.112, 0.124, 0.114, 0.09]
	var curl: Array[float] = [0.5, 0.45, 0.42, 0.38]
	var thickness: Array[float] = [1.0, 1.03, 0.96, 0.82]
	for i in 4:
		var root := knuckle + b * offsets[i]
		var length := lengths[i]
		var factor := thickness[i]
		var s0 := Vector2(0.0155, 0.0135) * factor
		var s1 := Vector2(0.0145, 0.0125) * factor
		var s2 := Vector2(0.0125, 0.0115) * factor
		var mid := root + f * length * 0.5 + n * length * 0.1
		var tip := root + f * length * 0.92 + n * length * curl[i] + depth * length * 0.3
		var finger_points := [
			_floor_point(root, rest + 0.013),
			_floor_point(mid, rest + 0.014),
			_floor_point(tip, rest + 0.013),
		]
		_tube(hand, finger_points, [s0, s1, s2], SKIN_HAND, 8, Vector3.UP, 2, true)
	var thumb_points := [
		origin + f * 0.03 + b * 0.05 + Vector3(0.0, 0.056, 0.0),
		origin + f * 0.09 + b * 0.074 + n * 0.004 + Vector3(0.0, 0.056, 0.0),
		origin + f * 0.15 + b * 0.076 + n * 0.01 + Vector3(0.0, 0.056, 0.0),
		origin + f * 0.2 + b * 0.068 + n * 0.018 + Vector3(0.0, 0.052, 0.0),
	]
	var thumb_sizes := [Vector2(0.026, 0.025), Vector2(0.0235, 0.022), Vector2(0.019, 0.0175), Vector2(0.0155, 0.0145)]
	_tube(hand, thumb_points, thumb_sizes, SKIN_HAND, 8, Vector3.UP, 2, true)
	_add_generated("Hand_" + tag, hand, skin_mat)


func _sphere_patch(b: MeshBuilder, center: Vector3, radius: float, axis: Vector3, polar_end: float, base_color: Color, edge_color: Color, cols: int, rows: int) -> void:
	var z_axis := axis.normalized()
	var helper := Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x_axis := helper.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis)
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for r in rows:
		var t := float(r) / float(rows - 1)
		var polar := polar_end * t
		var color := base_color.lerp(edge_color, smoothstep(0.65, 1.0, t))
		for c in cols:
			var a := TAU * float(c) / float(cols)
			var dir := x_axis * (sin(polar) * cos(a)) + y_axis * (sin(polar) * sin(a)) + z_axis * cos(polar)
			points.append(center + dir * radius)
			point_colors.append(color)
	b.add_grid(points, point_colors, rows, cols)


func _tube(b: MeshBuilder, pts: Array, sizes: Array, color: Color, segs: int, ref: Vector3, subdiv: int = 3, capped: bool = false, cap_start: float = 1.0, cap_end: float = 1.0) -> void:
	var count := pts.size()
	var path: Array[Vector3] = []
	var profile: Array[Vector2] = []
	for i in count - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, count - 1)]
		var s0: Vector2 = sizes[maxi(i - 1, 0)]
		var s1: Vector2 = sizes[i]
		var s2: Vector2 = sizes[i + 1]
		var s3: Vector2 = sizes[mini(i + 2, count - 1)]
		for k in subdiv:
			var w := float(k) / float(subdiv)
			path.append(p1.cubic_interpolate(p2, p0, p3, w))
			profile.append(s1.cubic_interpolate(s2, s0, s3, w))
	var last_point: Vector3 = pts[count - 1]
	var last_size: Vector2 = sizes[count - 1]
	path.append(last_point)
	profile.append(last_size)
	var total := path.size()
	var centers: Array[Vector3] = []
	var sides: Array[Vector3] = []
	var ups: Array[Vector3] = []
	var extents: Array[Vector2] = []
	for i in total:
		var before := path[maxi(i - 1, 0)]
		var after := path[mini(i + 1, total - 1)]
		var forward := (after - before).normalized()
		var side := forward.cross(ref)
		if side.length_squared() < 0.0001:
			side = forward.cross(Vector3.RIGHT)
		side = side.normalized()
		centers.append(path[i])
		sides.append(side)
		ups.append(side.cross(forward).normalized())
		extents.append(profile[i])
	if capped:
		var start_out := (path[0] - path[1]).normalized()
		var end_out := (path[total - 1] - path[total - 2]).normalized()
		var start_r := maxf(profile[0].x, profile[0].y) * cap_start
		var end_r := maxf(profile[total - 1].x, profile[total - 1].y) * cap_end
		var first_side := sides[0]
		var first_up := ups[0]
		var first_extent := profile[0]
		var last_side := sides[total - 1]
		var last_up := ups[total - 1]
		var last_extent := profile[total - 1]
		var start_center := path[0]
		var end_center := path[total - 1]
		centers.insert(0, start_center + start_out * start_r * 0.5)
		sides.insert(0, first_side)
		ups.insert(0, first_up)
		extents.insert(0, first_extent * 0.78)
		centers.insert(0, start_center + start_out * start_r)
		sides.insert(0, first_side)
		ups.insert(0, first_up)
		extents.insert(0, Vector2.ZERO)
		centers.append(end_center + end_out * end_r * 0.5)
		sides.append(last_side)
		ups.append(last_up)
		extents.append(last_extent * 0.78)
		centers.append(end_center + end_out * end_r)
		sides.append(last_side)
		ups.append(last_up)
		extents.append(Vector2.ZERO)
	var rows := centers.size()
	var points := PackedVector3Array()
	var point_colors := PackedColorArray()
	for i in rows:
		for j in segs:
			var angle := TAU * float(j) / float(segs)
			var offset := sides[i] * (cos(angle) * extents[i].x) + ups[i] * (sin(angle) * extents[i].y)
			points.append(centers[i] + offset)
			point_colors.append(color)
	b.add_grid(points, point_colors, rows, segs)


class MeshBuilder:
	var facing := 1.0
	var pose := Transform3D.IDENTITY
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func _init(p_facing: float = 1.0, p_pose: Transform3D = Transform3D.IDENTITY) -> void:
		facing = p_facing
		pose = p_pose

	func add_grid(points: PackedVector3Array, point_colors: PackedColorArray, rows: int, cols: int, wrap: bool = true, hint: Vector3 = Vector3.ZERO) -> void:
		var mapped := PackedVector3Array()
		var centroid := Vector3.ZERO
		for point in points:
			var moved: Vector3 = pose * point
			var flipped := Vector3(moved.x * facing, moved.y, moved.z * facing)
			mapped.append(flipped)
			centroid += flipped
		centroid /= float(maxi(mapped.size(), 1))
		var turned: Vector3 = pose.basis * hint
		var mapped_hint := Vector3(turned.x * facing, turned.y, turned.z * facing)
		var quad_cols := cols if wrap else cols - 1
		var tri := PackedInt32Array()
		for r in rows - 1:
			for c in quad_cols:
				var next_c := (c + 1) % cols
				var a := r * cols + c
				var b := r * cols + next_c
				var d := (r + 1) * cols + c
				var e := (r + 1) * cols + next_c
				tri.append_array(PackedInt32Array([a, d, e, a, e, b]))
		var score := 0.0
		for i in range(0, tri.size(), 3):
			var pa := mapped[tri[i]]
			var pb := mapped[tri[i + 1]]
			var pc := mapped[tri[i + 2]]
			var normal := (pc - pa).cross(pb - pa)
			if mapped_hint != Vector3.ZERO:
				score += normal.dot(mapped_hint)
			else:
				score += normal.dot((pa + pb + pc) / 3.0 - centroid)
		var base := vertices.size()
		vertices.append_array(mapped)
		colors.append_array(point_colors)
		for i in range(0, tri.size(), 3):
			if score >= 0.0:
				indices.append(base + tri[i])
				indices.append(base + tri[i + 1])
				indices.append(base + tri[i + 2])
			else:
				indices.append(base + tri[i])
				indices.append(base + tri[i + 2])
				indices.append(base + tri[i + 1])

	func build(xform: Transform3D = Transform3D.IDENTITY) -> ArrayMesh:
		if vertices.is_empty():
			return null
		var count := vertices.size()
		var out_vertices := PackedVector3Array()
		out_vertices.resize(count)
		var out_normals := PackedVector3Array()
		out_normals.resize(count)
		for i in count:
			out_vertices[i] = xform * vertices[i]
		for i in range(0, indices.size(), 3):
			var ia := indices[i]
			var ib := indices[i + 1]
			var ic := indices[i + 2]
			var face := (out_vertices[ic] - out_vertices[ia]).cross(out_vertices[ib] - out_vertices[ia])
			out_normals[ia] += face
			out_normals[ib] += face
			out_normals[ic] += face
		for i in count:
			var n := out_normals[i]
			out_normals[i] = n.normalized() if n.length_squared() > 0.0000001 else Vector3.UP
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = out_vertices
		arrays[Mesh.ARRAY_NORMAL] = out_normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
