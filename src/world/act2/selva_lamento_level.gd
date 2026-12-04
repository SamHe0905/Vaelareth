extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/selva_lamento_map.png")
const BGM_SELVA: AudioStream = preload("res://src/assets/music/bgm_selva.ogg")
const LYRA_TEX: Texture2D = preload("res://src/assets/sprites/lyra_sprite.png")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const ENEMY_TEX: Texture2D = preload("res://src/assets/sprites/spore_wraith_sprite.png")
const SFX_WORD: AudioStream = preload("res://src/assets/sfx/sfx_word_wall.wav")

var _guardians: Array[FrostWraith] = []


func _get_region_id() -> String:
	return "selva_lamento"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_SELVA


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.92, 0.99, 0.97, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 48.0, 512.0),
		Rect2(720.0, 0.0, 48.0, 512.0),
		Rect2(48.0, 224.0, 274.0, 62.0),
		Rect2(446.0, 224.0, 274.0, 62.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"lyra", Vector2(238.0, 392.0), LYRA_TEX, "[E] Chanceler Lyra", _on_npc_interacted
	)
	_spawn_story_npc(
		"elara_selva", Vector2(534.0, 392.0), ELARA_TEX, "[E] Elara (Contrabando)",
		_on_npc_interacted, true
	)
	_spawn_story_npc(
		"reliquia",
		Vector2(384.0, 108.0),
		SHRINE_TEX,
		"[E] Inspecionar Santuario",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"gruta_biolum",
		Vector2(666.0, 442.0),
		"[E] Gruta Bioluminescente",
		Color(0.30, 0.98, 0.78, 1.0)
	)

	var enemy_spots: Array[Vector2] = [
		Vector2(384.0, 254.0),
		Vector2(270.0, 160.0),
		Vector2(498.0, 160.0),
		Vector2(384.0, 152.0),
	]
	for idx_s: int in range(enemy_spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.RANGED_CASTER
			if idx_s % 2 == 0
			else FrostWraith.Archetype.BLINK_ASSASSIN
		)
		var e: FrostWraith = _spawn_archetype_enemy(
			enemy_spots[idx_s], ENEMY_TEX, 56, 13, 62.0, arch
		)
		_guardians.append(e)

	if not GameManager.progression.defeated_elites.has("hunt_03"):
		_spawn_archetype_enemy(
			Vector2(572.0, 146.0),
			ENEMY_TEX,
			165,
			16,
			64.0,
			FrostWraith.Archetype.ELITE_CAPTAIN,
			"hunt_03",
			Color(0.32, 1.0, 0.72, 1.0)
		)

	_spawn_lore_tablet("codex_07", Vector2(142.0, 392.0))
	_spawn_lore_tablet("codex_08", Vector2(216.0, 118.0))

	_spawn_pickups_and_crates(
		[
			Vector2(178.0, 352.0),
			Vector2(592.0, 352.0),
			Vector2(216.0, 144.0),
			Vector2(552.0, 144.0),
		],
		[Vector2(210.0, 424.0), Vector2(560.0, 424.0)],
		[Vector2(252.0, 118.0), Vector2(516.0, 118.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 96.0), "col": Color(0.28, 0.96, 0.78, 0.42)},
		{"pos": Vector2(238.0, 382.0), "col": Color(0.84, 0.56, 1.0, 0.30)},
		{"pos": Vector2(384.0, 254.0), "col": Color(0.24, 0.92, 0.88, 0.32)},
	])


func _spawn_ambient_particles() -> void:
	var spores: CPUParticles2D = CPUParticles2D.new()
	spores.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spores.emission_rect_extents = Vector2(float(WORLD_W) * 0.48, float(WORLD_H) * 0.48)
	spores.direction = Vector2(0.15, -1.0)
	spores.spread = 28.0
	spores.gravity = Vector2.ZERO
	spores.initial_velocity_min = 8.0
	spores.initial_velocity_max = 18.0
	spores.amount = 46
	spores.lifetime = 10.0
	spores.preprocess = 5.0
	spores.scale_amount_min = 1.0
	spores.scale_amount_max = 2.0
	spores.color = Color(0.36, 1.0, 0.82, 0.52)
	spores.z_index = 14
	add_child(spores)


func _on_region_ready() -> void:
	if GameManager.get_flag("selva_done"):
		EventBus.objective_updated.emit(
			"Selva concluida! Siga para Porto Brasa e Bastiao Quebrado."
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit(
			"Atravesse a ponte e inspecione o Santuario Bioluminescente."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 108.0), true)


func _count_alive_guardians() -> int:
	var alive: int = 0
	for g: FrostWraith in _guardians:
		if is_instance_valid(g) and not g.health_component.is_dead:
			alive += 1
	return alive


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "lyra":
		var lines: Array[Dictionary] = [
			{
				"speaker": "Chanceler Lyra de Solaria",
				"portrait": "lyra",
				"text": (
					"Saudacoes, Kaelen. A Republica de Solaria protege esta selva "
					+ "contra a ganancia de Noctis. Os dragoes acordaram porque os "
					+ "reatores de Nucleo estao drenando as raizes do mundo."
				),
			},
			{
				"speaker": "Chanceler Lyra de Solaria",
				"portrait": "lyra",
				"text": (
					"Examine o santuario ao norte — e fale com Elara a leste sobre "
					+ "o carregamento clandestino que encontramos."
				),
			},
		]
		EventBus.dialogue_requested.emit(lines)
	elif npc_id == "elara_selva":
		var was_q05: bool = GameManager.get_flag("q05_done")
		if not was_q05:
			GameManager.progression.start_quest("q05")
		EventBus.dialogue_requested.emit(DialogueActsEarly.act2_solaria_conspiracy(was_q05))
	elif npc_id == "reliquia":
		if _count_alive_guardians() > 0 and not GameManager.get_flag("selva_done"):
			var blocked: Array[Dictionary] = [
				{
					"speaker": "Santuario da Selva",
					"portrait": "kaelen",
					"text": (
						"Os Esporos Guardioes ainda protegem este altar. Derrote-os "
						+ "antes de decifrar as inscricoes draconicas."
					),
				},
			]
			EventBus.dialogue_requested.emit(blocked)
			return
		var relic_lines: Array[Dictionary] = [
			{
				"speaker": "Inscricao da Era Honoravel",
				"portrait": "caldris",
				"text": (
					"'Nos nao descobrimos a Tecnologia de Nucleo — nos a arrancamos "
					+ "da garganta dos dragoes. Cada reator da Torre, de Solaria e "
					+ "de Noctis ecoa a Voz roubada.'"
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Entao as duas nacoes e a Torre usam a mesma energia proibida... "
					+ "Preciso conversar com Lorian e os outros em Porto Brasa."
				),
			},
		]
		if not GameManager.get_flag("selva_done"):
			EventBus.dialogue_finished.connect(_complete_selva, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(relic_lines)


func _complete_selva() -> void:
	GameManager.set_flag("selva_done", true)
	GameManager.progression.complete_quest("q05", GameManager.story_flags)
	GameManager.progression.add_affinity("lyra", 15)
	EventBus.sfx_requested.emit(SFX_WORD, 0.0)
	EventBus.score_changed.emit(GameManager.score + 100)
	EventBus.banner_requested.emit(
		"SANTUARIO DECIFRADO",
		"A verdade da Tecnologia de Nucleo revelada! +100 Fragmentos Core.",
		3.4
	)
	EventBus.objective_updated.emit(
		"Selva concluida! Use o Portal Warp para Porto Brasa."
	)
	EventBus.objective_target_changed.emit(_get_warp_pos(), true)
