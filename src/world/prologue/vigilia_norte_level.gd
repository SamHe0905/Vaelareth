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
const WRAITH_TEX: Texture2D = preload("res://src/assets/sprites/frost_wraith_sprite.png")
const AUTOMATON_TEX: Texture2D = preload("res://src/assets/sprites/desert_automaton_sprite.png")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

var _crater_guards: Array[FrostWraith] = []
var _opening_played: bool = false


func _get_region_id() -> String:
	return "vigilia_norte"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_PROLOGUE


func _get_ambience_stream() -> AudioStream:
	return AMB_BLIZZARD


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 444.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 444.0)


func _get_forge_pos() -> Vector2:
	return Vector2(214.0, 412.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 52.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 92.0, 512.0),
		Rect2(676.0, 0.0, 92.0, 512.0),
	]


func _spawn_region_content() -> void:
	# Courtyard companions & faction emissaries introducing the world organically
	_spawn_story_npc(
		"lorian_pro", Vector2(334.0, 386.0), LORIAN_TEX, "[E] Lorian", _on_npc_interacted
	)
	_spawn_story_npc(
		"elara_pro", Vector2(436.0, 386.0), ELARA_TEX, "[E] Elara", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"kora_pro", Vector2(548.0, 356.0), KORA_TEX, "[E] Kora (Treino)", _on_npc_interacted, true
	)
	_spawn_story_npc(
		"emissaries_pro",
		Vector2(228.0, 332.0),
		ALDRIC_TEX,
		"[E] Aldric & Emissarios",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"solaria_env", Vector2(182.0, 344.0), LYRA_TEX, "[E] Emissaria Solaria", _on_npc_interacted
	)
	_spawn_story_npc(
		"noctis_env",
		Vector2(272.0, 344.0),
		VAREK_TEX,
		"[E] Legado Noctis",
		_on_npc_interacted,
		true
	)

	# Northern Crater Memorial (Q01 + Prologue climax)
	_spawn_story_npc(
		"crater_memorial",
		Vector2(384.0, 118.0),
		SHRINE_TEX,
		"[E] Memorial Reator Norte",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"gate_geada",
		Vector2(572.0, 444.0),
		PORTAL_TEX,
		"[E] Marchar a Geada Rubra",
		_on_npc_interacted
	)

	# Sparring Automaton + Crater Breach Guardians (teaching combos, dash & active skills)
	_spawn_archetype_enemy(
		Vector2(590.0, 316.0), AUTOMATON_TEX, 38, 6, 46.0, FrostWraith.Archetype.CHASER
	)
	var g1: FrostWraith = _spawn_archetype_enemy(
		Vector2(318.0, 184.0), WRAITH_TEX, 44, 10, 56.0, FrostWraith.Archetype.CHASER
	)
	var g2: FrostWraith = _spawn_archetype_enemy(
		Vector2(450.0, 184.0),
		WRAITH_TEX,
		44,
		10,
		54.0,
		FrostWraith.Archetype.RANGED_CASTER,
		"",
		Color(1.0, 0.72, 0.62, 1.0)
	)
	var g3: FrostWraith = _spawn_archetype_enemy(
		Vector2(384.0, 148.0),
		WRAITH_TEX,
		72,
		12,
		58.0,
		FrostWraith.Archetype.HEAVY_SLAMMER,
		"",
		Color(1.0, 0.56, 0.52, 1.0)
	)
	_crater_guards = [g1, g2, g3]

	_spawn_lore_tablet("codex_02", Vector2(142.0, 424.0))
	_spawn_lore_tablet("codex_03", Vector2(616.0, 224.0))

	_spawn_pickups_and_crates(
		[Vector2(162.0, 260.0), Vector2(604.0, 260.0), Vector2(384.0, 248.0)],
		[Vector2(262.0, 444.0), Vector2(514.0, 412.0)],
		[Vector2(310.0, 242.0), Vector2(458.0, 242.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 392.0), "col": Color(1.0, 0.66, 0.28, 0.44)},
		{"pos": Vector2(384.0, 132.0), "col": Color(1.0, 0.42, 0.28, 0.48)},
		{"pos": Vector2(572.0, 430.0), "col": Color(0.42, 0.94, 1.0, 0.36)},
	])


func _spawn_ambient_particles() -> void:
	var snow: CPUParticles2D = CPUParticles2D.new()
	snow.position = Vector2(float(WORLD_W) * 0.5, 0.0)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(float(WORLD_W) * 0.55, 20.0)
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
		EventBus.objective_target_changed.emit(Vector2(572.0, 444.0), true)
	else:
		EventBus.objective_updated.emit(
			"Fale com aliados no patio e investigue o Memorial do Reator Norte."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 118.0), true)


func _alive_crater_guards() -> int:
	var c: int = 0
	for g: FrostWraith in _crater_guards:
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
