extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/canion_nevoas_map.png")
const BGM_CANION: AudioStream = preload("res://src/assets/music/bgm_canion.ogg")
const CALDRIS_TEX: Texture2D = preload("res://src/assets/sprites/caldris_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const ENEMY_TEX: Texture2D = preload("res://src/assets/sprites/spore_wraith_sprite.png")
const SFX_SYLLABLE: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")


func _get_region_id() -> String:
	return "canion_nevoas"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_CANION


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(312.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(456.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.92, 0.98, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 48.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 46.0, 512.0),
		Rect2(722.0, 0.0, 46.0, 512.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"caldris", Vector2(384.0, 174.0), CALDRIS_TEX, "[E] Sir Caldris", _on_npc_interacted
	)
	_spawn_story_npc(
		"syllable_1",
		Vector2(158.0, 236.0),
		SHRINE_TEX,
		"[E] Silaba I: MOR",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"syllable_2",
		Vector2(384.0, 102.0),
		SHRINE_TEX,
		"[E] Silaba II: THAL",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"syllable_3",
		Vector2(610.0, 236.0),
		SHRINE_TEX,
		"[E] Silaba III: VAER",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"raizes_submersas",
		Vector2(656.0, 436.0),
		"[E] Raizes Submersas",
		Color(0.28, 0.96, 0.82, 1.0)
	)

	var spots: Array[Vector2] = [
		Vector2(210.0, 250.0),
		Vector2(558.0, 250.0),
		Vector2(332.0, 146.0),
		Vector2(436.0, 146.0),
		Vector2(384.0, 314.0),
	]
	for idx_c: int in range(spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.HEAVY_SLAMMER
			if idx_c == 4
			else (
				FrostWraith.Archetype.RANGED_CASTER
				if idx_c % 2 == 0
				else FrostWraith.Archetype.BLINK_ASSASSIN
			)
		)
		_spawn_archetype_enemy(
			spots[idx_c], ENEMY_TEX, 82, 17, 68.0, arch, "", Color(0.68, 0.96, 1.0, 1.0)
		)

	_spawn_lore_tablet("codex_19", Vector2(384.0, 224.0))

	_spawn_pickups_and_crates(
		[
			Vector2(118.0, 286.0),
			Vector2(650.0, 286.0),
			Vector2(298.0, 108.0),
			Vector2(470.0, 108.0),
		],
		[Vector2(276.0, 412.0), Vector2(492.0, 412.0)],
		[Vector2(158.0, 294.0), Vector2(610.0, 294.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(158.0, 224.0), "col": Color(0.32, 0.96, 1.0, 0.42)},
		{"pos": Vector2(384.0, 90.0), "col": Color(0.32, 0.96, 1.0, 0.42)},
		{"pos": Vector2(610.0, 224.0), "col": Color(0.32, 0.96, 1.0, 0.42)},
		{"pos": Vector2(384.0, 162.0), "col": Color(0.62, 0.92, 1.0, 0.32)},
	])


func _spawn_ambient_particles() -> void:
	var spray: CPUParticles2D = CPUParticles2D.new()
	spray.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	spray.direction = Vector2(0.0, -1.0)
	spray.spread = 35.0
	spray.gravity = Vector2.ZERO
	spray.initial_velocity_min = 12.0
	spray.initial_velocity_max = 26.0
	spray.amount = 44
	spray.lifetime = 8.0
	spray.preprocess = 4.0
	spray.scale_amount_min = 1.0
	spray.scale_amount_max = 2.0
	spray.color = Color(0.64, 0.96, 1.0, 0.44)
	spray.z_index = 14
	add_child(spray)


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	var cnt: int = GameManager.get_syllable_count()
	if cnt >= 3 and GameManager.get_flag("caldris_met"):
		GameManager.set_flag("canion_done", true)
		EventBus.objective_updated.emit(
			"MOR-THAL-VAER completa! Viaje a Limiar das Cinzas no Portal Warp!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	elif cnt < 3:
		EventBus.objective_updated.emit(
			"Colete as 3 Silabas da Palavra da Mortalidade (%d/3) e fale com Caldris." % cnt
		)
		if not GameManager.get_flag("syllable_1"):
			EventBus.objective_target_changed.emit(Vector2(158.0, 236.0), true)
		elif not GameManager.get_flag("syllable_2"):
			EventBus.objective_target_changed.emit(Vector2(384.0, 102.0), true)
		else:
			EventBus.objective_target_changed.emit(Vector2(610.0, 236.0), true)
	else:
		EventBus.objective_updated.emit("Fale com Sir Caldris na ilha norte.")
		EventBus.objective_target_changed.emit(Vector2(384.0, 174.0), true)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "caldris":
		_talk_caldris()
	elif npc_id == "syllable_1":
		_collect_syllable("syllable_1", "MOR", "Ruptura do Imortal")
	elif npc_id == "syllable_2":
		_collect_syllable("syllable_2", "THAL", "Finitude do Tempo")
	elif npc_id == "syllable_3":
		_collect_syllable("syllable_3", "VAER", "Queda dos Deuses")


func _collect_syllable(flag: String, code: String, subtitle: String) -> void:
	if GameManager.get_flag(flag):
		var already: Array[Dictionary] = [
			{
				"speaker": "Santuario de " + code,
				"portrait": "kaelen",
				"text": "A silaba %s (%s) ja ecoa nas runas do seu braco." % [code, subtitle],
			},
		]
		EventBus.dialogue_requested.emit(already)
		return

	GameManager.set_flag(flag, true)
	AudioManager.duck_music_for_voice(-5.5, 0.8)
	EventBus.sfx_requested.emit(SFX_SYLLABLE, 0.0)
	EventBus.camera_shake_requested.emit(4.2, 0.32)
	if _player != null:
		_player.add_energy(100.0)
	EventBus.score_changed.emit(GameManager.score + 90)
	var cnt: int = GameManager.get_syllable_count()
	EventBus.rune_word_learned.emit(
		"%s (%d/3)" % [code, cnt],
		"Palavra da Mortalidade — %s" % subtitle
	)
	if cnt == 3:
		EventBus.banner_requested.emit(
			"PALAVRA DA MORTALIDADE: MOR-THAL-VAER!",
			"O grito que pode tornar Valkharon mortal foi forjado!",
			4.2
		)
	_refresh_objective()


func _talk_caldris() -> void:
	var lines: Array[Dictionary] = [
		{
			"speaker": "Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Entao um batedor finalmente seguiu meus cadernos... Veja meu "
				+ "braco cristalizado: e o preco de estudar o Nucleo sem a Voz."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Sir Caldris! Vaelor sequestrou Lorian e ativou um selo mental em "
				+ "Vesper. Solvyrn contou tudo sobre o Pacto do Chifre Quebrado."
			),
		},
		{
			"speaker": "Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Tome minha Chave de Ressonancia. Em Limiar das Cinzas voce tera "
				+ "duas escolhas impossiveis: arriscar o ritual para salvar Vesper "
				+ "do dominio de Vaelor... e encarar o Conselho da Tregua sobre Solvyrn."
			),
		},
		{
			"speaker": "Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Se voce salvar Vesper, ela conhecera a falha no escudo carmesim "
				+ "de Vaelor no Ato V. Va — complete MOR-THAL-VAER e marche ao Limiar!"
			),
		},
	]
	if not GameManager.get_flag("caldris_met"):
		EventBus.dialogue_finished.connect(_finish_caldris, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _finish_caldris() -> void:
	GameManager.set_flag("caldris_met", true)
	GameManager.unlock_region("raizes_submersas")
	GameManager.progression.start_quest("q12")
	GameManager.progression.add_affinity("caldris", 15)
	EventBus.score_changed.emit(GameManager.score + 100)
	EventBus.banner_requested.emit(
		"RAIZES SUBMERSAS DESBLOQUEADA!",
		"Ajude Sir Caldris a coletar o Antidoto de Cristal (Missao Q12)!",
		3.6
	)
	_refresh_objective()
