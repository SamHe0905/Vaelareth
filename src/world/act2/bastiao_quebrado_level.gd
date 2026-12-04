extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/bastiao_quebrado_map.png")
const BGM_BASTIAO: AudioStream = preload("res://src/assets/music/bgm_bastiao.ogg")
const ENEMY_TEX: Texture2D = preload("res://src/assets/sprites/desert_automaton_sprite.png")
const VAULT_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SFX_WORD: AudioStream = preload("res://src/assets/sfx/sfx_word_wall.wav")

var _guardians: Array[FrostWraith] = []


func _get_region_id() -> String:
	return "bastiao_quebrado"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_BASTIAO


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.94, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 48.0, 512.0),
		Rect2(720.0, 0.0, 48.0, 512.0),
		Rect2(48.0, 212.0, 216.0, 76.0),
		Rect2(504.0, 212.0, 216.0, 76.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"caldris_vault",
		Vector2(384.0, 108.0),
		VAULT_TEX,
		"[E] Cadernos de Caldris",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"rail_terminal",
		Vector2(174.0, 396.0),
		VAULT_TEX,
		"[E] Terminal Ferroviario",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"subsolo_bastiao",
		Vector2(668.0, 442.0),
		"[E] Subsolo do Bastiao",
		Color(0.46, 0.80, 1.0, 1.0)
	)

	var enemy_spots: Array[Vector2] = [
		Vector2(320.0, 312.0),
		Vector2(448.0, 312.0),
		Vector2(384.0, 240.0),
		Vector2(300.0, 152.0),
		Vector2(468.0, 152.0),
	]
	for idx_b: int in range(enemy_spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.HEAVY_SLAMMER
			if idx_b == 2
			else (
				FrostWraith.Archetype.RANGED_CASTER
				if idx_b % 2 == 1
				else FrostWraith.Archetype.CHASER
			)
		)
		var e: FrostWraith = _spawn_archetype_enemy(
			enemy_spots[idx_b], ENEMY_TEX, 64, 15, 62.0, arch, "", Color(0.84, 0.90, 1.0, 1.0)
		)
		_guardians.append(e)

	_spawn_lore_tablet("codex_11", Vector2(588.0, 396.0))

	_spawn_pickups_and_crates(
		[
			Vector2(180.0, 356.0),
			Vector2(588.0, 356.0),
			Vector2(224.0, 136.0),
			Vector2(544.0, 136.0),
		],
		[Vector2(232.0, 412.0), Vector2(536.0, 412.0)],
		[Vector2(268.0, 114.0), Vector2(500.0, 114.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 96.0), "col": Color(0.36, 0.88, 1.0, 0.42)},
		{"pos": Vector2(464.0, 418.0), "col": Color(0.32, 0.92, 1.0, 0.34)},
	])


func _spawn_ambient_particles() -> void:
	var ash: CPUParticles2D = CPUParticles2D.new()
	ash.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	ash.direction = Vector2(-0.2, 0.7)
	ash.spread = 22.0
	ash.gravity = Vector2.ZERO
	ash.initial_velocity_min = 10.0
	ash.initial_velocity_max = 22.0
	ash.amount = 34
	ash.lifetime = 10.0
	ash.preprocess = 5.0
	ash.scale_amount_min = 1.0
	ash.scale_amount_max = 2.0
	ash.color = Color(0.76, 0.84, 0.96, 0.38)
	ash.z_index = 14
	add_child(ash)


func _on_region_ready() -> void:
	if GameManager.get_flag("caldris_notes"):
		EventBus.objective_updated.emit(
			"Cadernos recuperados! Siga para Porto Brasa ou Forja de Ferro."
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit(
			"Recupere os cadernos cifrados de Sir Caldris no cofre ao norte."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 108.0), true)


func _count_alive_guardians() -> int:
	var alive: int = 0
	for g: FrostWraith in _guardians:
		if is_instance_valid(g) and not g.health_component.is_dead:
			alive += 1
	return alive


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "rail_terminal":
		var was_q08: bool = GameManager.get_flag("q08_done")
		if not was_q08:
			GameManager.progression.start_quest("q08")
			GameManager.progression.complete_quest("q08", GameManager.story_flags)
			GameManager.unlock_region("subsolo_bastiao")
		var r_lines: Array[Dictionary] = [
			{
				"speaker": "Terminal Ferroviario da Concordia",
				"portrait": "caldris",
				"text": (
					"Acesso ao Subsolo do Bastiao restaurado! Registros mostram "
					+ "que os vagoes da Era Honoravel levavam cilindros de estase "
					+ "direto para o laboratorio subterraneo de Sir Caldris."
				),
			},
		]
		EventBus.dialogue_requested.emit(r_lines)
		return
	if npc_id != "caldris_vault":
		return
	if _count_alive_guardians() > 0 and not GameManager.get_flag("caldris_notes"):
		var blocked: Array[Dictionary] = [
			{
				"speaker": "Cofre da Concordia",
				"portrait": "caldris",
				"text": (
					"Trava de seguranca ativa: neutralize os automatons de patrulha "
					+ "para abrir o arquivo de Sir Caldris."
				),
			},
		]
		EventBus.dialogue_requested.emit(blocked)
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Caderno Cifrado de Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Entrada #88: A Ordem do Eclipse reativou a cidadela industrial "
				+ "Forja de Ferro. Vaelor, o Mascara-Carmesim, procura um clone "
				+ "receptaculo capaz de abrigar Valkharon."
			),
		},
		{
			"speaker": "Caderno Cifrado de Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Se eu desaparecer, leve minhas notas ao topo do Trono das Brumas. "
				+ "O dragao anciao Solvyrn conhece a mentira do Chifre Quebrado e "
				+ "como despertar o verdadeiro Terceiro Despertar."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Vaelor esta em Forja de Ferro... o mesmo Mascara-Carmesim do "
				+ "Reator Norte! Preciso impedir a Ordem do Eclipse agora!"
			),
		},
	]
	if not GameManager.get_flag("caldris_notes"):
		EventBus.dialogue_finished.connect(_complete_bastiao, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _complete_bastiao() -> void:
	GameManager.set_flag("caldris_notes", true)
	GameManager.unlock_region("subsolo_bastiao")
	GameManager.unlock_region("forja_ferro")
	EventBus.sfx_requested.emit(SFX_WORD, 0.0)
	EventBus.score_changed.emit(GameManager.score + 120)
	if not GameManager.get_flag("faction_chosen"):
		EventBus.banner_requested.emit(
			"CADERNOS DE CALDRIS RECUPERADOS!",
			"Forja de Ferro aberta! (Dica: escolha sua Faccao em Porto Brasa!)",
			4.0
		)
	else:
		EventBus.banner_requested.emit(
			"ATO III DESBLOQUEADO: FORJA DE FERRO!",
			"Use o Portal Warp para enfrentar a Ordem do Eclipse!",
			4.0
		)
	EventBus.objective_updated.emit("Viaje para Forja de Ferro pelo Portal Warp!")
	EventBus.objective_target_changed.emit(_get_warp_pos(), true)
