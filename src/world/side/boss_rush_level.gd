extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/altar_eternidade_map.png")
const BGM_RUSH: AudioStream = preload("res://src/assets/music/bgm_final_boss.ogg")
const BOSS_SCENE: PackedScene = preload("res://src/entities/enemies/campaign_boss.tscn")
const KRAVOK_TEX: Texture2D = preload("res://src/assets/sprites/kravok_boss.png")
const GOLEM_TEX: Texture2D = preload("res://src/assets/sprites/golem_boss.png")
const VAELOR_TEX: Texture2D = preload("res://src/assets/sprites/vaelor_sprite.png")
const LORIAN_TEX: Texture2D = preload("res://src/assets/sprites/lorian_boss.png")
const VALK_TEX: Texture2D = preload("res://src/assets/sprites/valkharon_boss.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SFX_WIN: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

var _wave_idx: int = -1
var _rush_active: bool = false
var _rush_done: bool = false
var _rush_time: float = 0.0
var _hits_taken: int = 0
var _start_pillar: StoryNpc = null


func _get_region_id() -> String:
	return "boss_rush"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_RUSH


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 404.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(288.0, 396.0)


func _get_warp_pos() -> Vector2:
	return Vector2(480.0, 396.0)


func _get_ambient_tint() -> Color:
	return Color(0.96, 0.90, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 488.0, 768.0, 24.0),
		Rect2(0.0, 0.0, 62.0, 512.0),
		Rect2(706.0, 0.0, 62.0, 512.0),
	]


func _process(delta: float) -> void:
	super._process(delta)
	if _rush_active and GameManager.current_state == GameManager.GameState.PLAYING:
		_rush_time += delta


func _spawn_region_content() -> void:
	_start_pillar = _spawn_story_npc(
		"rush_start",
		Vector2(384.0, 262.0),
		SHRINE_TEX,
		"[E] Iniciar Boss Rush (5 Chefes)",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"porto_brasa",
		Vector2(384.0, 444.0),
		"[E] Voltar a Porto Brasa",
		Color(1.0, 0.78, 0.34, 1.0)
	)
	_spawn_halo_list([
		{"pos": Vector2(384.0, 250.0), "col": Color(1.0, 0.82, 0.32, 0.48)},
		{"pos": Vector2(288.0, 384.0), "col": Color(0.36, 0.92, 1.0, 0.36)},
		{"pos": Vector2(480.0, 384.0), "col": Color(0.84, 0.44, 1.0, 0.36)},
	])


func _on_region_ready() -> void:
	if _player != null:
		_player.health_component.damaged.connect(_on_player_hit)
	EventBus.region_changed.emit("boss_rush", "Arena Boss Rush")
	EventBus.objective_updated.emit(
		"Toque o Altar Central para enfrentar os 5 Chefes em sequencia!"
	)
	EventBus.objective_target_changed.emit(Vector2(384.0, 262.0), true)


func _on_player_hit(_dmg: int, _kb: Vector2) -> void:
	if _rush_active:
		_hits_taken += 1


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id != "rush_start" or _rush_active:
		return
	_rush_active = true
	_rush_done = false
	_wave_idx = -1
	_rush_time = 0.0
	_hits_taken = 0
	GameManager.progression.refill_flask()
	if _player != null:
		_player.health_component.heal(_player.health_component.max_hp)
	if is_instance_valid(_start_pillar):
		_start_pillar.visible = false
	_spawn_next_boss()


func _spawn_next_boss() -> void:
	_wave_idx += 1
	var waves: Array[Dictionary] = _get_wave_roster()
	if _wave_idx >= waves.size():
		_finish_boss_rush()
		return
	var cfg: Dictionary = waves[_wave_idx]
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = str(cfg["id"])
	boss.display_name = str(cfg["name"])
	boss.max_hp_value = int(cfg["hp"])
	boss.attack_damage = int(cfg["dmg"])
	boss.move_speed = float(cfg["spd"])
	boss.total_phases = int(cfg["phases"])
	boss.phase2_title = str(cfg["p2"])
	boss.boss_texture = cfg["tex"] as Texture2D
	boss.bolt_tint = cfg["col"] as Color
	boss.aura_color = cfg["col"] as Color
	boss.is_flying = bool(cfg["fly"])
	boss.score_reward = 150
	boss.position = Vector2(384.0, 142.0)
	boss.boss_finished.connect(_on_wave_cleared)
	_ysort.add_child(boss)
	EventBus.objective_updated.emit(
		"ONDA %d/5: Derrote %s!" % [_wave_idx + 1, boss.display_name]
	)


func _on_wave_cleared(_boss_id: String) -> void:
	if _player != null and not _player.health_component.is_dead:
		_player.health_component.heal(int(roundf(float(_player.health_component.max_hp) * 0.40)))
		var prog: PlayerProgression = GameManager.progression
		prog.flask_charges = mini(prog.get_max_flask_charges(), prog.flask_charges + 1)
		EventBus.flask_changed.emit(prog.flask_charges, prog.get_max_flask_charges())
	_spawn_next_boss()


func _finish_boss_rush() -> void:
	_rush_active = false
	_rush_done = true
	var rank: String = "B"
	if _hits_taken <= 2 and _rush_time < 180.0:
		rank = "S"
	elif _hits_taken <= 6:
		rank = "A"
	var best_prev: float = float(SaveManager.get_setting("meta", "boss_rush_best", 0.0))
	if best_prev <= 0.0 or _rush_time < best_prev:
		SaveManager.set_setting("meta", "boss_rush_best", _rush_time)
		SaveManager.save_settings()
	GameManager.progression.unlock_relic("insignia_campeao", false)
	EventBus.sfx_requested.emit(SFX_WIN, 0.0)
	EventBus.banner_requested.emit(
		"BOSS RUSH CONCLUIDO — RANK %s!" % rank,
		"Tempo: %.1fs | Dano sofrido: %d hits | Reliquia Insignia da Torre obtida!"
		% [_rush_time, _hits_taken],
		5.0
	)
	if is_instance_valid(_start_pillar):
		_start_pillar.visible = true
	EventBus.objective_updated.emit(
		"Campeao da Torre (Rank %s)! Reinicie no altar ou volte pelo arco sul." % rank
	)
	EventBus.objective_target_changed.emit(Vector2(384.0, 444.0), true)


func _get_wave_roster() -> Array[Dictionary]:
	return [
		{
			"id": "rush_kravok",
			"name": "Kravok-Veyr",
			"hp": 220,
			"dmg": 15,
			"spd": 74.0,
			"phases": 2,
			"p2": "KRAVOK: TEMPESTADE GLACIAL!",
			"tex": KRAVOK_TEX,
			"col": Color(0.45, 0.92, 1.0, 1.0),
			"fly": true,
		},
		{
			"id": "rush_automaton",
			"name": "Automato Primordial",
			"hp": 260,
			"dmg": 17,
			"spd": 68.0,
			"phases": 2,
			"p2": "AUTOMATO: NUCLEO INCANDESCENTE!",
			"tex": GOLEM_TEX,
			"col": Color(1.0, 0.56, 0.24, 1.0),
			"fly": false,
		},
		{
			"id": "rush_vaelor",
			"name": "Vaelor, Mascara-Carmesim",
			"hp": 290,
			"dmg": 18,
			"spd": 84.0,
			"phases": 2,
			"p2": "VAELOR: CORTE DO ECLIPSE!",
			"tex": VAELOR_TEX,
			"col": Color(1.0, 0.28, 0.48, 1.0),
			"fly": false,
		},
		{
			"id": "rush_lorian",
			"name": "Lorian, Rei de Duas Faces",
			"hp": 330,
			"dmg": 19,
			"spd": 80.0,
			"phases": 2,
			"p2": "LORIAN: COROA ABISSAL!",
			"tex": LORIAN_TEX,
			"col": Color(0.86, 0.46, 1.0, 1.0),
			"fly": false,
		},
		{
			"id": "rush_valkharon",
			"name": "Valkharon, Devorador",
			"hp": 410,
			"dmg": 21,
			"spd": 82.0,
			"phases": 3,
			"p2": "VALKHARON: FENDA DO VESTIGIO!",
			"tex": VALK_TEX,
			"col": Color(1.0, 0.82, 0.34, 1.0),
			"fly": true,
		},
	]
