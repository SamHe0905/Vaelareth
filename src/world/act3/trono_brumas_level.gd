extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/trono_brumas_map.png")
const BGM_TRONO: AudioStream = preload("res://src/assets/music/bgm_trono_brumas.ogg")
const AMB_WIND: AudioStream = preload("res://src/assets/music/amb_blizzard.ogg")
const SOLVYRN_TEX: Texture2D = preload("res://src/assets/sprites/solvyrn_boss.png")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const WARDEN_TEX: Texture2D = preload("res://src/assets/sprites/ash_warden_sprite.png")
const SFX_ROAR: AudioStream = preload("res://src/assets/sfx/sfx_dragon_roar.wav")
const SFX_BM3: AudioStream = preload("res://src/assets/sfx/sfx_bm3_activate.wav")

var _solvyrn_sprite: Sprite2D = null
var _solvyrn_time: float = 0.0
var _theron_spawned: bool = false


func _get_region_id() -> String:
	return "trono_brumas"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_TRONO


func _get_ambience_stream() -> AudioStream:
	return AMB_WIND


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(316.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(452.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.97, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 76.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 132.0, 512.0),
		Rect2(636.0, 0.0, 132.0, 512.0),
		Rect2(132.0, 260.0, 134.0, 252.0),
		Rect2(502.0, 260.0, 134.0, 252.0),
	]


func _process(delta: float) -> void:
	super._process(delta)
	_solvyrn_time += delta
	if _solvyrn_sprite != null:
		var pulse: float = sin(_solvyrn_time * 2.2)
		_solvyrn_sprite.scale = Vector2(1.0 + pulse * 0.025, 1.0 - pulse * 0.02)
		_solvyrn_sprite.position.y = 112.0 + sin(_solvyrn_time * 1.6) * 3.0


func _spawn_region_content() -> void:
	# Colossal Ash-Winged Dragon Solvyrn perched on the summit
	_solvyrn_sprite = Sprite2D.new()
	_solvyrn_sprite.texture = SOLVYRN_TEX
	_solvyrn_sprite.position = Vector2(384.0, 112.0)
	_solvyrn_sprite.z_index = 2
	add_child(_solvyrn_sprite)

	# Interactive trigger in front of Solvyrn
	var talk_node: StoryNpc = _spawn_story_npc(
		"solvyrn", Vector2(384.0, 188.0), null, "[E] Falar com Solvyrn", _on_npc_interacted
	)
	talk_node.sprite.visible = false

	_spawn_story_npc(
		"elara_trono",
		Vector2(342.0, 368.0),
		ELARA_TEX,
		"[E] Elara (Crise de Fe)",
		_on_npc_interacted
	)
	_spawn_lore_tablet("codex_16", Vector2(228.0, 212.0))
	_spawn_lore_tablet("codex_17", Vector2(540.0, 212.0))
	_spawn_lore_tablet("codex_18", Vector2(426.0, 368.0))
	EventBus.codex_unlocked.connect(_on_trono_codex_unlocked)
	EventBus.elite_defeated.connect(_on_trono_elite_defeated)

	_spawn_pickups_and_crates(
		[Vector2(246.0, 198.0), Vector2(522.0, 198.0), Vector2(384.0, 320.0)],
		[],
		[Vector2(304.0, 232.0), Vector2(464.0, 232.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 126.0), "col": Color(1.0, 0.72, 0.30, 0.45)},
		{"pos": Vector2(232.0, 162.0), "col": Color(1.0, 0.68, 0.28, 0.36)},
		{"pos": Vector2(536.0, 162.0), "col": Color(1.0, 0.68, 0.28, 0.36)},
		{"pos": Vector2(452.0, 418.0), "col": Color(0.32, 0.92, 1.0, 0.34)},
	])


func _spawn_ambient_particles() -> void:
	var mist: CPUParticles2D = CPUParticles2D.new()
	mist.position = Vector2(float(WORLD_W) * 0.5, 0.0)
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(float(WORLD_W) * 0.55, 24.0)
	mist.direction = Vector2(-0.4, 0.9)
	mist.spread = 18.0
	mist.gravity = Vector2.ZERO
	mist.initial_velocity_min = 18.0
	mist.initial_velocity_max = 34.0
	mist.amount = 48
	mist.lifetime = 12.0
	mist.preprocess = 6.0
	mist.scale_amount_min = 1.0
	mist.scale_amount_max = 2.0
	mist.color = Color(0.92, 0.96, 1.0, 0.44)
	mist.z_index = 14
	add_child(mist)


func _on_region_ready() -> void:
	if GameManager.get_flag("solvyrn_met"):
		EventBus.objective_updated.emit(
			"Ato IV aberto! Viaje ao Canion das Nevoas pelo Portal Warp!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit(
			"Suba a escadaria e fale com o dragao anciao Solvyrn."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 188.0), true)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "elara_trono":
		var was_q10: bool = GameManager.get_flag("q10_done")
		if not was_q10:
			GameManager.progression.start_quest("q10")
			EventBus.dialogue_finished.connect(_finish_elara_q10, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(DialogueActsLate.act3_elara_crisis(was_q10))
		return
	if npc_id != "solvyrn":
		return


func _finish_elara_q10() -> void:
	GameManager.progression.complete_quest("q10", GameManager.story_flags)


func _on_trono_codex_unlocked(_eid: String, _title: String) -> void:
	var prog: PlayerProgression = GameManager.progression
	var has_all_three: bool = (
		prog.unlocked_codex.has("codex_16")
		and prog.unlocked_codex.has("codex_17")
		and prog.unlocked_codex.has("codex_18")
	)
	if has_all_three and not _theron_spawned and not prog.defeated_elites.has("hunt_07"):
		_theron_spawned = true
		prog.start_quest("q11")
		EventBus.dialogue_finished.connect(_spawn_theron_echo, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(DialogueActsLate.act3_theron_echo())


func _spawn_theron_echo() -> void:
	_spawn_archetype_enemy(
		Vector2(384.0, 266.0),
		WARDEN_TEX,
		210,
		20,
		72.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"hunt_07",
		Color(0.98, 0.84, 0.42, 1.0)
	)


func _on_trono_elite_defeated(hunt_id: String) -> void:
	if hunt_id == "hunt_07":
		GameManager.progression.complete_quest("q11", GameManager.story_flags)
	if GameManager.get_flag("solvyrn_met"):
		var repeat_lines: Array[Dictionary] = [
			{
				"speaker": "Solvyrn, o Asas-de-Cinza",
				"portrait": "solvyrn",
				"text": (
					"A Palavra da Mortalidade espera no Canion das Nevoas, mortal. "
					+ "Quando o Conselho da Tregua julgar meu destino em Limiar das "
					+ "Cinzas, decida pelo que seu proprio coracao julgar justo."
				),
			},
		]
		EventBus.dialogue_requested.emit(repeat_lines)
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Solvyrn, o Asas-de-Cinza",
			"portrait": "solvyrn",
			"text": (
				"Aproxime-se, filho da cicatriz. Ha mil anos nao sinto a Voz "
				+ "ressoar tao forte num mortal... e vejo que Aldric enviou voce "
				+ "sem contar a verdade."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Solvyrn! Seu chifre esquerdo esta quebrado... e em Geada Rubra, "
				+ "o Olho Core do Sabio Aldric pulsou quando tocou minhas runas!"
			),
		},
		{
			"speaker": "Solvyrn, o Asas-de-Cinza",
			"portrait": "solvyrn",
			"text": (
				"Entao voce juntou as pecas. Eu me rebelei contra meu irmao "
				+ "Valkharon ao lado de Theron e dos Sete Sabios. Mas o preco da "
				+ "vitoria foi o Pacto do Chifre Quebrado."
			),
		},
		{
			"speaker": "Solvyrn, o Asas-de-Cinza",
			"portrait": "solvyrn",
			"text": (
				"O Olho Core de Aldric e o proprio reator-matriz da Torre dos "
				+ "Sabios foram forjados com estilhacos do meu chifre arrancado — "
				+ "uma mentira que a Torre apagou de todos os livros."
			),
		},
		{
			"speaker": "Solvyrn, o Asas-de-Cinza",
			"portrait": "solvyrn",
			"text": (
				"Ainda assim, nao abandonarei Vaelareth ao Devorador de Nucleos. "
				+ "Receba a Chama Cinza — desperte plenamente o Terceiro Despertar "
				+ "e busque as tres silabas da Palavra da Mortalidade no Canion!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_awaken_full_bm3, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _awaken_full_bm3() -> void:
	GameManager.set_flag("solvyrn_met", true)
	GameManager.unlock_region("canion_nevoas")
	GameManager.unlock_region("limiar_cinzas")
	AudioManager.duck_music_for_voice(-5.5, 0.9)
	EventBus.sfx_requested.emit(SFX_ROAR, 0.0)
	EventBus.sfx_requested.emit(SFX_BM3, 0.0)
	EventBus.camera_shake_requested.emit(5.5, 0.45)
	if _player != null:
		_player.health_component.heal(_player.health_component.max_hp)
		_player.add_energy(100.0)
	EventBus.score_changed.emit(GameManager.score + 150)
	EventBus.banner_requested.emit(
		"TERCEIRO DESPERTAR PLENO!",
		"BM3 fortalecido (+2.5s & +12% Dano)! Ato IV aberto: Canion e Limiar.",
		4.2
	)
	EventBus.objective_updated.emit(
		"Viaje ao Canion das Nevoas para coletar as 3 silabas da Mortalidade!"
	)
	EventBus.objective_target_changed.emit(_get_warp_pos(), true)
