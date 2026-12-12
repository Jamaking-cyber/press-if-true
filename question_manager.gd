extends Node

signal question_shown(index: int)
signal answer_accepted
signal answer_rejected
signal game_over
signal game_won

enum State { IDLE, WAITING, EVENT, PROCESSING, GAME_OVER, WON }
enum Outcome { NEXT, LOSE, WIN }

const QUESTION_COUNT := 25

@export_group("Nodes")
@export var question_label: Label3D
@export var background_music: Node
@export var stranger_laugh: Node
@export var gunshot_sound: Node
@export var answer_button: Node
@export var fade_rect: ColorRect
@export var table_light: Node3D
@export var win_screen: CanvasItem
@export var game_over_screen: CanvasItem
@export var ending_scene: PackedScene
@export var game_over_scene: PackedScene
@export var stranger: Node3D

@export_group("Stranger Animation")
@export var tilt_question_numbers: PackedInt32Array = PackedInt32Array([3, 7, 10, 12, 17, 19])
@export_range(0.1, 1.5, 0.05) var question_tilt_strength: float = 0.7

@export_group("Button")
@export var button_signal_name: StringName = &"pressed"

@export_group("Papers")
@export_range(0, 10, 1) var paper_count: int = 2
@export var paper_nodes: Array[Node3D] = []

@export_group("Timing")
@export_range(1.0, 120.0, 0.5, "or_greater") var answer_window: float = 8.0
@export_range(0.0, 30.0, 0.1, "or_greater") var correct_answer_delay: float = 2.0
@export_range(1.0, 30.0, 0.1, "or_greater") var blackout_min: float = 5.0
@export_range(1.0, 30.0, 0.1, "or_greater") var blackout_max: float = 6.0
@export_range(0.0, 30.0, 0.1, "or_greater") var laugh_lead_time: float = 2.0
@export_range(0.0, 10.0, 0.05, "or_greater") var fade_duration: float = 0.6
@export_range(0.0, 10.0, 0.05, "or_greater") var gunshot_hold_time: float = 0.0
@export var stop_laugh_before_gunshot: bool = true

var questions: Array[Dictionary] = []
var state: State = State.IDLE
var current_index: int = 0
var question_token: int = 0
var remembered_number: int = 0
var lose_started: bool = false
var overlay: ColorRect
var light_root: Node3D
var light_root_visible: bool = true
var lights: Array[Light3D] = []
var light_energies: Array[float] = []


func _ready() -> void:
	questions = _build_questions()
	_resolve_audio_nodes()
	_resolve_stranger()
	if not _validate_setup():
		return
	_setup_light()
	_sync_papers()
	_connect_button()
	_show_question(0)


func _exit_tree() -> void:
	_restore_light()


func _resolve_audio_nodes() -> void:
	if gunshot_sound == null:
		gunshot_sound = get_node_or_null("GunshotSound")
	if gunshot_sound == null:
		push_warning("QuestionManager: gunshot_sound is not assigned and no child named GunshotSound was found.")
	if stranger_laugh == null:
		var scene := get_tree().current_scene
		if scene != null:
			stranger_laugh = scene.find_child("StrangerLaugh", true, false)
	if stranger_laugh == null:
		push_warning("QuestionManager: stranger_laugh is not assigned and no node named StrangerLaugh was found.")


func _resolve_stranger() -> void:
	if stranger == null:
		var scene := get_tree().current_scene
		if scene != null:
			stranger = scene.find_child("Stranger", true, false) as Node3D
	if stranger == null:
		push_warning("QuestionManager: stranger is not assigned and no node named Stranger was found, head animations are disabled.")


func _stranger_call(method: StringName, args: Array = []) -> void:
	if stranger == null or not is_instance_valid(stranger):
		return
	if stranger.has_method(method):
		stranger.callv(method, args)


func _trigger_question_tilt(index: int) -> void:
	if tilt_question_numbers.has(index + 1):
		_stranger_call(&"play_head_tilt", [0.0, question_tilt_strength, true])


func _q(text: String, press: Outcome, idle: Outcome, extra: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"text": text, "press": press, "idle": idle}
	entry.merge(extra)
	return entry


func _build_questions() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append(_q("Can you press?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Is there only 2 papers on the table?", Outcome.NEXT, Outcome.LOSE, {"paper_check": true}))
	list.append(_q("Are you seeing someone behind him?", Outcome.LOSE, Outcome.NEXT))
	list.append(_q("Do you have a good memory?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Can you remember this number?", Outcome.NEXT, Outcome.LOSE, {"show_number": true}))
	list.append(_q("Do not press whenever something is wrong in this room", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Can you see his face?", Outcome.LOSE, Outcome.NEXT))
	list.append(_q("Are you afraid of the dark?", Outcome.LOSE, Outcome.NEXT, {"on_idle": &"blackout"}))
	list.append(_q("Are you sure nobody is watching from your back?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Did his hand just move closer to you?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("If you lie right now, will he know?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Are you sure he has eyes under that darkness?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Can you stand up and move if you wanted to?", Outcome.LOSE, Outcome.NEXT))
	list.append(_q("Can you press?", Outcome.LOSE, Outcome.NEXT, {"on_show": &"flicker_short"}))
	list.append(_q("Are you sure you are alone in the dark with only him?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Did you answer last question honestly?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Are you sure the person sitting in your chair is still you?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Is he smiling every time you lied?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Have you noticed that the stranger has no shadow behind them?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Have you realized yet that nobody is sitting in the other chair?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Have you been sitting here alone the entire time?", Outcome.NEXT, Outcome.NEXT))
	list.append(_q("Can you remember that number?", Outcome.LOSE, Outcome.NEXT, {"on_show": &"flicker_long"}))
	list.append(_q("Can you remember that number?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Are you ready to press for the last time?", Outcome.NEXT, Outcome.LOSE))
	list.append(_q("Can you press?", Outcome.WIN, Outcome.LOSE))
	return list


func _validate_setup() -> bool:
	var valid := true
	if question_label == null:
		push_error("QuestionManager: question_label is not assigned.")
		valid = false
	if questions.size() != QUESTION_COUNT:
		push_error("QuestionManager: expected %d questions but found %d." % [QUESTION_COUNT, questions.size()])
		valid = false
	if background_music == null:
		push_warning("QuestionManager: background_music is not assigned, music will not stop.")
	elif not ("stream_paused" in background_music):
		push_warning("QuestionManager: background_music has no stream_paused property.")
	return valid


func _setup_light() -> void:
	var node: Node3D = table_light
	if node == null:
		var scene := get_tree().current_scene
		if scene != null:
			node = scene.find_child("TableLight", true, false) as Node3D
	if node == null:
		push_error("QuestionManager: table_light is not assigned and no node named TableLight was found.")
		return
	light_root = node
	light_root_visible = node.visible
	lights.clear()
	light_energies.clear()
	if node is Light3D:
		lights.append(node as Light3D)
	for item in node.find_children("*", "Light3D", true, false):
		lights.append(item as Light3D)
	for light in lights:
		light_energies.append(light.light_energy)
	if lights.is_empty():
		push_warning("QuestionManager: no Light3D found at or under the TableLight node.")


func _connect_button() -> void:
	if answer_button == null:
		return
	if not answer_button.has_signal(button_signal_name):
		push_warning("QuestionManager: answer_button has no signal named '%s'." % button_signal_name)
		return
	var handler := Callable(self, "_on_button_signal")
	if not answer_button.is_connected(button_signal_name, handler):
		answer_button.connect(button_signal_name, handler)


func _on_button_signal(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void:
	press_button()


func set_paper_count(value: int) -> void:
	paper_count = maxi(value, 0)
	_sync_papers()


func _sync_papers() -> void:
	for i in paper_nodes.size():
		var paper := paper_nodes[i]
		if paper != null:
			paper.visible = i < paper_count


func press_button() -> void:
	_resolve(true)


func _outcome_for(entry: Dictionary, pressed: bool) -> Outcome:
	if entry.get("paper_check", false):
		var exactly_two := paper_count == 2
		if pressed:
			return Outcome.NEXT if exactly_two else Outcome.LOSE
		return Outcome.LOSE if exactly_two else Outcome.NEXT
	return entry["press"] if pressed else entry["idle"]


func _resolve(pressed: bool) -> void:
	if state != State.WAITING:
		return
	state = State.PROCESSING
	question_token += 1
	question_label.visible = false
	if pressed:
		_set_music_paused(true)
	var entry: Dictionary = questions[current_index]
	var outcome := _outcome_for(entry, pressed)
	match outcome:
		Outcome.LOSE:
			_handle_lose()
		Outcome.WIN:
			_handle_win()
		_:
			_handle_next(entry, pressed)


func _show_question(index: int) -> void:
	current_index = index
	question_token += 1
	var entry: Dictionary = questions[index]
	var text: String = entry["text"]
	if entry.get("show_number", false):
		if remembered_number == 0:
			remembered_number = randi_range(1, 100)
		text += "\n\n" + str(remembered_number)
	if entry.get("paper_check", false):
		_sync_papers()
	question_label.text = text
	question_label.visible = true
	question_shown.emit(index)
	_trigger_question_tilt(index)
	var event: StringName = entry.get("on_show", &"")
	if event != &"":
		state = State.EVENT
		await _run_light_event(event)
		if not is_inside_tree() or state != State.EVENT:
			return
	state = State.WAITING
	_start_answer_timer()


func _start_answer_timer() -> void:
	var token := question_token
	await get_tree().create_timer(answer_window).timeout
	if token == question_token and state == State.WAITING:
		_resolve(false)


func _handle_next(entry: Dictionary, pressed: bool) -> void:
	answer_accepted.emit()
	var idle_event: StringName = entry.get("on_idle", &"")
	if not pressed and idle_event != &"":
		_set_music_paused(true)
		await _run_light_event(idle_event)
	else:
		await _wait(correct_answer_delay)
	if not is_inside_tree():
		return
	_set_music_paused(false)
	if current_index + 1 >= QUESTION_COUNT:
		_handle_win()
		return
	_show_question(current_index + 1)


func _handle_win() -> void:
	state = State.WON
	_stranger_call(&"stop_animation")
	_set_music_paused(true)
	game_won.emit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ending_scene != null:
		get_tree().change_scene_to_packed(ending_scene)
		return
	if win_screen != null:
		win_screen.visible = true


func _handle_lose() -> void:
	if lose_started:
		return
	lose_started = true
	state = State.PROCESSING
	question_token += 1
	answer_rejected.emit()
	_set_music_paused(true)
	_play(stranger_laugh)
	_stranger_call(&"play_evil_laugh")
	await _wait(laugh_lead_time)
	if not is_inside_tree():
		return
	await _fade_to_black()
	if not is_inside_tree():
		return
	if stop_laugh_before_gunshot:
		_stop(stranger_laugh)
	await _play_and_wait(gunshot_sound)
	if not is_inside_tree():
		return
	await _wait(gunshot_hold_time)
	if not is_inside_tree():
		return
	state = State.GAME_OVER
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game_over.emit()
	if game_over_scene != null:
		get_tree().change_scene_to_packed(game_over_scene)
		return
	if game_over_screen != null:
		game_over_screen.visible = true


func _play_and_wait(player: Node) -> void:
	if player == null or not player.has_method("play"):
		return
	var stream := player.get("stream") as AudioStream
	if stream == null:
		push_warning("QuestionManager: the gunshot player has no audio stream assigned.")
		return
	var status := {"done": false}
	if player.has_signal("finished"):
		player.connect("finished", func() -> void: status["done"] = true, CONNECT_ONE_SHOT)
	player.call("play")
	var limit := stream.get_length() + 1.0
	var elapsed := 0.0
	while not status["done"] and elapsed < limit and is_inside_tree():
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func _run_light_event(event: StringName) -> void:
	match event:
		&"blackout":
			await _blackout(randf_range(blackout_min, maxf(blackout_min, blackout_max)))
		&"flicker_short":
			await _flicker(randi_range(2, 3))
		&"flicker_long":
			await _flicker(randi_range(3, 4))


func _blackout(seconds: float) -> void:
	_set_light(false)
	await _wait(seconds)
	_restore_light()


func _flicker(count: int) -> void:
	for i in count:
		_set_light(false)
		await _wait(randf_range(0.04, 0.1))
		if not is_inside_tree():
			return
		_set_light(true)
		await _wait(randf_range(0.05, 0.16))
		if not is_inside_tree():
			return
	_restore_light()


func _set_light(on: bool) -> void:
	if light_root == null or not is_instance_valid(light_root):
		return
	light_root.visible = on and light_root_visible
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_energy = light_energies[i] if on else 0.0


func _restore_light() -> void:
	if light_root == null or not is_instance_valid(light_root):
		return
	light_root.visible = light_root_visible
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_energy = light_energies[i]


func _wait(seconds: float) -> void:
	if seconds > 0.0 and is_inside_tree():
		await get_tree().create_timer(seconds).timeout


func _fade_to_black() -> void:
	var rect := _get_overlay()
	rect.color = Color.BLACK
	rect.visible = true
	if fade_duration <= 0.0:
		rect.modulate.a = 1.0
		return
	rect.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, fade_duration)
	await tween.finished


func _get_overlay() -> ColorRect:
	if fade_rect != null:
		return fade_rect
	if overlay == null:
		var layer := CanvasLayer.new()
		layer.layer = 128
		overlay = ColorRect.new()
		overlay.color = Color.BLACK
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.modulate.a = 0.0
		layer.add_child(overlay)
		add_child(layer)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return overlay


func _set_music_paused(paused: bool) -> void:
	if background_music != null and "stream_paused" in background_music:
		background_music.set("stream_paused", paused)


func _play(player: Node) -> void:
	if player != null and player.has_method("play"):
		player.call("play")


func _stop(player: Node) -> void:
	if player != null and player.has_method("stop"):
		player.call("stop")
