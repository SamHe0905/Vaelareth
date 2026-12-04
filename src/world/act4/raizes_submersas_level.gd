extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/raizes_submersas_map.png")
const BGM_RAIZES: AudioStream = preload("res://src/assets/music/bgm_canion.ogg")
const CALDRIS_TEX: Texture2D = preload("res://src/assets/sprites/caldris_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SPORE_TEX: Texture2D = preload("res://src/assets/sprites/spore_wraith_sprite.png")
const WARDEN_TEX: Texture2D = preload("res://src/assets/sprites/ash_warden_sprite.png")

var _hydra_elite: FrostWraith = null
var _puzzle: PuzzleController = null


func _get_region_id() -> String:
	return "raizes_submersas"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_RAIZES


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(304.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(464.0, 434.0)


func _get_ambient_tint() -> Color:
	return Color(0.90, 1.0, 0.96, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 56.0, 512.0),
		Rect2(712.0, 0.0, 56.0, 512.0),
		Rect2(56.0, 200.0, 224.0, 28.0),
		Rect2(488.0, 200.0, 224.0, 28.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"caldris_roots",
		Vector2(316.0, 182.0),
		CALDRIS_TEX,
		"[E] Sir Caldris",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"sap_reactor",
		Vector2(384.0, 146.0),
		SHRINE_TEX,
		"[E] Coletar Seiva Pura",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"canion_nevoas",
		Vector2(624.0, 442.0),
		"[E] Voltar: Canion",
		Color(0.28, 0.96, 0.82, 1.0)
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 214.0), 212.0, Color(0.26, 0.98, 0.82, 1.0), 2
	)
	var plates: Array[FloorPressurePlate] = [
		_spawn_pressure_plate(Vector2(216.0, 272.0), 0),
		_spawn_pressure_plate(Vector2(552.0, 272.0), 1),
	]
	var blocks: Array[PushRuneBlock] = [
		_spawn_push_block(Vector2(168.0, 316.0)),
		_spawn_push_block(Vector2(600.0, 316.0)),
	]
	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_pressure_plates("raizes_blocks", "raizes_puzzle_done", gate, plates, blocks)
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(262.0, 326.0), SPORE_TEX, 82, 17, 64.0, FrostWraith.Archetype.RANGED_CASTER
	)
	_spawn_archetype_enemy(
		Vector2(506.0, 326.0), WARDEN_TEX, 92, 18, 60.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)
	_hydra_elite = _spawn_archetype_enemy(
		Vector2(384.0, 272.0),
		SPORE_TEX,
		195,
		20,
		72.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"hunt_08",
		Color(0.32, 1.0, 0.86, 1.0)
	)

	_spawn_lore_tablet("codex_20", Vector2(560.0, 198.0))

	_spawn_pickups_and_crates(
		[Vector2(174.0, 354.0), Vector2(594.0, 354.0), Vector2(226.0, 182.0)],
		[Vector2(236.0, 412.0), Vector2(532.0, 412.0)],
		[Vector2(264.0, 232.0), Vector2(504.0, 232.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 168.0), "col": Color(0.28, 1.0, 0.84, 0.50)},
		{"pos": Vector2(316.0, 176.0), "col": Color(0.46, 0.90, 1.0, 0.36)},
	])


func _on_region_ready() -> void:
	GameManager.progression.start_quest("q12")
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("raizes_done"):
		EventBus.objective_updated.emit(
			"Sir Caldris estabilizado! Retorne ao Canion ou use o Portal."
		)
		EventBus.objective_target_changed.emit(Vector2(624.0, 442.0), true)
	elif not GameManager.get_flag("raizes_puzzle_done"):
		EventBus.objective_updated.emit(
			"Empurre os 2 Blocos Runicos nas placas de pressao para liberar o Reator!"
		)
		EventBus.objective_target_changed.emit(Vector2(216.0, 272.0), true)
	else:
		EventBus.objective_updated.emit(
			"Abata a Hidra das Brumas e colete a Seiva Pura para Sir Caldris."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 146.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 75)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "caldris_roots":
		EventBus.dialogue_requested.emit(
			DialogueActsLate.act4_raizes_caldris_cure(GameManager.get_flag("raizes_done"))
		)
	elif npc_id == "sap_reactor":
		if (
			is_instance_valid(_hydra_elite)
			and not _hydra_elite.health_component.is_dead
			and not GameManager.get_flag("raizes_done")
		):
			var warn: Array[Dictionary] = [
				{
					"speaker": "Reator Vivo das Raizes",
					"portrait": "caldris",
					"text": "Derrote a Hidra das Brumas Abissais antes de extrair a seiva pura!",
				},
			]
			EventBus.dialogue_requested.emit(warn)
			return
		if not GameManager.get_flag("raizes_done"):
			GameManager.set_flag("raizes_done", true)
			GameManager.progression.unlock_relic("seiva_ancestral", true)
			GameManager.progression.complete_quest("q12", GameManager.story_flags)
			GameManager.progression.add_affinity("caldris", 25)
			EventBus.dialogue_requested.emit(DialogueActsLate.act4_raizes_caldris_cure(true))
			_refresh_objective()
