extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/cidadela_eclipse_map.png")
const BGM_CITADEL: AudioStream = preload("res://src/assets/music/bgm_limiar.ogg")
const CALDRIS_TEX: Texture2D = preload("res://src/assets/sprites/caldris_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const ZEALOT_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_zealot_sprite.png")
const WARDEN_TEX: Texture2D = preload("res://src/assets/sprites/ash_warden_sprite.png")

var _herald_elite: FrostWraith = null
var _puzzle: PuzzleController = null


func _get_region_id() -> String:
	return "cidadela_eclipse"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_CITADEL


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 452.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(296.0, 438.0)


func _get_warp_pos() -> Vector2:
	return Vector2(472.0, 438.0)


func _get_forge_pos() -> Vector2:
	return Vector2(182.0, 438.0)


func _get_ambient_tint() -> Color:
	return Color(0.98, 0.88, 0.96, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 52.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 58.0, 512.0),
		Rect2(710.0, 0.0, 58.0, 512.0),
		Rect2(58.0, 162.0, 236.0, 28.0),
		Rect2(474.0, 162.0, 236.0, 28.0),
	]


func _spawn_region_content() -> void:
	_spawn_story_npc(
		"eclipse_defector",
		Vector2(216.0, 372.0),
		CALDRIS_TEX,
		"[E] Acolito Desertor",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"crowns_altar",
		Vector2(384.0, 118.0),
		SHRINE_TEX,
		"[E] Altar Sete Coroas",
		_on_npc_interacted
	)
	_spawn_zone_doorway(
		"limiar_cinzas",
		Vector2(618.0, 442.0),
		"[E] Voltar: Limiar",
		Color(0.96, 0.28, 0.56, 1.0)
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 176.0), 186.0, Color(0.98, 0.26, 0.54, 1.0), 4
	)
	var relays: Array[TimedRelayCrystal] = [
		_spawn_timed_relay(Vector2(184.0, 326.0), 0, 11.0, Color(1.0, 0.34, 0.62, 1.0)),
		_spawn_timed_relay(Vector2(184.0, 224.0), 1, 11.0, Color(1.0, 0.34, 0.62, 1.0)),
		_spawn_timed_relay(Vector2(584.0, 224.0), 2, 11.0, Color(1.0, 0.34, 0.62, 1.0)),
		_spawn_timed_relay(Vector2(584.0, 326.0), 3, 11.0, Color(1.0, 0.34, 0.62, 1.0)),
	]
	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_timed_relays("cidadela_relays", "cidadela_puzzle_done", gate, relays)
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(262.0, 296.0), ZEALOT_TEX, 96, 19, 72.0, FrostWraith.Archetype.BLINK_ASSASSIN
	)
	_spawn_archetype_enemy(
		Vector2(506.0, 296.0), WARDEN_TEX, 110, 20, 64.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)
	_spawn_archetype_enemy(
		Vector2(384.0, 326.0), ZEALOT_TEX, 92, 18, 68.0, FrostWraith.Archetype.RANGED_CASTER
	)
	_herald_elite = _spawn_archetype_enemy(
		Vector2(384.0, 208.0),
		WARDEN_TEX,
		235,
		22,
		76.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"hunt_09",
		Color(1.0, 0.30, 0.56, 1.0)
	)

	_spawn_lore_tablet("codex_23", Vector2(564.0, 372.0))

	_spawn_pickups_and_crates(
		[Vector2(142.0, 260.0), Vector2(626.0, 260.0), Vector2(242.0, 146.0)],
		[Vector2(256.0, 412.0), Vector2(512.0, 412.0)],
		[Vector2(246.0, 232.0), Vector2(522.0, 232.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 118.0), "col": Color(0.98, 0.28, 0.52, 0.48)},
		{"pos": Vector2(182.0, 424.0), "col": Color(1.0, 0.78, 0.34, 0.36)},
	])


func _on_region_ready() -> void:
	GameManager.progression.start_quest("q14")
	GameManager.progression.start_quest("q18")
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("cidadela_done"):
		EventBus.objective_updated.emit(
			"Sete Coroas quebradas! Siga a Fenda do Vestigio pelo Portal Warp!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	elif not GameManager.get_flag("cidadela_puzzle_done"):
		EventBus.objective_updated.emit(
			"Carregue os 4 Cristais Reles antes do tempo acabar para abrir o Altar!"
		)
		EventBus.objective_target_changed.emit(Vector2(184.0, 326.0), true)
	else:
		EventBus.objective_updated.emit(
			"Abata o Arauto das Sete Coroas e ative o Altar ao norte!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 118.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 90)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "eclipse_defector":
		var was_done: bool = GameManager.get_flag("q14_done")
		EventBus.dialogue_requested.emit(DialogueActsLate.act5_eclipse_defector(was_done))
		if not was_done:
			GameManager.progression.complete_quest("q14", GameManager.story_flags)
	elif npc_id == "crowns_altar":
		if (
			is_instance_valid(_herald_elite)
			and not _herald_elite.health_component.is_dead
			and not GameManager.get_flag("cidadela_done")
		):
			var warn: Array[Dictionary] = [
				{
					"speaker": "Altar das Sete Coroas",
					"portrait": "vaelor",
					"text": "O Arauto das Sete Coroas protege este selo. Derrote-o primeiro!",
				},
			]
			EventBus.dialogue_requested.emit(warn)
			return
		if not GameManager.get_flag("cidadela_done"):
			GameManager.set_flag("cidadela_done", true)
			GameManager.progression.unlock_relic("coroa_eclipse", false)
			GameManager.unlock_region("fenda_vestigio")
			GameManager.progression.complete_quest("q18", GameManager.story_flags)
			GameManager.progression.skill_points += 2
			EventBus.banner_requested.emit(
				"PROVA DAS SETE COROAS VENCIDA!",
				"+2 SP Bonus! Marcha aberta para a Fenda do Vestigio!",
				3.8
			)
			_refresh_objective()
