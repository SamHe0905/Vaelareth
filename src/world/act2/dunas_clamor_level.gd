extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/dunas_clamor_map.png")
const BGM_DUNAS: AudioStream = preload("res://src/assets/music/bgm_dunas.ogg")
const VAREK_TEX: Texture2D = preload("res://src/assets/sprites/varek_sprite.png")
const VESPER_TEX: Texture2D = preload("res://src/assets/sprites/vesper_sprite.png")
const ENEMY_TEX: Texture2D = preload("res://src/assets/sprites/desert_automaton_sprite.png")
const SFX_HEAL: AudioStream = preload("res://src/assets/sfx/sfx_heal.wav")

var _guardians: Array[FrostWraith] = []


func _get_region_id() -> String:
	return "dunas_clamor"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_DUNAS


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(1.0, 0.96, 0.90, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 62.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 44.0, 512.0),
		Rect2(724.0, 0.0, 44.0, 512.0),
		Rect2(44.0, 210.0, 168.0, 86.0),
		Rect2(556.0, 210.0, 168.0, 86.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"varek", Vector2(246.0, 396.0), VAREK_TEX, "[E] Alto-Cmdt. Varek", _on_npc_interacted
	)
	_spawn_story_npc(
		"noctis_deserter",
		Vector2(616.0, 396.0),
		VAREK_TEX,
		"[E] Operario Desertor",
		_on_npc_interacted,
		true
	)
	_spawn_story_npc(
		"vesper", Vector2(384.0, 118.0), VESPER_TEX, "[E] Resgatar Vesper", _on_npc_interacted
	)
	_spawn_zone_doorway(
		"catacumbas_areia",
		Vector2(676.0, 442.0),
		"[E] Catacumbas de Areia",
		Color(0.98, 0.72, 0.34, 1.0)
	)

	var enemy_spots: Array[Vector2] = [
		Vector2(296.0, 260.0),
		Vector2(472.0, 260.0),
		Vector2(318.0, 164.0),
		Vector2(452.0, 164.0),
	]
	for idx_e: int in range(enemy_spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.RANGED_CASTER
			if idx_e % 2 == 1
			else FrostWraith.Archetype.HEAVY_SLAMMER
		)
		var e: FrostWraith = _spawn_archetype_enemy(
			enemy_spots[idx_e], ENEMY_TEX, 58, 14, 58.0, arch
		)
		_guardians.append(e)

	if not GameManager.progression.defeated_elites.has("hunt_02"):
		_spawn_archetype_enemy(
			Vector2(578.0, 152.0),
			ENEMY_TEX,
			160,
			17,
			62.0,
			FrostWraith.Archetype.ELITE_CAPTAIN,
			"hunt_02",
			Color(1.0, 0.72, 0.36, 1.0)
		)

	_spawn_lore_tablet("codex_05", Vector2(148.0, 396.0))
	_spawn_lore_tablet("codex_06", Vector2(296.0, 118.0))

	_spawn_pickups_and_crates(
		[
			Vector2(184.0, 360.0),
			Vector2(582.0, 360.0),
			Vector2(244.0, 146.0),
			Vector2(524.0, 146.0),
		],
		[Vector2(216.0, 412.0), Vector2(548.0, 412.0), Vector2(384.0, 200.0)],
		[Vector2(262.0, 120.0), Vector2(506.0, 120.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 96.0), "col": Color(1.0, 0.68, 0.28, 0.36)},
		{"pos": Vector2(246.0, 384.0), "col": Color(0.68, 0.34, 1.0, 0.28)},
		{"pos": Vector2(464.0, 418.0), "col": Color(0.32, 0.92, 1.0, 0.34)},
	])


func _spawn_ambient_particles() -> void:
	var sand: CPUParticles2D = CPUParticles2D.new()
	sand.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	sand.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sand.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, float(WORLD_H) * 0.5)
	sand.direction = Vector2(1.0, 0.22)
	sand.spread = 10.0
	sand.gravity = Vector2.ZERO
	sand.initial_velocity_min = 28.0
	sand.initial_velocity_max = 48.0
	sand.amount = 42
	sand.lifetime = 8.0
	sand.preprocess = 4.0
	sand.scale_amount_min = 1.0
	sand.scale_amount_max = 2.0
	sand.color = Color(0.98, 0.80, 0.52, 0.36)
	sand.z_index = 14
	add_child(sand)


func _on_region_ready() -> void:
	if GameManager.get_flag("vesper_bonded"):
		EventBus.objective_updated.emit(
			"Dunas concluidas! Siga para Selva, Porto Brasa ou Bastiao."
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit("Resgate Vesper no tumulo draconico ao norte.")
		EventBus.objective_target_changed.emit(Vector2(384.0, 118.0), true)


func _count_alive_guardians() -> int:
	var alive: int = 0
	for g: FrostWraith in _guardians:
		if is_instance_valid(g) and not g.health_component.is_dead:
			alive += 1
	return alive


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "varek":
		var v_lines: Array[Dictionary] = [
			{
				"speaker": "Alto-Comandante Varek",
				"portrait": "varek",
				"text": (
					"Batedor da Torre... Estas torres de extracao mantem o Imperio "
					+ "de Noctis de pe. Se quer sobreviver aos dragoes, precisara de "
					+ "forca de verdade — nao dos discursos moles de Solaria."
				),
			},
			{
				"speaker": "Alto-Comandante Varek",
				"portrait": "varek",
				"text": (
					"Uma pesquisadora da sua Torre entrou no tumulo ao norte e "
					+ "despertou nossos automatons corrompidos. Limpe a area e "
					+ "encontre-me em Porto Brasa quando decidir a quem servir."
				),
			},
		]
		EventBus.dialogue_requested.emit(v_lines)
	elif npc_id == "noctis_deserter":
		var was_q03: bool = GameManager.get_flag("q03_done")
		if not was_q03:
			GameManager.progression.start_quest("q03")
			EventBus.dialogue_finished.connect(_finish_q03, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(DialogueActsEarly.act2_noctis_deserters(was_q03))
	elif npc_id == "vesper":
		_handle_vesper_scene()


func _finish_q03() -> void:
	GameManager.progression.complete_quest("q03", GameManager.story_flags)


func _handle_vesper_scene() -> void:
	if _count_alive_guardians() > 0 and not GameManager.get_flag("vesper_bonded"):
		var warn: Array[Dictionary] = [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Ei! Voce e o famoso batedor das runas? Antes de posar de heroi, "
					+ "derrote os automatons ao redor do tumulo — minha Core Lens esta "
					+ "superaquecendo!"
				),
			},
		]
		EventBus.dialogue_requested.emit(warn)
		return

	if not GameManager.get_flag("vesper_bonded"):
		var bond_lines: Array[Dictionary] = [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Ufa... ate que voce luta bem para alguem que entra em tumbas "
					+ "sem recalibrar os estabilizadores. Deixe-me ver esse braco "
					+ "runico com a minha Core Lens..."
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Argh! A marca esta queimando de novo... a energia do tumulo "
					+ "esta puxando a Forca para fora de controle!"
				),
			},
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Sobrecarga de ressonancia?! Idiota, nao afaste a mao — se eu "
					+ "inverter o prisma da lente agora eu absorvo o pico por voce! "
					+ "Aguenta firme, Kaelen!"
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Vesper, voce queimou sua propria lente para me salvar... "
					+ "Obrigado. Eu devo uma a voce."
				),
			},
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Anote na conta, batedor. So nao morra antes de descobrirmos o "
					+ "que a Torre e a Ordem do Eclipse realmente estao escondendo. "
					+ "Nos vemos em Porto Brasa!"
				),
			},
		]
		EventBus.dialogue_finished.connect(_complete_vesper_bond, CONNECT_ONE_SHOT)
		EventBus.dialogue_requested.emit(bond_lines)
	else:
		var after_lines: Array[Dictionary] = [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Seu pulso runico esta estavel agora. Siga para Selva do Lamento, "
					+ "Porto Brasa e Bastiao Quebrado — Lorian e Elara ja estao no cais."
				),
			},
		]
		EventBus.dialogue_requested.emit(after_lines)


func _complete_vesper_bond() -> void:
	GameManager.set_flag("vesper_bonded", true)
	GameManager.set_flag("dunas_done", true)
	GameManager.progression.start_quest("q04")
	GameManager.progression.complete_quest("q04", GameManager.story_flags)
	GameManager.progression.add_affinity("vesper", 25)
	EventBus.sfx_requested.emit(SFX_HEAL, 0.0)
	EventBus.camera_shake_requested.emit(3.5, 0.25)
	if _player != null:
		_player.health_component.heal(_player.health_component.max_hp)
		_player.add_energy(100.0)
	EventBus.score_changed.emit(GameManager.score + 100)
	EventBus.banner_requested.emit(
		"VINCULO FORJADO: VESPER",
		"Sobrecarga estabilizada! +100 Fragmentos Core e Forca cheia.",
		3.6
	)
	EventBus.objective_updated.emit(
		"Dunas concluidas! Use o Portal Warp para Selva ou Porto Brasa."
	)
	EventBus.objective_target_changed.emit(_get_warp_pos(), true)
