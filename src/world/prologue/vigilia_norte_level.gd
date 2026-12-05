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
	return Vector2(576.0, 636.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(496.0, 636.0)


func _get_warp_pos() -> Vector2:
	return Vector2(656.0, 636.0)


func _get_forge_pos() -> Vector2:
	return Vector2(416.0, 586.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return []


func _spawn_region_content() -> void:
	# Companheiros e emissarios na praca de pedra central da Vigilia do Norte
	_spawn_story_npc(
		"lorian_pro", Vector2(534.0, 558.0), LORIAN_TEX, "[E] Lorian", _on_npc_interacted
	)
	_spawn_story_npc(
		"elara_pro", Vector2(618.0, 558.0), ELARA_TEX, "[E] Elara", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"kora_pro", Vector2(812.0, 594.0), KORA_TEX, "[E] Kora (Treino)", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"emissaries_pro",
		Vector2(452.0, 552.0),
		ALDRIC_TEX,
		"[E] Aldric & Emissarios",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"solaria_env", Vector2(412.0, 562.0), LYRA_TEX, "[E] Emissaria Solaria", _on_npc_interacted
	)
	_spawn_story_npc(
		"noctis_env",
		Vector2(492.0, 562.0),
		VAREK_TEX,
		"[E] Legado Noctis",
		_on_npc_interacted,
		true
	)

	# Memorial do Reator Norte (alinhado a lapide pintada no topo da cratera!)
	_spawn_story_npc(
		"crater_memorial",
		Vector2(576.0, 118.0),
		SHRINE_TEX,
		"[E] Memorial Reator Norte",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"gate_geada",
		Vector2(1018.0, 668.0),
		PORTAL_TEX,
		"[E] Marchar a Geada Rubra",
		_on_npc_interacted
	)

	# Encontros taticos do Prologo:
	# 1) Patio Leste: 1 Espreitador Glacial (ensina combo, telegraph e Parry)
	var sparring: Act1EnemyBase = _spawn_act1_enemy(STALKER_SCENE, Vector2(936.0, 594.0))
	sparring.max_hp_value = 46
	sparring.attack_damage = 9

	# 2) Ponte Central: 1 Espreitador + 1 Arqueiro de Geada (ensina aproximacao e reflexo)
	_spawn_act1_enemy(STALKER_SCENE, Vector2(576.0, 412.0))
	_spawn_act1_enemy(ARCHER_SCENE, Vector2(576.0, 326.0))

	# 3) Cratera do Reator Norte: Trio tatico (Golem tanque + Arqueiro + Cantora de Runas)
	var g_golem: Act1EnemyBase = _spawn_act1_enemy(GOLEM_SCENE, Vector2(576.0, 198.0))
	var g_archer: Act1EnemyBase = _spawn_act1_enemy(ARCHER_SCENE, Vector2(472.0, 186.0))
	var g_chanter: Act1EnemyBase = _spawn_act1_enemy(CHANTER_SCENE, Vector2(680.0, 186.0))
	_crater_guards = [g_golem, g_archer, g_chanter]

	_spawn_lore_tablet("codex_02", Vector2(364.0, 628.0))
	_spawn_lore_tablet("codex_03", Vector2(746.0, 206.0))

	_spawn_pickups_and_crates(
		[Vector2(576.0, 456.0), Vector2(396.0, 196.0), Vector2(756.0, 196.0)],
		[Vector2(768.0, 646.0), Vector2(968.0, 646.0), Vector2(468.0, 668.0)],
		[Vector2(452.0, 228.0), Vector2(700.0, 228.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(496.0, 474.0), "col": Color(1.0, 0.72, 0.28, 0.44)},
		{"pos": Vector2(656.0, 474.0), "col": Color(1.0, 0.72, 0.28, 0.44)},
		{"pos": Vector2(496.0, 662.0), "col": Color(1.0, 0.72, 0.28, 0.44)},
		{"pos": Vector2(656.0, 662.0), "col": Color(1.0, 0.72, 0.28, 0.44)},
		{"pos": Vector2(524.0, 274.0), "col": Color(1.0, 0.74, 0.30, 0.46)},
		{"pos": Vector2(628.0, 274.0), "col": Color(1.0, 0.74, 0.30, 0.46)},
		{"pos": Vector2(576.0, 140.0), "col": Color(1.0, 0.46, 0.22, 0.56)},
		{"pos": Vector2(1018.0, 654.0), "col": Color(0.42, 0.94, 1.0, 0.44)},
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
		EventBus.objective_target_changed.emit(Vector2(1018.0, 668.0), true)
	else:
		EventBus.objective_updated.emit(
			"Atravesse a Ponte das Brumas ao norte e investigue o Memorial do Reator."
		)
		EventBus.objective_target_changed.emit(Vector2(576.0, 118.0), true)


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
