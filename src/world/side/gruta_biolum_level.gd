extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/gruta_biolum_map.png")
const BGM_GRUTA: AudioStream = preload("res://src/assets/music/bgm_selva.ogg")
const SPORE_TEX: Texture2D = preload("res://src/assets/sprites/spore_wraith_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SFX_REWARD: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

var _puzzle: PuzzleController
var _elite: FrostWraith = null


func _get_region_id() -> String:
	return "gruta_biolum"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_GRUTA


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(342.0, 376.0)


func _get_warp_pos() -> Vector2:
	return Vector2(426.0, 376.0)


func _get_ambient_tint() -> Color:
	return Color(0.88, 1.0, 0.96, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 52.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 56.0, 512.0),
		Rect2(712.0, 0.0, 56.0, 512.0),
		Rect2(56.0, 156.0, 264.0, 24.0),
		Rect2(448.0, 156.0, 264.0, 24.0),
	]


func _spawn_region_content() -> void:
	_spawn_zone_doorway(
		"selva_lamento",
		Vector2(384.0, 474.0),
		"[E] Voltar a Selva",
		Color(0.32, 0.96, 0.72, 1.0)
	)
	_spawn_story_npc(
		"gruta_shrine",
		Vector2(384.0, 98.0),
		SHRINE_TEX,
		"[E] Altar Bioluminescente",
		_on_npc_interacted
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 168.0), 128.0, Color(0.28, 0.98, 0.80, 1.0), 3
	)
	var r0: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(174.0, 294.0), 0, 8.5, Color(0.28, 0.98, 0.84, 1.0)
	)
	var r1: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(384.0, 232.0), 1, 8.5, Color(0.28, 0.98, 0.84, 1.0)
	)
	var r2: TimedRelayCrystal = _spawn_timed_relay(
		Vector2(594.0, 294.0), 2, 8.5, Color(0.28, 0.98, 0.84, 1.0)
	)

	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_timed_relays("gruta_relays", "puzzle_gruta_solved", gate, [r0, r1, r2])
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(266.0, 326.0), SPORE_TEX, 68, 15, 66.0, FrostWraith.Archetype.RANGED_CASTER
	)
	_spawn_archetype_enemy(
		Vector2(502.0, 326.0), SPORE_TEX, 72, 15, 64.0, FrostWraith.Archetype.BLINK_ASSASSIN
	)
	_elite = _spawn_archetype_enemy(
		Vector2(384.0, 124.0),
		SPORE_TEX,
		156,
		18,
		70.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"",
		Color(0.36, 1.0, 0.84, 1.0)
	)

	_spawn_pickups_and_crates(
		[Vector2(142.0, 326.0), Vector2(626.0, 326.0), Vector2(286.0, 108.0)],
		[Vector2(250.0, 290.0), Vector2(518.0, 290.0)],
		[Vector2(482.0, 108.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 96.0), "col": Color(0.30, 1.0, 0.84, 0.46)},
		{"pos": Vector2(174.0, 286.0), "col": Color(0.28, 0.96, 0.88, 0.32)},
		{"pos": Vector2(594.0, 286.0), "col": Color(0.28, 0.96, 0.88, 0.32)},
	])


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("gruta_biolum_done"):
		EventBus.objective_updated.emit(
			"Gruta concluida! Retorne a Selva do Lamento pelo arco sul."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 474.0), true)
	elif GameManager.get_flag("puzzle_gruta_solved"):
		EventBus.objective_updated.emit(
			"Abata a Ancia dos Esporos e reclame o Altar Bioluminescente!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 98.0), true)
	else:
		EventBus.objective_updated.emit(
			"Enigma de Dash [K]: carregue os 3 Cristais Reles antes do tempo acabar!"
		)
		EventBus.objective_target_changed.emit(Vector2(174.0, 294.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 85)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id != "gruta_shrine":
		return
	if (
		is_instance_valid(_elite)
		and not _elite.health_component.is_dead
		and not GameManager.get_flag("gruta_biolum_done")
	):
		var warn: Array[Dictionary] = [
			{
				"speaker": "Altar Bioluminescente",
				"portrait": "kaelen",
				"text": "Derrote a Ancia dos Esporos para purificar o altar!",
			},
		]
		EventBus.dialogue_requested.emit(warn)
		return
	if not GameManager.get_flag("gruta_biolum_done"):
		GameManager.set_flag("gruta_biolum_done", true)
		GameManager.score += 240
		EventBus.score_changed.emit(GameManager.score)
		GameManager.progression.skill_points += 1
		GameManager.progression.add_xp(200)
		GameManager.progression.unlock_relic("esporo_luminoso", false)
		EventBus.sfx_requested.emit(SFX_REWARD, 0.0)
		EventBus.banner_requested.emit(
			"ALTAR BIOLUMINESCENTE PURIFICADO!",
			"+240 Core, +1 SP e +200 XP! Flora draconica catalogada.",
			3.8
		)
		_refresh_objective()
	else:
		var done_msg: Array[Dictionary] = [
			{
				"speaker": "Altar Bioluminescente",
				"portrait": "kaelen",
				"text": "A energia da gruta ja esta em harmonia.",
			},
		]
		EventBus.dialogue_requested.emit(done_msg)
