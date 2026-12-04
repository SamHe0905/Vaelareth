extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/cripta_glacial_map.png")
const BGM_CRIPTA: AudioStream = preload("res://src/assets/music/bgm_geada_rubra.ogg")
const AMB_WIND: AudioStream = preload("res://src/assets/music/amb_blizzard.ogg")
const WRAITH_TEX: Texture2D = preload("res://src/assets/sprites/frost_wraith_sprite.png")
const SHRINE_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const SFX_REWARD: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

var _puzzle: PuzzleController
var _elite: FrostWraith = null


func _get_region_id() -> String:
	return "cripta_glacial"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_CRIPTA


func _get_ambience_stream() -> AudioStream:
	return AMB_WIND


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(334.0, 426.0)


func _get_warp_pos() -> Vector2:
	return Vector2(434.0, 426.0)


func _get_ambient_tint() -> Color:
	return Color(0.90, 0.96, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 62.0, 512.0),
		Rect2(706.0, 0.0, 62.0, 512.0),
		Rect2(62.0, 160.0, 260.0, 26.0),
		Rect2(446.0, 160.0, 260.0, 26.0),
	]


func _spawn_region_content() -> void:
	_spawn_zone_doorway(
		"geada_rubra",
		Vector2(384.0, 474.0),
		"[E] Voltar a Geada Rubra",
		Color(0.50, 0.92, 1.0, 1.0)
	)
	_spawn_story_npc(
		"cripta_hint",
		Vector2(332.0, 368.0),
		SHRINE_TEX,
		"[E] Lapide da Cripta",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"cripta_reliquary",
		Vector2(384.0, 102.0),
		SHRINE_TEX,
		"[E] Reliquario Glacial",
		_on_npc_interacted
	)

	var gate: RuneBarrierGate = _spawn_barrier_gate(
		Vector2(384.0, 174.0), 124.0, Color(0.36, 0.92, 1.0, 1.0), 2
	)
	var pl1: FloorPressurePlate = _spawn_pressure_plate(Vector2(226.0, 232.0), 0)
	var pl2: FloorPressurePlate = _spawn_pressure_plate(Vector2(542.0, 232.0), 1)
	var b1: PushRuneBlock = _spawn_push_block(Vector2(226.0, 316.0))
	var b2: PushRuneBlock = _spawn_push_block(Vector2(542.0, 316.0))

	_puzzle = PuzzleController.new()
	add_child(_puzzle)
	_puzzle.setup_pressure_plates(
		"cripta_plates", "puzzle_cripta_solved", gate, [pl1, pl2], [b1, b2]
	)
	_puzzle.puzzle_solved.connect(_on_puzzle_solved)

	_spawn_archetype_enemy(
		Vector2(316.0, 336.0), WRAITH_TEX, 54, 13, 62.0, FrostWraith.Archetype.RANGED_CASTER
	)
	_spawn_archetype_enemy(
		Vector2(452.0, 336.0), WRAITH_TEX, 62, 14, 58.0, FrostWraith.Archetype.HEAVY_SLAMMER
	)
	_elite = _spawn_archetype_enemy(
		Vector2(384.0, 128.0),
		WRAITH_TEX,
		118,
		16,
		66.0,
		FrostWraith.Archetype.ELITE_CAPTAIN,
		"",
		Color(0.55, 0.96, 1.0, 1.0)
	)

	_spawn_pickups_and_crates(
		[Vector2(142.0, 368.0), Vector2(626.0, 368.0), Vector2(284.0, 110.0)],
		[Vector2(174.0, 276.0), Vector2(594.0, 276.0)],
		[Vector2(484.0, 110.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 100.0), "col": Color(0.42, 0.94, 1.0, 0.45)},
		{"pos": Vector2(226.0, 232.0), "col": Color(0.32, 0.94, 0.80, 0.28)},
		{"pos": Vector2(542.0, 232.0), "col": Color(0.32, 0.94, 0.80, 0.28)},
	])


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if GameManager.get_flag("cripta_glacial_done"):
		EventBus.objective_updated.emit(
			"Cripta Glacial concluida! Retorne a Geada Rubra pelo arco sul."
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 474.0), true)
	elif GameManager.get_flag("puzzle_cripta_solved"):
		EventBus.objective_updated.emit(
			"Derrote a Sentinela Ancestral e abra o Reliquario Glacial ao norte!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 102.0), true)
	else:
		EventBus.objective_updated.emit(
			"Enigma: empurre [E / J] os 2 monolitos sobre as placas runicas!"
		)
		EventBus.objective_target_changed.emit(Vector2(226.0, 316.0), true)


func _on_puzzle_solved(_pid: String) -> void:
	EventBus.score_changed.emit(GameManager.score + 60)
	_refresh_objective()


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "cripta_hint":
		var hint: Array[Dictionary] = [
			{
				"speaker": "Lapide dos Mineradores",
				"portrait": "caldris",
				"text": (
					"Os dois monolitos de Nucleo deslizam ao receber um golpe [J] ou "
					+ "empurrao [E]. Encaixe ambos nas placas brilhantes para abrir o "
					+ "Reliquario do Primeiro Selo."
				),
			},
		]
		EventBus.dialogue_requested.emit(hint)
	elif npc_id == "cripta_reliquary":
		if (
			is_instance_valid(_elite)
			and not _elite.health_component.is_dead
			and not GameManager.get_flag("cripta_glacial_done")
		):
			var warn: Array[Dictionary] = [
				{
					"speaker": "Reliquario Glacial",
					"portrait": "kaelen",
					"text": "A Sentinela de Gelo Ancestral ainda guarda o reliquario!",
				},
			]
			EventBus.dialogue_requested.emit(warn)
			return
		if not GameManager.get_flag("cripta_glacial_done"):
			GameManager.set_flag("cripta_glacial_done", true)
			GameManager.score += 180
			EventBus.score_changed.emit(GameManager.score)
			GameManager.progression.skill_points += 1
			GameManager.progression.add_xp(140)
			GameManager.progression.unlock_relic("selo_glacial", false)
			EventBus.sfx_requested.emit(SFX_REWARD, 0.0)
			EventBus.banner_requested.emit(
				"RELIQUARIO GLACIAL ABERTO!",
				"+180 Core, +1 SP e +140 XP! Segredo do Primeiro Selo revelado.",
				3.8
			)
			var lore: Array[Dictionary] = [
				{
					"speaker": "Kaelen",
					"portrait": "kaelen",
					"text": (
						"Um fragmento de nucleo perfeitamente intacto... e uma nota "
						+ "selada de Theron: 'O gelo de Geada Rubra foi criado para "
						+ "adormecer o eco do Chifre Quebrado.'"
					),
				},
			]
			EventBus.dialogue_requested.emit(lore)
			_refresh_objective()
		else:
			var done_msg: Array[Dictionary] = [
				{
					"speaker": "Reliquario Glacial",
					"portrait": "kaelen",
					"text": "O reliquario ja foi saqueado. Use o arco sul para voltar.",
				},
			]
			EventBus.dialogue_requested.emit(done_msg)
