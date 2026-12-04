extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/fenda_vestigio_map.png")
const BGM_FENDA: AudioStream = preload("res://src/assets/music/bgm_fenda.ogg")
const BGM_BOSS: AudioStream = preload("res://src/assets/music/bgm_dragon_battle.ogg")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const KORA_TEX: Texture2D = preload("res://src/assets/sprites/kora_sprite.png")
const VESPER_TEX: Texture2D = preload("res://src/assets/sprites/vesper_sprite.png")
const LYRA_TEX: Texture2D = preload("res://src/assets/sprites/lyra_sprite.png")
const VAREK_TEX: Texture2D = preload("res://src/assets/sprites/varek_sprite.png")
const ALDRIC_TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")
const CALDRIS_TEX: Texture2D = preload("res://src/assets/sprites/caldris_sprite.png")
const GOLEM_TEX: Texture2D = preload("res://src/assets/sprites/golem_boss.png")
const VAELOR_TEX: Texture2D = preload("res://src/assets/sprites/vaelor_sprite.png")
const PORTAL_TEX: Texture2D = preload("res://src/assets/sprites/warp_portal_sprite.png")
const BOSS_SCENE: PackedScene = preload("res://src/entities/enemies/campaign_boss.tscn")
const SFX_BLAST: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

var _golem_npc: StoryNpc = null
var _vaelor_npc: StoryNpc = null
var _altar_gate: StoryNpc = null
var _golem_active: bool = false
var _vaelor_active: bool = false


func _get_region_id() -> String:
	return "fenda_vestigio"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_FENDA


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 456.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(286.0, 444.0)


func _get_warp_pos() -> Vector2:
	return Vector2(482.0, 444.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.88, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 48.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 96.0, 512.0),
		Rect2(672.0, 0.0, 96.0, 512.0),
	]


func _spawn_region_content() -> void:
	# Allied Vanguard camp at southern landing
	_spawn_story_npc(
		"allies", Vector2(214.0, 444.0), ELARA_TEX, "[E] Aliados da Marcha", _on_npc_interacted
	)
	_spawn_story_npc(
		"kora_ally", Vector2(174.0, 452.0), KORA_TEX, "[E] Kora", _on_npc_interacted
	)
	var leader_tex: Texture2D = ALDRIC_TEX
	var leader_lbl: String = "[E] Sabio Aldric"
	if GameManager.faction_id == "solaria":
		leader_tex = LYRA_TEX
		leader_lbl = "[E] Chanceler Lyra"
	elif GameManager.faction_id == "noctis":
		leader_tex = VAREK_TEX
		leader_lbl = "[E] Alto-Cmdt. Varek"
	_spawn_story_npc(
		"faction_ally", Vector2(548.0, 444.0), leader_tex, leader_lbl, _on_npc_interacted, true
	)
	if GameManager.vesper_fate == "saved":
		_spawn_story_npc(
			"vesper_ally",
			Vector2(588.0, 452.0),
			VESPER_TEX,
			"[E] Vesper (Aliada)",
			_on_npc_interacted,
			true
		)
	if GameManager.get_flag("raizes_done"):
		_spawn_story_npc(
			"caldris_ally",
			Vector2(142.0, 444.0),
			CALDRIS_TEX,
			"[E] Sir Caldris (Aliado)",
			_on_npc_interacted
		)
	_spawn_lore_tablet("codex_24", Vector2(214.0, 396.0))

	# Boss 1 trigger: Golem Arcano da Furia
	if not GameManager.get_flag("golem_defeated"):
		_golem_npc = _spawn_story_npc(
			"golem_gate",
			Vector2(384.0, 326.0),
			GOLEM_TEX,
			"[E] Despertar Golem da Furia",
			_on_npc_interacted
		)
		_golem_npc.sprite.scale = Vector2(0.75, 0.75)

	# Boss 2 trigger: Vaelor, o Mascara-Carmesim
	if not GameManager.get_flag("vaelor_defeated"):
		_vaelor_npc = _spawn_story_npc(
			"vaelor_duel",
			Vector2(384.0, 140.0),
			VAELOR_TEX,
			"[E] Duelo Final: Vaelor",
			_on_npc_interacted
		)
	else:
		_spawn_altar_portal()

	_spawn_pickups_and_crates(
		[Vector2(160.0, 344.0), Vector2(608.0, 344.0), Vector2(180.0, 148.0), Vector2(588.0, 148.0)],
		[],
		[Vector2(290.0, 250.0), Vector2(478.0, 250.0), Vector2(226.0, 168.0), Vector2(542.0, 168.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 130.0), "col": Color(0.98, 0.22, 0.44, 0.46)},
		{"pos": Vector2(384.0, 318.0), "col": Color(1.0, 0.56, 0.26, 0.36)},
	])


func _spawn_ambient_particles() -> void:
	var rift: CPUParticles2D = CPUParticles2D.new()
	rift.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	rift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rift.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	rift.direction = Vector2(0.0, -1.0)
	rift.spread = 32.0
	rift.gravity = Vector2.ZERO
	rift.initial_velocity_min = 16.0
	rift.initial_velocity_max = 36.0
	rift.amount = 54
	rift.lifetime = 8.0
	rift.preprocess = 4.0
	rift.scale_amount_min = 1.0
	rift.scale_amount_max = 2.0
	rift.color = Color(0.92, 0.34, 0.78, 0.52)
	rift.z_index = 14
	add_child(rift)


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if not GameManager.get_flag("golem_defeated"):
		EventBus.objective_updated.emit("Destrua o Golem Arcano da Furia no portao da Fenda!")
		EventBus.objective_target_changed.emit(Vector2(384.0, 326.0), true)
	elif not GameManager.get_flag("vaelor_defeated"):
		EventBus.objective_updated.emit(
			"Enfrente Vaelor, o Mascara-Carmesim, na arena ao norte!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 140.0), true)
	else:
		EventBus.objective_updated.emit(
			"Entre no Portal do Altar da Eternidade ao norte!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 112.0), true)


func _on_npc_interacted(npc_id: String) -> void:
	if (
		npc_id == "allies"
		or npc_id == "kora_ally"
		or npc_id == "faction_ally"
		or npc_id == "caldris_ally"
	):
		if not GameManager.get_flag("q17_done"):
			GameManager.progression.start_quest("q17")
			EventBus.dialogue_finished.connect(_finish_q17, CONNECT_ONE_SHOT)
		var rally: Array[Dictionary] = DialogueActsLate.act5_final_camp_vigil(
			GameManager.vesper_fate == "saved",
			GameManager.get_flag("raizes_done"),
			GameManager.get_flag("q07_done")
		)
		EventBus.dialogue_requested.emit(rally)
	elif npc_id == "vesper_ally":
		var v_msg: Array[Dictionary] = [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Minha Core Lens esta sintonizada na frequencia do escudo de "
					+ "Vaelor. Assim que voce o encarar na arena norte, eu disparo e "
					+ "queimo a barreira carmesim dele!"
				),
			},
		]
		EventBus.dialogue_requested.emit(v_msg)
	elif npc_id == "golem_gate":
		_trigger_golem_intro()
	elif npc_id == "vaelor_duel":
		_trigger_vaelor_intro()
	elif npc_id == "altar_portal":
		EventBus.sfx_requested.emit(SFX_WARP, 0.0)
		GameManager.unlock_region("altar_eternidade")
		GameManager.travel_to_region("altar_eternidade")


func _trigger_golem_intro() -> void:
	if _golem_active or GameManager.get_flag("golem_defeated"):
		return
	_golem_active = true
	var lines: Array[Dictionary] = [
		{
			"speaker": "Golem Arcano da Furia",
			"portrait": "golem",
			"text": (
				"INTRUSO DETECTADO. PROTOCOLO DE PURGA DA CONCORDIA ATIVO. "
				+ "NENHUM MORTAL CRUZARA A FENDA!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_spawn_golem_boss, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _spawn_golem_boss() -> void:
	if is_instance_valid(_golem_npc):
		_golem_npc.queue_free()
	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "golem_furia"
	boss.display_name = "Golem Arcano da Furia"
	boss.max_hp_value = 320
	boss.attack_damage = 18
	boss.move_speed = 64.0
	boss.total_phases = 2
	boss.phase2_title = "GOLEM DA FURIA: SOBRECARGA DO NUCLEO!"
	boss.boss_texture = GOLEM_TEX
	boss.bolt_tint = Color(1.0, 0.56, 0.24, 1.0)
	boss.aura_color = Color(1.0, 0.42, 0.20, 1.0)
	boss.score_reward = 220
	boss.position = Vector2(384.0, 310.0)
	boss.boss_finished.connect(_on_golem_defeated)
	_ysort.add_child(boss)


func _on_golem_defeated(_id: String) -> void:
	GameManager.set_flag("golem_defeated", true)
	EventBus.music_requested.emit(BGM_FENDA, 0.8)
	if _player != null:
		_player.health_component.heal(int(roundf(float(_player.health_component.max_hp) * 0.6)))
	EventBus.banner_requested.emit(
		"GOLEM DESTRUIDO!",
		"Caminho livre para o acerto de contas contra Vaelor ao norte!",
		3.6
	)
	_refresh_objective()


func _trigger_vaelor_intro() -> void:
	if _vaelor_active or GameManager.get_flag("vaelor_defeated"):
		return
	if not GameManager.get_flag("golem_defeated"):
		var wait_lines: Array[Dictionary] = [
			{
				"speaker": "Vaelor, o Mascara-Carmesim",
				"portrait": "vaelor",
				"text": "Primeiro passe pelo Golem Arcano da Furia, batedor!",
			},
		]
		EventBus.dialogue_requested.emit(wait_lines)
		return
	_vaelor_active = true
	var lines: Array[Dictionary] = [
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Enfim nos encaramos de verdade, Kaelen. Sim — fui eu quem partiu "
				+ "o Reator Norte ha doze anos. Precisavamos testar se a Voz "
				+ "sobrevivia numa explosao mortal... e sua cicatriz provou que sim."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Voce destruiu minha vila e minha familia por um experimento da "
				+ "Ordem do Eclipse?! Acabou, Vaelor!"
			),
		},
	]
	if GameManager.vesper_fate == "saved":
		lines.append({
			"speaker": "Vesper",
			"portrait": "vesper",
			"text": (
				"DISPARO DE RESSONANCIA INVERSA! Acertou em cheio! Kaelen, o "
				+ "escudo carmesim de Vaelor quebrou — acabe com ele agora!"
			),
		})
	else:
		lines.append({
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Sem a traidora da Vesper para interferir, meu Escudo Carmesim e "
				+ "impenetravel! Venha encontrar o mesmo fim do Reator Norte!"
			),
		})
	EventBus.dialogue_finished.connect(_spawn_vaelor_boss, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _spawn_vaelor_boss() -> void:
	if is_instance_valid(_vaelor_npc):
		_vaelor_npc.queue_free()
	EventBus.music_requested.emit(BGM_BOSS, 0.4)
	var sabotaged: bool = (GameManager.vesper_fate == "saved")
	if sabotaged:
		EventBus.sfx_requested.emit(SFX_BLAST, 0.1)
		EventBus.banner_requested.emit(
			"VESPER SABOTOU O ESCUDO CARMESIM!",
			"A defesa de Vaelor foi rompida!",
			3.2
		)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "vaelor_final"
	boss.display_name = "Vaelor, o Mascara-Carmesim"
	boss.max_hp_value = 340 if sabotaged else 420
	boss.damage_reduction = 0.0 if sabotaged else 0.26
	boss.attack_damage = 19
	boss.move_speed = 92.0
	boss.total_phases = 3
	boss.phase2_title = "VAELOR: ECLIPSE DE SANGUE!"
	boss.phase3_title = "VAELOR: CINZAS DO REATOR NORTE!"
	boss.boss_texture = VAELOR_TEX
	boss.bolt_tint = Color(1.0, 0.22, 0.40, 1.0)
	boss.aura_color = Color(0.95, 0.18, 0.36, 1.0)
	boss.score_reward = 280
	boss.position = Vector2(384.0, 140.0)
	boss.boss_finished.connect(_on_vaelor_defeated)
	_ysort.add_child(boss)


func _on_vaelor_defeated(_id: String) -> void:
	GameManager.set_flag("vaelor_defeated", true)
	GameManager.unlock_region("altar_eternidade")
	EventBus.music_requested.emit(BGM_FENDA, 0.8)
	var end_lines: Array[Dictionary] = [
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"A mascara... se partiu... Mas e tarde demais, Kaelen. No Altar "
				+ "da Eternidade, Lorian ja abriu a coroa para Valkharon..."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"O Reator Norte esta vingado. Agora vou trazer Lorian de volta e "
				+ "encerrar Valkharon para sempre!"
			),
		},
	]
	EventBus.dialogue_requested.emit(end_lines)
	_spawn_altar_portal()
	_refresh_objective()


func _finish_q17() -> void:
	GameManager.progression.complete_quest("q17", GameManager.story_flags)


func _spawn_altar_portal() -> void:
	if _altar_gate != null and is_instance_valid(_altar_gate):
		return
	_altar_gate = _spawn_story_npc(
		"altar_portal",
		Vector2(384.0, 112.0),
		PORTAL_TEX,
		"[E] Altar da Eternidade",
		_on_npc_interacted
	)
