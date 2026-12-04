extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/altar_eternidade_map.png")
const BGM_FENDA: AudioStream = preload("res://src/assets/music/bgm_fenda.ogg")
const BGM_FINAL: AudioStream = preload("res://src/assets/music/bgm_final_boss.ogg")
const ELARA_TEX: Texture2D = preload("res://src/assets/sprites/elara_sprite.png")
const KORA_TEX: Texture2D = preload("res://src/assets/sprites/kora_sprite.png")
const LORIAN_BOSS_TEX: Texture2D = preload("res://src/assets/sprites/lorian_boss.png")
const VALKHARON_TEX: Texture2D = preload("res://src/assets/sprites/valkharon_boss.png")
const BOSS_SCENE: PackedScene = preload("res://src/entities/enemies/campaign_boss.tscn")
const SFX_ROAR: AudioStream = preload("res://src/assets/sfx/sfx_dragon_roar.wav")
const SFX_SYLLABLE: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

var _lorian_npc: StoryNpc = null
var _stage: int = 0


func _get_region_id() -> String:
	return "altar_eternidade"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_FENDA


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 426.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(286.0, 412.0)


func _get_warp_pos() -> Vector2:
	return Vector2(482.0, 412.0)


func _get_ambient_tint() -> Color:
	return Color(0.98, 0.94, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 474.0, 768.0, 38.0),
		Rect2(0.0, 0.0, 82.0, 512.0),
		Rect2(686.0, 0.0, 82.0, 512.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"elara_altar", Vector2(226.0, 396.0), ELARA_TEX, "[E] Elara", _on_npc_interacted
	)
	_spawn_story_npc(
		"kora_altar", Vector2(542.0, 396.0), KORA_TEX, "[E] Kora", _on_npc_interacted, true
	)
	_lorian_npc = _spawn_story_npc(
		"lorian_throne",
		Vector2(384.0, 186.0),
		LORIAN_BOSS_TEX,
		"[E] Confrontar Lorian",
		_on_npc_interacted
	)

	_spawn_pickups_and_crates(
		[],
		[],
		[
			Vector2(174.0, 264.0),
			Vector2(594.0, 264.0),
			Vector2(246.0, 146.0),
			Vector2(522.0, 146.0),
		]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 180.0), "col": Color(0.88, 0.30, 0.96, 0.44)},
		{"pos": Vector2(384.0, 264.0), "col": Color(1.0, 0.84, 0.36, 0.34)},
	])


func _spawn_ambient_particles() -> void:
	var stars: CPUParticles2D = CPUParticles2D.new()
	stars.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	stars.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	stars.direction = Vector2(0.0, -1.0)
	stars.spread = 45.0
	stars.gravity = Vector2.ZERO
	stars.initial_velocity_min = 12.0
	stars.initial_velocity_max = 28.0
	stars.amount = 56
	stars.lifetime = 9.0
	stars.preprocess = 4.0
	stars.scale_amount_min = 1.0
	stars.scale_amount_max = 2.0
	stars.color = Color(1.0, 0.82, 0.42, 0.54)
	stars.z_index = 14
	add_child(stars)


func _on_region_ready() -> void:
	EventBus.objective_updated.emit(
		"Aproxime-se do Altar e confronte Lorian, o Rei de Duas Faces!"
	)
	EventBus.objective_target_changed.emit(Vector2(384.0, 186.0), true)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "elara_altar" or npc_id == "kora_altar":
		var sup: Array[Dictionary] = [
			{
				"speaker": "Elara",
				"portrait": "elara",
				"text": (
					"Lorian ainda esta lutando por dentro! Nao recue, Kaelen — "
					+ "eu e Kora vamos sustentar o elo de Porto Brasa!"
				),
			},
		]
		EventBus.dialogue_requested.emit(sup)
	elif npc_id == "lorian_throne" and _stage == 0:
		_start_lorian_intro()


func _start_lorian_intro() -> void:
	_stage = 1
	var lines: Array[Dictionary] = [
		{
			"speaker": "Lorian, Rei de Duas Faces",
			"portrait": "lorian_boss",
			"text": (
				"Kaelen... corra! A coroa abissal esta falando pela minha boca... "
				+ "Valkharon quer devorar todos os Nucleos de Vaelareth!"
			),
		},
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": "Lorian, olhe para nos! Lembre-se do por do sol em Porto Brasa!",
		},
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": "Quebre a aura da coroa, Kaelen! So assim ele consegue retomar o controle!",
		},
	]
	EventBus.dialogue_finished.connect(_spawn_lorian_boss, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _spawn_lorian_boss() -> void:
	if is_instance_valid(_lorian_npc):
		_lorian_npc.queue_free()
	EventBus.music_requested.emit(BGM_FINAL, 0.5)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "lorian_two_faces"
	boss.display_name = "Lorian, Rei de Duas Faces"
	boss.max_hp_value = 340
	boss.attack_damage = 19
	boss.move_speed = 90.0
	boss.total_phases = 2
	boss.phase2_title = "LORIAN: COROA PARTIDA DO ABISMO!"
	boss.boss_texture = LORIAN_BOSS_TEX
	boss.bolt_tint = Color(0.84, 0.34, 1.0, 1.0)
	boss.aura_color = Color(0.92, 0.28, 0.72, 1.0)
	boss.score_reward = 300
	boss.position = Vector2(384.0, 186.0)
	boss.boss_finished.connect(_on_lorian_freed)
	_ysort.add_child(boss)


func _on_lorian_freed(_id: String) -> void:
	GameManager.set_flag("lorian_defeated", true)
	_stage = 2
	if _player != null:
		_player.health_component.heal(_player.health_component.max_hp)
		_player.add_energy(100.0)
	var full_bond: bool = (
		GameManager.get_flag("porto_dock_scene")
		and GameManager.get_flag("q07_done")
		and GameManager.get_flag("q17_done")
	)
	var dock_line: String = (
		"Eu ouvi o rosario de Porto Brasa e lembro de cada palavra no Subsolo, "
		+ "Kaelen! Nao sou uma peca — sou seu irmao! Prendi as asas de Valkharon!"
		if full_bond
		else (
			"Eu... lembrei do cais de Porto Brasa, Kaelen! Vou usar meu ultimo "
			+ "sopro para arrancar Valkharon do meu corpo e prender suas asas!"
			if GameManager.get_flag("porto_dock_scene")
			else "A coroa rachou... estou expulsando Valkharon de dentro de mim! Acabe com ele!"
		)
	)
	var transition_lines: Array[Dictionary] = [
		{"speaker": "Lorian", "portrait": "lorian", "text": dock_line},
		{
			"speaker": "Valkharon, o Devorador de Nucleos",
			"portrait": "valkharon",
			"text": (
				"INSOLENTES! MIL ANOS PRESO PELA CONCORDIA DE FERRO — E AGORA "
				+ "DEVORAREI A TORRE, AS NACOES E O PROPRIO CEU DE VAELARETH!"
			),
		},
	]
	if GameManager.solvyrn_fate == "spared":
		transition_lines.append({
			"speaker": "Solvyrn, o Asas-de-Cinza",
			"portrait": "solvyrn",
			"text": (
				"NAO ENQUANTO EU RESPIRAR, IRMAO! Kaelen, minhas chamas cinzas "
				+ "racharam a couraca dele — grite a Palavra da Mortalidade!"
			),
		})
	else:
		transition_lines.append({
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"MOR-THAL-VAER! Pela cicatriz do Reator Norte, por Lorian e por "
				+ "todo o mundo mortal — caia agora, Valkharon!"
			),
		})
	EventBus.dialogue_finished.connect(_spawn_valkharon_final, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(transition_lines)


func _spawn_valkharon_final() -> void:
	EventBus.sfx_requested.emit(SFX_ROAR, 0.0)
	EventBus.sfx_requested.emit(SFX_SYLLABLE, 0.0)
	EventBus.camera_shake_requested.emit(7.0, 0.55)
	var has_solvyrn: bool = (GameManager.solvyrn_fate == "spared")
	if has_solvyrn:
		EventBus.banner_requested.emit(
			"SOLVYRN ENFRAQUECEU VALKHARON!",
			"A couraca primordial foi rachada pela Chama Cinza!",
			3.4
		)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "valkharon_final"
	boss.display_name = "Valkharon, Devorador de Nucleos"
	boss.max_hp_value = 430 if has_solvyrn else 500
	boss.damage_reduction = 0.0 if has_solvyrn else 0.14
	boss.attack_damage = 21
	boss.move_speed = 82.0
	boss.total_phases = 3
	boss.phase2_title = "VALKHARON: DEVORADOR DE NUCLEOS!"
	boss.phase3_title = "MOR-THAL-VAER: QUEDA DO PRIMORDIAL!"
	boss.boss_texture = VALKHARON_TEX
	boss.bolt_tint = Color(1.0, 0.30, 0.56, 1.0)
	boss.aura_color = Color(0.96, 0.24, 0.68, 1.0)
	boss.is_flying = true
	boss.score_reward = 500
	boss.position = Vector2(384.0, 152.0)
	boss.boss_finished.connect(_on_valkharon_defeated)
	_ysort.add_child(boss)
	EventBus.objective_updated.emit(
		"Batalha Final! Derrote Valkharon com o 3o Despertar [L/Q]!"
	)


func _on_valkharon_defeated(_id: String) -> void:
	GameManager.set_flag("valkharon_defeated", true)
	_save_current_progress()
	var victory_lines: Array[Dictionary] = [
		{
			"speaker": "Valkharon, o Devorador de Nucleos",
			"portrait": "valkharon",
			"text": (
				"A Palavra da Mortalidade... um mortal sustentou o Terceiro "
				+ "Despertar ate o fim... A Fenda... se fecha..."
			),
		},
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": (
				"Conseguimos, Kaelen! O ceu de Vaelareth esta clareando pela "
				+ "primeira vez em mil anos!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_go_to_epilogue, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(victory_lines)


func _go_to_epilogue() -> void:
	GameManager.change_scene(GameManager.EPILOGUE_SCENE, GameManager.GameState.MAIN_MENU)
