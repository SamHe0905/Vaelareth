extends Node

enum GameState { BOOT, MAIN_MENU, PLAYING, DIALOGUE, PAUSED, GAME_OVER }

const MAIN_MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const ACT1_SCENE: String = "res://src/world/geada_rubra_level.tscn"
const GAME_OVER_SCENE: String = "res://src/ui/game_over.tscn"
const CRT_SHADER_PATH: String = "res://src/shaders/crt.gdshader"
const TRANSITION_SHADER_PATH: String = "res://src/shaders/pixelate_transition.gdshader"

var current_state: GameState = GameState.BOOT
var selected_style_id: String = "espadachim_arcano"
var score: int = 0
var rune_word_learned: bool = false
var dragon_repelled: bool = false
var pending_save_data: Dictionary = {}

var _is_transitioning: bool = false
var _hitstop_remaining: float = 0.0
var _transition_rect: ColorRect
var _transition_mat: ShaderMaterial
var _crt_layer: CanvasLayer
var _crt_rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_transition_overlay()
	_build_crt_overlay()
	EventBus.scene_change_requested.connect(change_scene)
	EventBus.player_died.connect(_on_player_died)
	EventBus.crt_toggled.connect(apply_crt)
	EventBus.score_changed.connect(_on_score_changed)
	EventBus.rune_word_learned.connect(_on_rune_word_learned)
	EventBus.hitstop_requested.connect(trigger_hitstop)


func _process(delta: float) -> void:
	if _hitstop_remaining > 0.0:
		var real_dt: float = delta / maxf(0.01, Engine.time_scale)
		_hitstop_remaining = maxf(0.0, _hitstop_remaining - real_dt)
		if _hitstop_remaining <= 0.0:
			Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause"):
		if current_state == GameState.PLAYING:
			set_state(GameState.PAUSED)
			get_viewport().set_input_as_handled()
		elif current_state == GameState.PAUSED:
			set_state(GameState.PLAYING)
			get_viewport().set_input_as_handled()


func trigger_hitstop(duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or current_state != GameState.PLAYING:
		return
	var clamped: float = clampf(duration_sec, 0.015, 0.065)
	_hitstop_remaining = maxf(_hitstop_remaining, clamped)
	Engine.time_scale = 0.08


func apply_fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func toggle_fullscreen() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_fs: bool = (
		mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	apply_fullscreen(not is_fs)
	SaveManager.set_setting("video", "fullscreen", not is_fs)
	SaveManager.save_settings()


func apply_crt(enabled: bool) -> void:
	if _crt_rect != null:
		_crt_rect.visible = enabled


func reset_run(style_id: String = "") -> void:
	if not style_id.is_empty():
		selected_style_id = style_id
	score = 0
	rune_word_learned = false
	dragon_repelled = false
	pending_save_data = {}


func start_new_game(style_id: String) -> void:
	reset_run(style_id)
	change_scene(ACT1_SCENE, GameState.PLAYING)


func continue_saved_game() -> void:
	var loaded: Dictionary = SaveManager.load_slot(0)
	if loaded.is_empty():
		start_new_game(selected_style_id)
		return
	var raw_data: Variant = loaded.get("data", {})
	var data: Dictionary = raw_data as Dictionary if raw_data is Dictionary else {}
	selected_style_id = str(data.get("style_id", "espadachim_arcano"))
	score = int(data.get("score", 0))
	rune_word_learned = bool(data.get("rune_word_learned", false))
	dragon_repelled = bool(data.get("dragon_repelled", false))
	pending_save_data = data
	change_scene(ACT1_SCENE, GameState.PLAYING)


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	_hitstop_remaining = 0.0
	Engine.time_scale = 1.0
	current_state = new_state
	get_tree().paused = (current_state == GameState.PAUSED)
	EventBus.game_state_changed.emit(current_state)


func change_scene(scene_path: String, next_state: GameState = GameState.PLAYING) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_hitstop_remaining = 0.0
	Engine.time_scale = 1.0
	get_tree().paused = false
	await _animate_transition(0.0, 1.0, 0.22)
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Falha ao carregar cena '%s': erro %d" % [scene_path, err])
	set_state(next_state)
	await _animate_transition(1.0, 0.0, 0.22)
	_is_transitioning = false


func _animate_transition(from_val: float, to_val: float, duration: float) -> void:
	if _transition_mat != null:
		_transition_mat.set_shader_parameter(&"progress", from_val)
		var tw: Tween = create_tween()
		tw.tween_method(_set_transition_progress, from_val, to_val, duration)
		await tw.finished
	else:
		_transition_rect.color.a = from_val
		var tw_alpha: Tween = create_tween()
		tw_alpha.tween_property(_transition_rect, "color:a", to_val, duration)
		await tw_alpha.finished


func _set_transition_progress(value: float) -> void:
	if _transition_mat != null:
		_transition_mat.set_shader_parameter(&"progress", value)


func _on_player_died() -> void:
	change_scene(GAME_OVER_SCENE, GameState.GAME_OVER)


func _on_score_changed(new_score: int) -> void:
	score = new_score


func _on_rune_word_learned(_title: String, _subtitle: String) -> void:
	rune_word_learned = true


func _build_transition_overlay() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_transition_rect = ColorRect.new()
	_transition_rect.color = Color(0.04, 0.05, 0.09, 1.0)
	_transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TRANSITION_SHADER_PATH):
		var sh: Shader = load(TRANSITION_SHADER_PATH) as Shader
		if sh != null:
			_transition_mat = ShaderMaterial.new()
			_transition_mat.shader = sh
			_transition_mat.set_shader_parameter(&"progress", 0.0)
			_transition_rect.material = _transition_mat
	else:
		_transition_rect.color.a = 0.0
	layer.add_child(_transition_rect)


func _build_crt_overlay() -> void:
	_crt_layer = CanvasLayer.new()
	_crt_layer.layer = 100
	add_child(_crt_layer)
	_crt_rect = ColorRect.new()
	_crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt_rect.visible = false
	if ResourceLoader.exists(CRT_SHADER_PATH):
		var sh: Shader = load(CRT_SHADER_PATH) as Shader
		if sh != null:
			var mat: ShaderMaterial = ShaderMaterial.new()
			mat.shader = sh
			_crt_rect.material = mat
	_crt_layer.add_child(_crt_rect)
