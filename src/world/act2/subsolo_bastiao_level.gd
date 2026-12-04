extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/subsolo_bastiao_map.png")
const BGM_SUBSOLO: AudioStream = preload("res://src/assets/music/bgm_bastiao.ogg")
const LORIAN_TEX: Texture2D = preload("res://src/assets/sprites/lorian_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const AUTO_TEX: Texture2D = preload("res://src/assets/sprites/desert_automaton_sprite.png")
const ZEALOT_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_zealot_sprite.png")

var _unit_zero: FrostWraith = null
var _puzzle: PuzzleController = null


func _get_region_id() -> String:
	return "subsolo_bastiao"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_SUBSOLO


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 448.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.90, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 42.0, 512.0),
		Rect2(726.0, 0.0, 42.0, 512.0),
		Rect2(42.0, 224.0, 174.0, 82.0),
		Rect2(552.0, 224.0, 174.0, 82.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"lorian_lab", Vector2(338.0, 178.0), LORIAN_TEX, "[E] Lorian (Tanque #04)", _on_npc_interacted
	)
	_spawn_story_npc(
		"tank_terminal",
		Vector2(430.0, 178.0),
		SHRINE_TEX,
		"[E] Terminal Receptaculo",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"bastiao_quebrado",
		Vector2(624.0, 444.0),
		"[E] Voltar: Bastiao",
		Color(0.46, 0.80, 1.0, 1.0)
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 212.0), 336.0, Color(0.32, 0.90, 1.0, 1.0), 3
	)
	var pillars: Array[RuneOrderPillar] = [
		_spawn_order_pillar(Vector2(164.0, 342.0), 0, "I:ALFA", Color(0.32, 0.94, 1.0, 1.0)),
		_spawn_order_pillar(Vector2(384.0, 384.0), 1, "II:BETA", Color(0.46, 0.78, 1.0, 1.0)),
		_spawn_order_pillar(Vector2(604.0, 342.0), 2, "III:OMEGA", Color(0.84, 0.56, 1.0, 1.0)),
	]
	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_sequence("subsolo_seq", "subsolo_puzzle_done", gate, pillars)
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(296.0, 336.0), AUTO_TEX, 66, 15, 62.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)
	_spawn_archetype_enemy(
		Vector2(472.0, 336.0),
		ZEALOT_TEX,
		58,
		14,
		66.0,
		FrostWraith.Archetype.RANGED_CASTER,
		"",
		Color(0.62, 0.90, 1.0, 1.0)
	)
	_unit_zero = _spawn_archetype_enemy(
		Vector2(384.0, 246.0),
		AUTO_TEX,
		145,
		18,
		68.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"hunt_05",
		Color(0.96, 0.42, 0.72, 1.0)
	)

	_spawn_lore_tablet("codex_12", Vector2(180.0, 178.0))
	_spawn_lore_tablet("codex_13", Vector2(588.0, 178.0))

	_spawn_pickups_and_crates(
		[Vector2(142.0, 386.0), Vector2(626.0, 386.0), Vector2(246.0, 184.0)],
		[Vector2(228.0, 412.0), Vector2(540.0, 412.0)],
		[Vector2(268.0, 270.0), Vector2(500.0, 270.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 114.0), "col": Color(0.32, 0.94, 1.0, 0.44)},
		{"pos": Vector2(594.0, 108.0), "col": Color(0.96, 0.30, 0.56, 0.44)},
	])


func _on_region_ready() -> void:
	GameManager.progression.start_quest("q07")
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("subsolo_done"):
		EventBus.objective_updated.emit(
			"Segredo dos tanques revelado! Retorne ao Bastiao ou use o Portal."
		)
		EventBus.objective_target_changed.emit(Vector2(624.0, 444.0), true)
	elif not GameManager.get_flag("subsolo_puzzle_done"):
		EventBus.objective_updated.emit(
			"Ative os 3 Pilares na ordem ALFA -> BETA -> OMEGA para abrir a camara!"
		)
		EventBus.objective_target_changed.emit(Vector2(164.0, 342.0), true)
	else:
		EventBus.objective_updated.emit(
			"Derrote Unidade Zero e examine o Tanque #04 com Lorian."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 178.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 60)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id != "lorian_lab" and npc_id != "tank_terminal":
		return
	if (
		is_instance_valid(_unit_zero)
		and not _unit_zero.health_component.is_dead
		and not GameManager.get_flag("subsolo_done")
	):
		var warn: Array[Dictionary] = [
			{
				"speaker": "Lorian",
				"portrait": "lorian",
				"text": (
					"Cuidado, Kaelen! O prototipo Unidade Zero travou o "
					+ "terminal dos tanques. Precisamos neutraliza-lo primeiro!"
				),
			},
		]
		EventBus.dialogue_requested.emit(warn)
		return
	if not GameManager.get_flag("subsolo_done"):
		EventBus.dialogue_finished.connect(_complete_subsolo, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(DialogueActsEarly.act2_subsolo_lorian_reveal())


func _complete_subsolo() -> void:
	GameManager.set_flag("subsolo_done", true)
	GameManager.progression.unlock_relic("chip_tanque04", true)
	GameManager.progression.complete_quest("q07", GameManager.story_flags)
	_refresh_objective()
