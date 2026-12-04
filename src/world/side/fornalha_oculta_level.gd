extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/fornalha_oculta_map.png")
const BGM_FORN: AudioStream = preload("res://src/assets/music/bgm_forja.ogg")
const BGM_BOSS: AudioStream = preload("res://src/assets/music/bgm_dragon_battle.ogg")
const GOLEM_TEX: Texture2D = preload("res://src/assets/sprites/golem_boss.png")
const ZEALOT_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_zealot_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const BOSS_SCENE: PackedScene = preload("res://src/entities/enemies/campaign_boss.tscn")
const SFX_REWARD: AudioStream = preload("res://src/assets/sfx/sfx_forge.wav")

var _plate_puzzle: PuzzleController
var _relay_puzzle: PuzzleController
var _boss_started: bool = false
var _vault_npc: StoryNpc = null


func _get_region_id() -> String:
	return "fornalha_oculta"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_FORN


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 448.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(292.0, 436.0)


func _get_warp_pos() -> Vector2:
	return Vector2(476.0, 436.0)


func _get_forge_pos() -> Vector2:
	return Vector2(182.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(1.0, 0.92, 0.86, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 52.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 76.0, 512.0),
		Rect2(692.0, 0.0, 76.0, 512.0),
		Rect2(76.0, 178.0, 246.0, 24.0),
		Rect2(446.0, 178.0, 246.0, 24.0),
	]


func _spawn_region_content() -> void:
	_spawn_zone_doorway(
		"forja_ferro",
		Vector2(384.0, 476.0),
		"[E] Voltar a Forja",
		Color(1.0, 0.56, 0.28, 1.0)
	)
	_vault_npc = _spawn_story_npc(
		"forge_vault",
		Vector2(384.0, 108.0),
		SHRINE_TEX,
		"[E] Cofre da Liga Antiga",
		_on_npc_interacted
	)

	# Dual Hybrid Puzzle:
	# Stage A: Push magma core block onto central plate -> opens side conduit barrier
	var mid_gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(564.0, 290.0), 96.0, Color(1.0, 0.58, 0.24, 1.0), 1
	)
	var plate: FloorPressurePlate = _spawn_pressure_plate(Vector2(246.0, 296.0), 0)
	var block: PushRuneBlock = _spawn_push_block(Vector2(246.0, 368.0))
	_plate_puzzle = PuzzleController.new()
	add_child(_plate_puzzle)
	_plate_puzzle.setup_pressure_plates(
		"fornalha_plate", "puzzle_fornalha_a", mid_gate, [plate], [block]
	)

	# Stage B: Light 3 timed magma relays with Dash -> opens North Vault Boss Arena!
	var north_gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 190.0), 124.0, Color(1.0, 0.42, 0.24, 1.0), 3
	)
	var r0: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(174.0, 244.0), 0, 9.0, Color(1.0, 0.62, 0.24, 1.0)
	)
	var r1: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(384.0, 260.0), 1, 9.0, Color(1.0, 0.62, 0.24, 1.0)
	)
	var r2: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(564.0, 236.0), 2, 9.0, Color(1.0, 0.62, 0.24, 1.0)
	)
	_relay_puzzle = PuzzleController.new()
	add_child(_relay_puzzle)
	_relay_puzzle.setup_timed_relays(
		"fornalha_relays", "puzzle_fornalha_b", north_gate, [r0, r1, r2]
	)
	_relay_puzzle.puzzle_solved.connect(_on_vault_gate_opened)

	_spawn_archetype_enemy(
		Vector2(326.0, 344.0), ZEALOT_TEX, 76, 16, 66.0, FrostWraith.Archetype.RANGED_CASTER
	)
	_spawn_archetype_enemy(
		Vector2(452.0, 344.0), ZEALOT_TEX, 82, 17, 64.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)

	_spawn_pickups_and_crates(
		[Vector2(138.0, 326.0), Vector2(630.0, 326.0), Vector2(266.0, 118.0)],
		[Vector2(336.0, 412.0), Vector2(432.0, 412.0)],
		[Vector2(502.0, 118.0), Vector2(384.0, 314.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 108.0), "col": Color(1.0, 0.66, 0.26, 0.48)},
		{"pos": Vector2(182.0, 420.0), "col": Color(1.0, 0.72, 0.28, 0.36)},
	])


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("fornalha_oculta_done"):
		EventBus.objective_updated.emit(
			"Fornalha Oculta dominada! Retorne a Forja de Ferro pelo arco sul."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 476.0), true)
	elif GameManager.get_flag("puzzle_fornalha_b"):
		EventBus.objective_updated.emit(
			"Enfrente o Automato de Forja Primordial e abra o Cofre ao norte!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 108.0), true)
	else:
		EventBus.objective_updated.emit(
			"Enigma Duplo: empurre o monolito a oeste e carregue os 3 reles!"
		)
		EventBus.objective_target_changed.emit(Vector2(246.0, 368.0), true)


func _on_vault_gate_opened(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 100)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id != "forge_vault":
		return
	if GameManager.get_flag("fornalha_oculta_done"):
		var msg: Array[Dictionary] = [
			{
				"speaker": "Cofre da Liga Antiga",
				"portrait": "kaelen",
				"text": "Os esquemas da Concordia e os fragmentos de forja ja foram recolhidos.",
			},
		]
		EventBus.dialogue_requested.emit(msg)
		return
	if _boss_started:
		return
	_boss_started = true
	var intro: Array[Dictionary] = [
		{
			"speaker": "Automato de Forja Primordial",
			"portrait": "golem",
			"text": (
				"ACESSO AO COFRE DA CONCORDIA NEGADO. INICIANDO PROTOCOLO DE "
				+ "TEMPERA LETAL — PROVE SER DIGNO DA LIGA ANTIGA!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_spawn_forge_miniboss, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(intro)


func _spawn_forge_miniboss() -> void:
	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "fornalha_automaton"
	boss.display_name = "Automato de Forja Primordial"
	boss.max_hp_value = 280
	boss.attack_damage = 17
	boss.move_speed = 68.0
	boss.total_phases = 2
	boss.phase2_title = "AUTOMATO: FORNALHA INCANDESCENTE!"
	boss.boss_texture = GOLEM_TEX
	boss.bolt_tint = Color(1.0, 0.52, 0.20, 1.0)
	boss.aura_color = Color(1.0, 0.44, 0.18, 1.0)
	boss.score_reward = 220
	boss.position = Vector2(384.0, 128.0)
	boss.boss_finished.connect(_on_miniboss_defeated)
	_ysort.add_child(boss)


func _on_miniboss_defeated(_id: String) -> void:
	GameManager.set_flag("fornalha_oculta_done", true)
	GameManager.score += 320
	EventBus.score_changed.emit(GameManager.score)
	GameManager.progression.skill_points += 2
	GameManager.progression.add_xp(260)
	GameManager.progression.unlock_relic("nucleo_fornalha", false)
	EventBus.music_requested.emit(BGM_FORN, 0.9)
	EventBus.sfx_requested.emit(SFX_REWARD, 0.0)
	EventBus.banner_requested.emit(
		"COFRE DA LIGA ANTIGA CONQUISTADO!",
		"+320 Core, +2 SP e +260 XP! Esquemas secretos da Concordia obtidos.",
		4.2
	)
	_refresh_objective()
