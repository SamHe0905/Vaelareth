extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/porto_brasa_map.png")
const BGM_PORTO: AudioStream = preload("res://src/assets/music/bgm_porto_brasa.ogg")
const LORIAN_TEX: Texture2D = preload("res://src/assets/sprites/lorian_sprite.png")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const KORA_TEX: Texture2D = preload("res://src/assets/sprites/kora_sprite.png")
const LYRA_TEX: Texture2D = preload("res://src/assets/sprites/lyra_sprite.png")
const VAREK_TEX: Texture2D = preload("res://src/assets/sprites/varek_sprite.png")
const ALDRIC_TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")
const VAELOR_TEX: Texture2D = preload("res://src/assets/sprites/vaelor_sprite.png")
const ZEALOT_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_zealot_sprite.png")
const SFX_BM3: AudioStream = preload("res://src/assets/sfx/sfx_bm3_activate.wav")
const MERCHANT_SCENE: PackedScene = preload("res://src/world/merchant_npc.tscn")

var _awaiting_faction_choice: bool = false
var _draven_npc: StoryNpc = null
var _draven_spawned: bool = false


func _get_region_id() -> String:
	return "porto_brasa"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_PORTO


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 268.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(286.0, 242.0)


func _get_warp_pos() -> Vector2:
	return Vector2(482.0, 242.0)


func _get_forge_pos() -> Vector2:
	return Vector2(216.0, 272.0)


func _get_ambient_tint() -> Color:
	return Color(1.0, 0.94, 0.88, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 120.0),
		Rect2(0.0, 488.0, 768.0, 24.0),
		Rect2(0.0, 0.0, 32.0, 512.0),
		Rect2(736.0, 0.0, 32.0, 512.0),
		Rect2(32.0, 384.0, 246.0, 128.0),
		Rect2(490.0, 384.0, 246.0, 128.0),
	]


func _spawn_region_content() -> void:
	# Sunset Pier Friends (Dock Scene)
	_spawn_story_npc(
		"dock_group", Vector2(384.0, 424.0), LORIAN_TEX, "[E] Cais: Lorian & Amigos",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"elara_dock", Vector2(342.0, 434.0), ELARA_TEX, "[E] Elara", _on_npc_interacted
	)
	_spawn_story_npc(
		"kora_dock", Vector2(426.0, 434.0), KORA_TEX, "[E] Kora", _on_npc_interacted, true
	)

	# Diplomatic Faction Choice Pavilion (North Plaza)
	_spawn_story_npc(
		"faction_council", Vector2(384.0, 166.0), ALDRIC_TEX, "[E] Conselho de Faccoes",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"lyra_plaza", Vector2(334.0, 174.0), LYRA_TEX, "[E] Chanceler Lyra", _on_npc_interacted
	)
	_spawn_story_npc(
		"varek_plaza",
		Vector2(434.0, 174.0),
		VAREK_TEX,
		"[E] Alto-Cmdt. Varek",
		_on_npc_interacted,
		true
	)

	_spawn_pickups_and_crates(
		[Vector2(148.0, 256.0), Vector2(614.0, 256.0), Vector2(384.0, 344.0)],
		[Vector2(174.0, 314.0), Vector2(586.0, 314.0)],
		[Vector2(548.0, 280.0)]
	)

	if not GameManager.get_flag("q06_done"):
		_draven_npc = _spawn_story_npc(
			"draven_pier",
			Vector2(648.0, 296.0),
			VAELOR_TEX,
			"[E] Corsario Draven (Kora)",
			_on_npc_interacted,
			true
		)
	_spawn_lore_tablet("codex_09", Vector2(128.0, 224.0))
	_spawn_lore_tablet("codex_10", Vector2(640.0, 224.0))

	var merch: MerchantNpc = MERCHANT_SCENE.instantiate() as MerchantNpc
	merch.merchant_name = "Mercador Orin & Arena"
	merch.allow_boss_rush = true
	merch.position = Vector2(524.0, 224.0)
	_ysort.add_child(merch)
	EventBus.elite_defeated.connect(_on_porto_elite_defeated)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 412.0), "col": Color(1.0, 0.64, 0.28, 0.42)},
		{"pos": Vector2(334.0, 162.0), "col": Color(0.84, 0.56, 1.0, 0.30)},
		{"pos": Vector2(434.0, 162.0), "col": Color(0.64, 0.28, 1.0, 0.30)},
		{"pos": Vector2(216.0, 258.0), "col": Color(1.0, 0.78, 0.32, 0.34)},
	])
	EventBus.dialogue_choice_selected.connect(_on_choice_selected)


func _spawn_ambient_particles() -> void:
	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	embers.direction = Vector2(-0.25, -0.8)
	embers.spread = 24.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 22.0
	embers.amount = 36
	embers.lifetime = 9.0
	embers.preprocess = 4.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.0
	embers.color = Color(1.0, 0.72, 0.36, 0.46)
	embers.z_index = 14
	add_child(embers)


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if not GameManager.get_flag("porto_dock_scene"):
		EventBus.objective_updated.emit("Encontre Lorian, Elara e Kora no cais ao sul.")
		EventBus.objective_target_changed.emit(Vector2(384.0, 424.0), true)
	elif not GameManager.get_flag("faction_chosen"):
		EventBus.objective_updated.emit(
			"Fale com o Conselho na praca ao norte para escolher sua Faccao!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 166.0), true)
	elif not GameManager.get_flag("caldris_notes"):
		EventBus.objective_updated.emit(
			"Recupere os cadernos de Sir Caldris em Bastiao Quebrado!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit("Ato III aberto! Viaje para Forja de Ferro no Mapa Warp.")
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "dock_group" or npc_id == "elara_dock" or npc_id == "kora_dock":
		_play_dock_scene()
	elif npc_id == "draven_pier" and not _draven_spawned:
		_draven_spawned = true
		GameManager.progression.start_quest("q06")
		EventBus.dialogue_finished.connect(_spawn_draven_elite, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(DialogueActsEarly.act2_kora_draven_intro())
	elif npc_id == "faction_council" or npc_id == "lyra_plaza" or npc_id == "varek_plaza":
		_open_faction_choice()


func _spawn_draven_elite() -> void:
	if is_instance_valid(_draven_npc):
		_draven_npc.queue_free()
	_spawn_archetype_enemy(
		Vector2(636.0, 296.0),
		ZEALOT_TEX,
		175,
		17,
		72.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"hunt_04",
		Color(1.0, 0.36, 0.44, 1.0)
	)


func _on_porto_elite_defeated(hunt_id: String) -> void:
	if hunt_id == "hunt_04":
		GameManager.progression.complete_quest("q06", GameManager.story_flags)
		GameManager.progression.add_affinity("kora", 25)


func _play_dock_scene() -> void:
	var lines: Array[Dictionary] = [
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Nada como o por do sol de Porto Brasa antes de uma guerra, hein? "
				+ "Tome folego, Kaelen — o ar vulcanico daqui e a ultima paz que teremos."
			),
		},
		{
			"speaker": "Lorian",
			"portrait": "lorian",
			"text": (
				"Kaelen... posso perguntar uma coisa? Tenho sonhado toda noite com "
				+ "uma coroa partida e uma voz me chamando de 'receptaculo'. "
				+ "As vezes sinto que nao controlo o meu proprio destino."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Olhe esta cicatriz no meu rosto, Lorian. Ha doze anos, o Reator "
				+ "Norte explodiu e levou minha familia. Todos disseram que foi azar, "
				+ "mas no Muro Runico eu vi uma mascara carmesim nas chamas."
			),
		},
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": (
				"Nos dois carregamos marcas do passado que outros escreveram em "
				+ "nos... Mas enquanto estivermos juntos — eu, Kora, voce e "
				+ "Lorian — nenhuma profecia vai nos quebrar. Prometam!"
			),
		},
		{
			"speaker": "Lorian",
			"portrait": "lorian",
			"text": (
				"Prometido. Se um dia aquela voz tentar me engolir, Kaelen... "
				+ "lembre-me desta noite no cais de Porto Brasa."
			),
		},
	]
	if not GameManager.get_flag("porto_dock_scene"):
		EventBus.dialogue_finished.connect(_finish_dock_scene, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _finish_dock_scene() -> void:
	GameManager.set_flag("porto_dock_scene", true)
	GameManager.unlock_region("subsolo_bastiao")
	GameManager.progression.add_affinity("lorian", 20)
	GameManager.progression.add_affinity("elara", 15)
	GameManager.progression.add_affinity("kora", 15)
	GameManager.progression.start_quest("q07")
	EventBus.score_changed.emit(GameManager.score + 80)
	EventBus.banner_requested.emit(
		"PROMESSA DE PORTO BRASA",
		"Traco Ancora desbloqueado! Subsolo do Bastiao aberto para Lorian!",
		3.8
	)
	_refresh_objective()


func _open_faction_choice() -> void:
	if GameManager.get_flag("faction_chosen"):
		var cur: Dictionary = CampaignRegistry.get_faction_info(GameManager.faction_id)
		var already: Array[Dictionary] = [
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Sua alianca com %s ja ressoa no Terceiro Despertar (%s). "
					+ "Siga para Bastiao Quebrado e depois Forja de Ferro!"
				) % [str(cur.get("name", "")), str(cur.get("bm3_perk", ""))],
			},
		]
		EventBus.dialogue_requested.emit(already)
		return

	_awaiting_faction_choice = true
	var council: Array[Dictionary] = [
		{
			"speaker": "Chanceler Lyra de Solaria",
			"portrait": "lyra",
			"text": (
				"Alie-se a Solaria, Kaelen: nossa ressonancia Branco-Purpura "
				+ "regenera seu HP durante todo o Terceiro Despertar."
			),
		},
		{
			"speaker": "Alto-Comandante Varek",
			"portrait": "varek",
			"text": (
				"Ou junte-se a Noctis: nosso Nucleo Negro-Violeta eleva seu dano "
				+ "critico em +35% no Terceiro Despertar. Poder puro!"
			),
		},
		{
			"speaker": "Sabio Aldric",
			"portrait": "aldric",
			"text": (
				"A Torre dos Sabios oferece equilibrio Ciano-Dourado, estendendo "
				+ "o Terceiro Despertar para 17 segundos. Qual bandeira voce erguera?"
			),
			"choices": [
				{
					"id": "fac_solaria",
					"label": "Republica de Solaria (BM3 Branco-Purpura + Regen HP)",
				},
				{
					"id": "fac_noctis",
					"label": "Imperio de Noctis (BM3 Negro-Violeta + Critico +35%)",
				},
				{
					"id": "fac_torre",
					"label": "Torre dos Sabios (BM3 Ciano-Dourado + Duracao 17s)",
				},
			],
		},
	]
	EventBus.dialogue_requested.emit(council)


func _on_choice_selected(choice_id: String) -> void:
	if not _awaiting_faction_choice:
		return
	_awaiting_faction_choice = false
	var chosen: String = ""
	if choice_id == "fac_solaria":
		chosen = "solaria"
	elif choice_id == "fac_noctis":
		chosen = "noctis"
	elif choice_id == "fac_torre":
		chosen = "torre"
	if chosen.is_empty():
		return
	GameManager.set_faction(chosen)
	EventBus.sfx_requested.emit(SFX_BM3, 0.0)
	EventBus.camera_shake_requested.emit(4.0, 0.25)
	if _player != null:
		_player.add_energy(100.0)
	if GameManager.get_flag("caldris_notes"):
		GameManager.unlock_region("forja_ferro")
		EventBus.banner_requested.emit(
			"ATO III DESBLOQUEADO!",
			"Portal Warp aberto para Forja de Ferro!",
			3.8
		)
	_refresh_objective()
