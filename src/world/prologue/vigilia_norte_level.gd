extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/vigilia_norte_map.png")
const BGM_PROLOGUE: AudioStream = preload("res://src/assets/music/bgm_geada_rubra.ogg")
const AMB_BLIZZARD: AudioStream = preload("res://src/assets/music/amb_blizzard.ogg")
const ALDRIC_TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")
const LORIAN_TEX: Texture2D = preload("res://src/assets/sprites/lorian_sprite.png")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const KORA_TEX: Texture2D = preload("res://src/assets/sprites/kora_sprite.png")
const LYRA_TEX: Texture2D = preload("res://src/assets/sprites/lyra_sprite.png")
const VAREK_TEX: Texture2D = preload("res://src/assets/sprites/varek_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const PORTAL_TEX: Texture2D = preload("res://src/assets/sprites/warp_portal_sprite.png")
const STALKER_SCENE: PackedScene = preload(
	"res://src/entities/enemies/act1/glacial_stalker.tscn"
)
const ARCHER_SCENE: PackedScene = preload("res://src/entities/enemies/act1/rime_archer.tscn")
const GOLEM_SCENE: PackedScene = preload("res://src/entities/enemies/act1/frost_golem.tscn")
const CHANTER_SCENE: PackedScene = preload("res://src/entities/enemies/act1/rune_chanter.tscn")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

var _crater_guards: Array[Act1EnemyBase] = []
var _opening_played: bool = false


func _get_region_id() -> String:
	return "vigilia_norte"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_PROLOGUE


func _get_ambience_stream() -> AudioStream:
	return AMB_BLIZZARD


func _get_world_size() -> Vector2i:
	return Vector2i(1152, 768)


func _build_custom_world() -> bool:
	VigiliaTilemapBuilder.build_into(self)
	return true


func _get_spawn_pos() -> Vector2:
	return Vector2(400.0, 650.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(316.0, 650.0)


func _get_warp_pos() -> Vector2:
	return Vector2(484.0, 650.0)


func _get_forge_pos() -> Vector2:
	return Vector2(218.0, 616.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return []


func _spawn_region_content() -> void:
	# Courtyard companions & faction emissaries introducing the world organically
	_spawn_story_npc(
		"lorian_pro", Vector2(364.0, 588.0), LORIAN_TEX, "[E] Lorian", _on_npc_interacted
	)
	_spawn_story_npc(
		"elara_pro", Vector2(438.0, 588.0), ELARA_TEX, "[E] Elara", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"kora_pro", Vector2(820.0, 588.0), KORA_TEX, "[E] Kora (Treino)", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"emissaries_pro",
		Vector2(246.0, 548.0),
		ALDRIC_TEX,
		"[E] Aldric & Emissarios",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"solaria_env", Vector2(198.0, 560.0), LYRA_TEX, "[E] Emissaria Solaria", _on_npc_interacted
	)
	_spawn_story_npc(
		"noctis_env",
		Vector2(292.0, 560.0),
		VAREK_TEX,
		"[E] Legado Noctis",
		_on_npc_interacted,
		true
	)

	# Northern Crater Memorial (Q01 + Prologue climax)
	_spawn_story_npc(
		"crater_memorial",
		Vector2(560.0, 168.0),
		SHRINE_TEX,
		"[E] Memorial Reator Norte",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"gate_geada",
		Vector2(1018.0, 588.0),
		PORTAL_TEX,
		"[E] Marchar a Geada Rubra",
		_on_npc_interacted
	)

	# Encontros taticos do Prologo:
	# 1) Patio Leste: 1 Espreitador Glacial (ensina combo, telegraph e Parry)
	var sparring: Act1EnemyBase = _spawn_act1_enemy(STALKER_SCENE, Vector2(908.0, 568.0))
	sparring.max_hp_value = 46
	sparring.attack_damage = 9

	# 2) Ponte Norte: 1 Espreitador + 1 Arqueiro de Geada (ensina aproximacao e reflexo)
	_spawn_act1_enemy(STALKER_SCENE, Vector2(560.0, 386.0))
	_spawn_act1_enemy(ARCHER_SCENE, Vector2(560.0, 316.0))

	# 3) Cratera do Reator Norte: Trio tatico (Golem tanque + Arqueiro + Cantora de Runas)
	var g_golem: Act1EnemyBase = _spawn_act1_enemy(GOLEM_SCENE, Vector2(560.0, 220.0))
	var g_archer: Act1EnemyBase = _spawn_act1_enemy(ARCHER_SCENE, Vector2(468.0, 224.0))
	var g_chanter: Act1EnemyBase = _spawn_act1_enemy(CHANTER_SCENE, Vector2(652.0, 224.0))
	_crater_guards = [g_golem, g_archer, g_chanter]

	_spawn_lore_tablet("codex_02", Vector2(168.0, 646.0))
	_spawn_lore_tablet("codex_03", Vector2(730.0, 248.0))

	_spawn_pickups_and_crates(
		[Vector2(560.0, 396.0), Vector2(364.0, 212.0), Vector2(756.0, 212.0)],
		[Vector2(760.0, 624.0), Vector2(964.0, 624.0), Vector2(464.0, 488.0)],
		[Vector2(452.0, 256.0), Vector2(668.0, 256.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(400.0, 588.0), "col": Color(1.0, 0.72, 0.30, 0.48)},
		{"pos": Vector2(218.0, 616.0), "col": Color(1.0, 0.56, 0.24, 0.44)},
		{"pos": Vector2(316.0, 646.0), "col": Color(0.36, 0.92, 1.0, 0.42)},
		{"pos": Vector2(484.0, 646.0), "col": Color(0.46, 0.88, 1.0, 0.40)},
		{"pos": Vector2(560.0, 396.0), "col": Color(0.42, 0.86, 1.0, 0.36)},
		{"pos": Vector2(560.0, 178.0), "col": Color(1.0, 0.42, 0.24, 0.62)},
		{"pos": Vector2(468.0, 224.0), "col": Color(1.0, 0.50, 0.22, 0.40)},
		{"pos": Vector2(652.0, 224.0), "col": Color(1.0, 0.50, 0.22, 0.40)},
		{"pos": Vector2(1018.0, 574.0), "col": Color(0.42, 0.94, 1.0, 0.46)},
	])


func _spawn_ambient_particles() -> void:
	var snow: CPUParticles2D = CPUParticles2D.new()
	snow.position = Vector2(576.0, 0.0)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(620.0, 20.0)
	snow.direction = Vector2(-0.3, 1.0)
	snow.spread = 16.0
	snow.gravity = Vector2.ZERO
	snow.initial_velocity_min = 18.0
	snow.initial_velocity_max = 32.0
	snow.amount = 44
	snow.lifetime = 12.0
	snow.preprocess = 6.0
	snow.color = Color(0.92, 0.96, 1.0, 0.45)
	snow.z_index = 14
	add_child(snow)

	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.position = Vector2(560.0, 198.0)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(140.0, 48.0)
	embers.direction = Vector2(0.0, -1.0)
	embers.spread = 28.0
	embers.gravity = Vector2(0.0, -8.0)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 26.0
	embers.amount = 26
	embers.lifetime = 3.2
	embers.preprocess = 2.0
	embers.scale_amount_min = 1.2
	embers.scale_amount_max = 2.4
	embers.color = Color(1.0, 0.62, 0.26, 0.78)
	embers.z_index = 13
	add_child(embers)


func _on_region_ready() -> void:
	GameManager.progression.start_quest("q01")
	_refresh_objective()
	if (
		not _opening_played
		and not GameManager.get_flag("prologue_briefed")
		and DisplayServer.get_name() != "headless"
	):
		_opening_played = true
		call_deferred(&"_play_opening_sequence")


func _play_opening_sequence() -> void:
	GameManager.set_flag("prologue_briefed", true)
	EventBus.dialogue_requested.emit(DialogueActsEarly.prologue_opening())


func _refresh_objective() -> void:
	if GameManager.get_flag("prologue_done"):
		EventBus.objective_updated.emit(
			"Prologo concluido! Siga pelo Portao Leste para Geada Rubra (Ato I)."
		)
		EventBus.objective_target_changed.emit(Vector2(1018.0, 588.0), true)
	else:
		EventBus.objective_updated.emit(
			"Atravesse a Ponte das Brumas ao norte e investigue o Memorial do Reator."
		)
		EventBus.objective_target_changed.emit(Vector2(560.0, 168.0), true)


func _spawn_act1_enemy(scene: PackedScene, pos: Vector2) -> Act1EnemyBase:
	var enemy: Act1EnemyBase = scene.instantiate() as Act1EnemyBase
	enemy.position = pos
	_ysort.add_child(enemy)
	return enemy


func _alive_crater_guards() -> int:
	var c: int = 0
	for g: Act1EnemyBase in _crater_guards:
		if is_instance_valid(g) and not g.health_component.is_dead:
			c += 1
	return c


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "lorian_pro" or npc_id == "elara_pro" or npc_id == "kora_pro":
		EventBus.dialogue_requested.emit(DialogueActsEarly.prologue_companions_talk(npc_id))
	elif npc_id == "emissaries_pro" or npc_id == "solaria_env" or npc_id == "noctis_env":
		EventBus.dialogue_requested.emit(
			DialogueActsEarly.prologue_companions_talk("emissaries_pro")
		)
	elif npc_id == "crater_memorial":
		if _alive_crater_guards() > 0 and not GameManager.get_flag("prologue_done"):
			var warn: Array[Dictionary] = [
				{
					"speaker": "Memorial do Reator Norte",
					"portrait": "kaelen",
					"text": (
						"Espectros da fenda ainda rondam a cratera! Use combos "
						+ "[J], Dash [K] e sua Skill Ativa [U] para purificar a area."
					),
				},
			]
			EventBus.dialogue_requested.emit(warn)
			return
		if not GameManager.get_flag("prologue_done"):
			EventBus.dialogue_finished.connect(_complete_prologue, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(DialogueActsEarly.prologue_crater_discovery())
	elif npc_id == "gate_geada":
		if not GameManager.get_flag("prologue_done"):
			var block: Array[Dictionary] = [
				{
					"speaker": "Portao da Vigilia Norte",
					"portrait": "aldric",
					"text": (
						"Conclua a inspecao do Memorial do Reator Norte antes de "
						+ "partir para a vila mineradora de Geada Rubra."
					),
				},
			]
			EventBus.dialogue_requested.emit(block)
			return
		EventBus.sfx_requested.emit(SFX_WARP, 0.0)
		GameManager.unlock_region("geada_rubra")
		GameManager.travel_to_region("geada_rubra")


func _complete_prologue() -> void:
	GameManager.set_flag("prologue_done", true)
	GameManager.unlock_region("geada_rubra")
	GameManager.progression.complete_quest("q01", GameManager.story_flags)
	EventBus.banner_requested.emit(
		"ATO I DESBLOQUEADO: GEADA RUBRA!",
		"Prologo concluido! Siga pelo portao leste ou Portal Warp.",
		3.8
	)
	_refresh_objective()
