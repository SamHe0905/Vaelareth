extends Node

enum GameState { BOOT, MAIN_MENU, PLAYING, DIALOGUE, PAUSED, GAME_OVER, WORLD_MAP, JOURNAL }

const MAIN_MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const PROLOGUE_SCENE: String = "res://src/world/prologue/vigilia_norte_level.tscn"
const ACT1_SCENE: String = "res://src/world/geada_rubra_level.tscn"
const GAME_OVER_SCENE: String = "res://src/ui/game_over.tscn"
const EPILOGUE_SCENE: String = "res://src/ui/epilogue_screen.tscn"
const DEMO_END_SCENE: String = "res://src/ui/demo_end_screen.tscn"
const BOSS_RUSH_SCENE: String = "res://src/world/side/boss_rush_level.tscn"
const VERTICAL_SLICE_MODE: bool = true
const CRT_SHADER_PATH: String = "res://src/shaders/crt.gdshader"
const TRANSITION_SHADER_PATH: String = "res://src/shaders/pixelate_transition.gdshader"

var current_state: GameState = GameState.BOOT
var selected_style_id: String = "espadachim_arcano"
var score: int = 0
var rune_word_learned: bool = false
var dragon_repelled: bool = false
var current_region_id: String = "vigilia_norte"
var weapon_tier: int = 0
var faction_id: String = ""
var vesper_fate: String = ""
var solvyrn_fate: String = ""
var story_flags: Dictionary = {}
var unlocked_regions: Array[String] = ["vigilia_norte"]
var pending_save_data: Dictionary = {}
var ng_plus_cycle: int = 0
var active_save_slot: int = 0
var progression: PlayerProgression = PlayerProgression.new()

var _is_transitioning: bool = false
var _hitstop_remaining: float = 0.0
var _transition_rect: ColorRect
var _transition_mat: ShaderMaterial
var _crt_layer: CanvasLayer
var _crt_rect: ColorRect
var _crt_mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	progression.reset_for_style(selected_style_id)
	_build_transition_overlay()
	_build_crt_overlay()
	EventBus.scene_change_requested.connect(change_scene)
	EventBus.player_died.connect(_on_player_died)
	EventBus.crt_toggled.connect(apply_crt)
	EventBus.score_changed.connect(_on_score_changed)
	EventBus.rune_word_learned.connect(_on_rune_word_learned)
	EventBus.hitstop_requested.connect(trigger_hitstop)
	EventBus.elite_defeated.connect(_on_elite_defeated)


func _process(delta: float) -> void:
	if current_state == GameState.PLAYING or current_state == GameState.DIALOGUE:
		progression.playtime_sec += delta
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
	elif event.is_action_pressed(&"toggle_crt"):
		var next_crt: bool = not (_crt_rect != null and _crt_rect.visible)
		apply_crt(next_crt)
		SaveManager.set_setting("video", "crt_pvm", next_crt)
		SaveManager.save_settings()
		EventBus.banner_requested.emit(
			"FILTRO CRT: %s" % ("ATIVADO" if next_crt else "DESATIVADO"),
			"Pressione F10 a qualquer momento para alternar o filtro CRT PVM.",
			2.0
		)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"open_journal"):
		if current_state == GameState.PLAYING:
			EventBus.journal_requested.emit(0)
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


func trigger_slowmo(duration_sec: float, scale_val: float = 0.25) -> void:
	if DisplayServer.get_name() == "headless" or current_state != GameState.PLAYING:
		return
	_hitstop_remaining = maxf(_hitstop_remaining, clampf(duration_sec, 0.08, 0.35))
	Engine.time_scale = clampf(scale_val, 0.15, 0.65)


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


func apply_crt_intensity(value: float) -> void:
	if _crt_mat != null:
		_crt_mat.set_shader_parameter(&"intensity", clampf(value, 0.25, 1.5))


func reset_run(style_id: String = "", origin_traits: Array[String] = []) -> void:
	if not style_id.is_empty():
		selected_style_id = style_id
	score = 0
	rune_word_learned = false
	dragon_repelled = false
	current_region_id = "vigilia_norte"
	weapon_tier = 0
	faction_id = ""
	vesper_fate = ""
	solvyrn_fate = ""
	story_flags = {}
	unlocked_regions = ["vigilia_norte", "geada_rubra"]
	pending_save_data = {}
	ng_plus_cycle = 0
	progression.reset_for_style(selected_style_id, origin_traits)


func start_new_game(style_id: String, origin_traits: Array[String] = []) -> void:
	reset_run(style_id, origin_traits)
	change_scene(PROLOGUE_SCENE, GameState.PLAYING)


func start_new_game_plus() -> void:
	ng_plus_cycle += 1
	rune_word_learned = false
	dragon_repelled = false
	current_region_id = "vigilia_norte"
	faction_id = ""
	vesper_fate = ""
	solvyrn_fate = ""
	story_flags = {}
	unlocked_regions = ["vigilia_norte", "geada_rubra"]
	pending_save_data = {}
	progression.quest_states = {}
	progression.tracked_quest_id = ""
	progression.defeated_elites = []
	progression.refill_flask()
	change_scene(PROLOGUE_SCENE, GameState.PLAYING)


func start_boss_rush() -> void:
	progression.refill_flask()
	pending_save_data = {}
	change_scene(BOSS_RUSH_SCENE, GameState.PLAYING)


func continue_saved_game(slot_idx: int = 0) -> void:
	var loaded: Dictionary = SaveManager.load_slot(slot_idx)
	if loaded.is_empty():
		start_new_game(selected_style_id)
		return
	active_save_slot = slot_idx
	var raw_data: Variant = loaded.get("data", {})
	var data: Dictionary = raw_data as Dictionary if raw_data is Dictionary else {}
	apply_save_payload(data)
	pending_save_data = data
	var target_scene: String = CampaignRegistry.get_region_scene(current_region_id)
	change_scene(target_scene, GameState.PLAYING)


func is_campaign_cleared() -> bool:
	return bool(SaveManager.get_setting("meta", "campaign_cleared", false))


func mark_campaign_cleared() -> void:
	SaveManager.set_setting("meta", "campaign_cleared", true)
	SaveManager.save_settings()


func set_flag(flag_name: String, value: bool = true) -> void:
	story_flags[flag_name] = value
	progression.refresh_story_milestones(story_flags)
	EventBus.story_flag_changed.emit(flag_name, value)


func get_flag(flag_name: String) -> bool:
	return bool(story_flags.get(flag_name, false))


func unlock_region(region_id: String) -> void:
	if not unlocked_regions.has(region_id):
		unlocked_regions.append(region_id)


func is_region_unlocked(region_id: String) -> bool:
	return unlocked_regions.has(region_id)


func is_region_visible_in_slice(region_id: String) -> bool:
	if not VERTICAL_SLICE_MODE:
		return true
	return region_id == "vigilia_norte" or region_id == "geada_rubra"


func travel_to_region(region_id: String) -> void:
	if not is_region_unlocked(region_id):
		return
	current_region_id = region_id
	pending_save_data = {}
	var target_scene: String = CampaignRegistry.get_region_scene(region_id)
	change_scene(target_scene, GameState.PLAYING)


func set_faction(new_faction_id: String) -> void:
	if not CampaignRegistry.FACTIONS.has(new_faction_id):
		return
	faction_id = new_faction_id
	set_flag("faction_chosen", true)
	if new_faction_id == "noctis":
		progression.unlock_trait("disciplina_noctis")
	elif new_faction_id == "solaria":
		progression.unlock_trait("harmonia_solaria")
	EventBus.faction_changed.emit(faction_id)


func try_upgrade_weapon() -> Dictionary:
	var next_tier: Dictionary = CampaignRegistry.get_next_weapon_tier(weapon_tier)
	if next_tier.is_empty():
		return {"ok": false, "reason": "max", "tier": CampaignRegistry.get_weapon_tier(weapon_tier)}
	var req_flag: String = str(next_tier.get("req_flag", ""))
	if not req_flag.is_empty() and not get_flag(req_flag):
		return {"ok": false, "reason": "locked", "tier": next_tier}
	var base_cost: int = int(next_tier.get("cost", 999))
	var mods: Dictionary = progression.get_combat_modifiers()
	var disc: float = 1.0 + float(mods.get("forge_cost_pct", 0.0))
	var cost: int = maxi(1, int(roundf(float(base_cost) * disc)))
	if score < cost:
		return {"ok": false, "reason": "cost", "tier": next_tier}
	score -= cost
	weapon_tier = int(next_tier.get("index", weapon_tier + 1))
	EventBus.score_changed.emit(score)
	EventBus.weapon_upgraded.emit(weapon_tier, str(next_tier.get("name", "")))
	return {"ok": true, "reason": "upgraded", "tier": next_tier}


func get_syllable_count() -> int:
	var count: int = 0
	for k: String in ["syllable_1", "syllable_2", "syllable_3"]:
		if get_flag(k):
			count += 1
	return count


func get_bm3_profile() -> Dictionary:
	var info: Dictionary = CampaignRegistry.get_faction_info(faction_id)
	var mods: Dictionary = progression.get_combat_modifiers()
	var dur: float = float(info.get("bm3_duration", 12.0)) + float(mods.get("bm3_dur_flat", 0.0))
	var dmg_mult: float = (
		float(info.get("bm3_dmg_mult", 1.0)) + float(mods.get("bm3_dmg_pct", 0.0))
	)
	var regen: float = float(info.get("bm3_regen", 0.0))
	var col: Color = info.get("color", Color(1.0, 0.84, 0.28, 1.0)) as Color
	if get_flag("solvyrn_met"):
		dur += 2.5
		dmg_mult += 0.12
	return {
		"color": col,
		"duration": dur,
		"dmg_mult": dmg_mult,
		"regen": regen,
	}


func build_save_payload(player_hp: int, player_pos: Vector2) -> Dictionary:
	var region_list: Array[String] = []
	for r_id: String in unlocked_regions:
		region_list.append(r_id)
	return {
		"style_id": selected_style_id,
		"player_hp": player_hp,
		"score": score,
		"pos_x": player_pos.x,
		"pos_y": player_pos.y,
		"rune_word_learned": rune_word_learned,
		"dragon_repelled": dragon_repelled,
		"current_region_id": current_region_id,
		"weapon_tier": weapon_tier,
		"faction_id": faction_id,
		"vesper_fate": vesper_fate,
		"solvyrn_fate": solvyrn_fate,
		"story_flags": story_flags.duplicate(true),
		"unlocked_regions": region_list,
		"ng_plus_cycle": ng_plus_cycle,
		"progression": progression.to_dict(),
	}


func apply_save_payload(data: Dictionary) -> void:
	selected_style_id = str(data.get("style_id", "espadachim_arcano"))
	score = int(data.get("score", 0))
	rune_word_learned = bool(data.get("rune_word_learned", false))
	dragon_repelled = bool(data.get("dragon_repelled", false))
	current_region_id = str(data.get("current_region_id", "geada_rubra"))
	weapon_tier = clampi(int(data.get("weapon_tier", 0)), 0, 5)
	faction_id = str(data.get("faction_id", ""))
	vesper_fate = str(data.get("vesper_fate", ""))
	solvyrn_fate = str(data.get("solvyrn_fate", ""))
	var raw_flags: Variant = data.get("story_flags", {})
	story_flags = (raw_flags as Dictionary).duplicate(true) if raw_flags is Dictionary else {}
	unlocked_regions = []
	var raw_regions: Variant = data.get("unlocked_regions", ["vigilia_norte", "geada_rubra"])
	if raw_regions is Array:
		for item: Variant in (raw_regions as Array):
			var rid: String = str(item)
			if not rid.is_empty() and not unlocked_regions.has(rid):
				unlocked_regions.append(rid)
	if not unlocked_regions.has("geada_rubra"):
		unlocked_regions.insert(0, "geada_rubra")
	var raw_prog: Variant = data.get("progression", {})
	ng_plus_cycle = maxi(0, int(data.get("ng_plus_cycle", 0)))
	progression.from_dict(
		raw_prog as Dictionary if raw_prog is Dictionary else {}, selected_style_id
	)
	progression.refresh_story_milestones(story_flags)


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	_hitstop_remaining = 0.0
	Engine.time_scale = 1.0
	current_state = new_state
	get_tree().paused = (current_state == GameState.PAUSED or current_state == GameState.JOURNAL)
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
	story_flags["rune_word_learned"] = true


func _on_elite_defeated(hunt_id: String) -> void:
	progression.record_elite_defeat(hunt_id, story_flags)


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
			_crt_mat = ShaderMaterial.new()
			_crt_mat.resource_local_to_scene = true
			_crt_mat.shader = sh
			_crt_mat.set_shader_parameter(&"intensity", 1.0)
			_crt_rect.material = _crt_mat
	_crt_layer.add_child(_crt_rect)
