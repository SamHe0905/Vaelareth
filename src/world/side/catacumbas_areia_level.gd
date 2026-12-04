extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/catacumbas_areia_map.png")
const BGM_CAT: AudioStream = preload("res://src/assets/music/bgm_dunas.ogg")
const AUTO_TEX: Texture2D = preload("res://src/assets/sprites/desert_automaton_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SFX_REWARD: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

var _puzzle: PuzzleController
var _elite: FrostWraith = null


func _get_region_id() -> String:
	return "catacumbas_areia"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_CAT


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(296.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(472.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(1.0, 0.94, 0.86, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 54.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 60.0, 512.0),
		Rect2(708.0, 0.0, 60.0, 512.0),
		Rect2(60.0, 154.0, 260.0, 24.0),
		Rect2(448.0, 154.0, 260.0, 24.0),
	]


func _spawn_region_content() -> void:
	_spawn_zone_doorway(
		"dunas_clamor",
		Vector2(384.0, 474.0),
		"[E] Voltar as Dunas",
		Color(0.98, 0.72, 0.34, 1.0)
	)
	_spawn_story_npc(
		"obelisk_clue",
		Vector2(384.0, 386.0),
		SHRINE_TEX,
		"[E] Ler Pista da Sequencia",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"sand_vault",
		Vector2(384.0, 98.0),
		SHRINE_TEX,
		"[E] Cofre de Noctis",
		_on_npc_interacted
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 166.0), 128.0, Color(0.98, 0.68, 0.28, 1.0), 4
	)
	# Order: I SOL (NE) -> II DUNA (SW) -> III NUCLEO (NW) -> IV CINZA (SE)
	var p0: RuneOrderPillar = _spawn_order_pillar(
		Vector2(574.0, 224.0), 0, "SOL", Color(1.0, 0.84, 0.30, 1.0)
	)
	var p1: RuneOrderPillar = _spawn_order_pillar(
		Vector2(194.0, 344.0), 1, "DUNA", Color(0.98, 0.58, 0.28, 1.0)
	)
	var p2: RuneOrderPillar = _spawn_order_pillar(
		Vector2(194.0, 224.0), 2, "NUCLEO", Color(0.42, 0.92, 1.0, 1.0)
	)
	var p3: RuneOrderPillar = _spawn_order_pillar(
		Vector2(574.0, 344.0), 3, "CINZA", Color(0.84, 0.56, 1.0, 1.0)
	)

	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_sequence("catacumbas_seq", "puzzle_catacumbas_solved", gate, [p0, p1, p2, p3])
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(298.0, 286.0), AUTO_TEX, 70, 15, 62.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)
	_spawn_archetype_enemy(
		Vector2(470.0, 286.0), AUTO_TEX, 64, 15, 68.0, FrostWraith.Archetype.BLINK_ASSASSIN
	)
	_elite = _spawn_archetype_enemy(
		Vector2(384.0, 124.0),
		AUTO_TEX,
		150,
		18,
		68.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"",
		Color(0.86, 0.44, 1.0, 1.0)
	)

	_spawn_pickups_and_crates(
		[Vector2(138.0, 284.0), Vector2(630.0, 284.0), Vector2(286.0, 108.0)],
		[Vector2(236.0, 412.0), Vector2(532.0, 412.0)],
		[Vector2(482.0, 108.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 96.0), "col": Color(1.0, 0.72, 0.30, 0.44)},
		{"pos": Vector2(384.0, 376.0), "col": Color(0.98, 0.64, 0.28, 0.30)},
	])


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("catacumbas_areia_done"):
		EventBus.objective_updated.emit("Catacumbas saqueadas! Volte as Dunas pelo arco sul.")
		EventBus.objective_target_changed.emit(Vector2(384.0, 474.0), true)
	elif GameManager.get_flag("puzzle_catacumbas_solved"):
		EventBus.objective_updated.emit(
			"Derrote o Guardiao de Obsidiana e abra o Cofre de Noctis!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 98.0), true)
	else:
		EventBus.objective_updated.emit(
			"Leia o obelisco central e ative os 4 pilares na ordem correta!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 386.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 80)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "obelisk_clue":
		var clue: Array[Dictionary] = [
			{
				"speaker": "Obelisco das Catacumbas",
				"portrait": "varek",
				"text": (
					"Inscricao Antiga: 'Primeiro o SOL queima; depois a DUNA "
					+ "engole; entao o NUCLEO desperta; por fim so resta a CINZA.' "
					+ "(Ative com [E] ou golpe [J] nessa ordem!)"
				),
			},
		]
		EventBus.dialogue_requested.emit(clue)
	elif npc_id == "sand_vault":
		if (
			is_instance_valid(_elite)
			and not _elite.health_component.is_dead
			and not GameManager.get_flag("catacumbas_areia_done")
		):
			var warn: Array[Dictionary] = [
				{
					"speaker": "Cofre de Noctis",
					"portrait": "kaelen",
					"text": "Neutralize o Guardiao de Obsidiana para destravar o cofre!",
				},
			]
			EventBus.dialogue_requested.emit(warn)
			return
		if not GameManager.get_flag("catacumbas_areia_done"):
			GameManager.set_flag("catacumbas_areia_done", true)
			GameManager.score += 220
			EventBus.score_changed.emit(GameManager.score)
			GameManager.progression.skill_points += 1
			GameManager.progression.add_xp(180)
			GameManager.progression.unlock_relic("olho_dunas", false)
			EventBus.sfx_requested.emit(SFX_REWARD, 0.0)
			EventBus.banner_requested.emit(
				"COFRE DE NOCTIS ABERTO!",
				"+220 Core, +1 SP e +180 XP! Arquivos secretos das Dunas obtidos.",
				3.8
			)
			_refresh_objective()
		else:
			var done_msg: Array[Dictionary] = [
				{
					"speaker": "Cofre de Noctis",
					"portrait": "kaelen",
					"text": "Os registros e fragmentos do cofre ja estao consigo.",
				},
			]
			EventBus.dialogue_requested.emit(done_msg)
