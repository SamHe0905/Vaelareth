extends Node2D

const TILESET_TEX: Texture2D = preload("res://src/assets/tilesets/geada_rubra_tileset.png")
const BGM_EXPLORE: AudioStream = preload("res://src/assets/music/bgm_geada_rubra.ogg")
const BGM_BOSS: AudioStream = preload("res://src/assets/music/bgm_dragon_battle.ogg")
const AMB_BLIZZARD: AudioStream = preload("res://src/assets/music/amb_blizzard.ogg")
const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const WRAITH_SCENE: PackedScene = preload(
	"res://src/entities/enemies/frost_wraith/frost_wraith.tscn"
)
const KRAVOK_SCENE: PackedScene = preload("res://src/entities/enemies/kravok_veyr/kravok_veyr.tscn")
const ALDRIC_SCENE: PackedScene = preload("res://src/entities/npcs/aldric/aldric_npc.tscn")
const CHECKPOINT_SCENE: PackedScene = preload("res://src/world/checkpoint_crystal.tscn")
const WORD_WALL_SCENE: PackedScene = preload("res://src/world/word_wall.tscn")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const HUD_SCENE: PackedScene = preload("res://src/ui/hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://src/ui/pause_menu.tscn")

const MAP_W: int = 44
const MAP_H: int = 30
const TILE_PX: int = 16

var _player: Player
var _camera: PixelCamera
var _ysort: Node2D
var _boss_spawned: bool = false

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var wall_layer: TileMapLayer = $WallLayer
@onready var decor_layer: TileMapLayer = $DecorLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var ts: TileSet = _build_tileset()
	ground_layer.tile_set = ts
	wall_layer.tile_set = ts
	decor_layer.tile_set = ts
	_populate_map()

	_ysort = Node2D.new()
	_ysort.name = "YSortRoot"
	_ysort.y_sort_enabled = true
	add_child(_ysort)

	_spawn_entities()
	_spawn_snow_particles()

	var hud: CanvasLayer = HUD_SCENE.instantiate() as CanvasLayer
	add_child(hud)

	var pause_menu: CanvasLayer = PAUSE_SCENE.instantiate() as CanvasLayer
	add_child(pause_menu)
	if pause_menu.has_signal(&"manual_save_requested"):
		pause_menu.connect(&"manual_save_requested", _save_current_progress)

	_apply_pending_save()
	EventBus.score_changed.emit(GameManager.score)
	EventBus.music_requested.emit(BGM_EXPLORE, 0.8)
	EventBus.ambience_requested.emit(AMB_BLIZZARD, 1.0)
	EventBus.boss_defeated.connect(_on_boss_defeated)

	if GameManager.dragon_repelled:
		EventBus.objective_updated.emit("Ato I concluido! Fale com o Sabio Aldric.")
	elif GameManager.rune_word_learned:
		EventBus.objective_updated.emit("Repila Kravok-Veyr na mina ao norte!")
	else:
		EventBus.objective_updated.emit("Fale com o Sabio Aldric ou explore a mina ao norte.")


func _build_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE_PX, TILE_PX)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = TILESET_TEX
	source.margins = Vector2i(1, 1)
	source.separation = Vector2i(2, 2)
	source.texture_region_size = Vector2i(TILE_PX, TILE_PX)

	ts.add_source(source, 0)

	var full_box: PackedVector2Array = PackedVector2Array([
		Vector2(-8.0, -8.0),
		Vector2(8.0, -8.0),
		Vector2(8.0, 8.0),
		Vector2(-8.0, 8.0),
	])

	for y: int in range(3):
		for x: int in range(8):
			var coords: Vector2i = Vector2i(x, y)
			source.create_tile(coords)
			if y == 1:
				var td: TileData = source.get_tile_data(coords, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)

	return ts


func _populate_map() -> void:
	for y: int in range(MAP_H):
		for x: int in range(MAP_W):
			var g_tile: Vector2i = Vector2i(0, 0) if (x + y) % 3 != 0 else Vector2i(1, 0)
			if y <= 10:
				g_tile = Vector2i(4, 0)
			elif y >= 20 and x >= 15 and x <= 28:
				g_tile = Vector2i(3, 0)
			elif (x <= 11 or x >= 32) and y >= 13 and y <= 23:
				g_tile = Vector2i(2, 0)
			ground_layer.set_cell(Vector2i(x, y), 0, g_tile)

			# Perimeter cliffs & mine walls
			var is_border: bool = (x == 0 or y == 0 or x == MAP_W - 1 or y == MAP_H - 1)
			if is_border:
				var w_tile: Vector2i = Vector2i(1, 1) if y <= 10 else Vector2i(0, 1)
				wall_layer.set_cell(Vector2i(x, y), 0, w_tile)

	# Mine rails leading north into the excavated sanctuary
	for ry: int in range(6, 21):
		ground_layer.set_cell(Vector2i(21, ry), 0, Vector2i(6, 0))
		ground_layer.set_cell(Vector2i(22, ry), 0, Vector2i(6, 0))

	# Runic sanctuary floor in front of the Word Wall
	for rx: int in range(18, 26):
		for ry: int in range(4, 8):
			ground_layer.set_cell(Vector2i(rx, ry), 0, Vector2i(7, 0))

	# Wall dividers shaping the colony, frozen pass & mine arena
	for x: int in range(1, MAP_W - 1):
		if x < 18 or x > 25:
			wall_layer.set_cell(Vector2i(x, 11), 0, Vector2i(1, 1))
		if (x >= 10 and x <= 14) or (x >= 29 and x <= 33):
			wall_layer.set_cell(Vector2i(x, 19), 0, Vector2i(2, 1))

	# Solid pillars, crates, boulders & crystals
	var pillars: Array[Vector2i] = [
		Vector2i(16, 4), Vector2i(27, 4), Vector2i(16, 8), Vector2i(27, 8),
	]
	for p: Vector2i in pillars:
		wall_layer.set_cell(p, 0, Vector2i(4, 1))

	var crystals: Array[Vector2i] = [
		Vector2i(8, 14), Vector2i(35, 14), Vector2i(9, 25), Vector2i(34, 24),
		Vector2i(12, 6), Vector2i(31, 6),
	]
	for c: Vector2i in crystals:
		wall_layer.set_cell(c, 0, Vector2i(6, 1))

	var crates: Array[Vector2i] = [
		Vector2i(18, 18), Vector2i(19, 18), Vector2i(25, 18), Vector2i(17, 13), Vector2i(26, 13),
	]
	for cr: Vector2i in crates:
		wall_layer.set_cell(cr, 0, Vector2i(5, 1))

	# Decorative pines, banners, lanterns & ground runes
	var pines: Array[Vector2i] = [
		Vector2i(4, 22), Vector2i(6, 25), Vector2i(37, 22), Vector2i(39, 25),
		Vector2i(5, 15), Vector2i(38, 15),
	]
	for pt: Vector2i in pines:
		decor_layer.set_cell(pt + Vector2i(0, -1), 0, Vector2i(0, 2))
		decor_layer.set_cell(pt, 0, Vector2i(1, 2))

	var lanterns: Array[Vector2i] = [
		Vector2i(19, 20), Vector2i(24, 20), Vector2i(19, 11), Vector2i(24, 11),
	]
	for lt: Vector2i in lanterns:
		decor_layer.set_cell(lt, 0, Vector2i(2, 2))

	for bx: int in [15, 28]:
		decor_layer.set_cell(Vector2i(bx, 20), 0, Vector2i(3, 2))

	for rx: int in [19, 24]:
		decor_layer.set_cell(Vector2i(rx, 5), 0, Vector2i(4, 2))


func _spawn_entities() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.add_to_group(&"player")
	_player.position = Vector2(352.0, 392.0)
	_ysort.add_child(_player)

	_camera = PixelCamera.new()
	_camera.name = "PixelCamera"
	add_child(_camera)
	_camera.set_world_bounds(MAP_W * TILE_PX, MAP_H * TILE_PX)
	_camera.set_target(_player)
	_camera.make_current()

	var aldric: AldricNpc = ALDRIC_SCENE.instantiate() as AldricNpc
	aldric.position = Vector2(304.0, 368.0)
	_ysort.add_child(aldric)

	var checkpoint: CheckpointCrystal = CHECKPOINT_SCENE.instantiate() as CheckpointCrystal
	checkpoint.position = Vector2(400.0, 368.0)
	checkpoint.save_triggered.connect(_save_current_progress)
	_ysort.add_child(checkpoint)

	var wall: WordWall = WORD_WALL_SCENE.instantiate() as WordWall
	wall.position = Vector2(352.0, 56.0)
	wall.wall_awakened.connect(_on_word_wall_awakened)
	_ysort.add_child(wall)

	var wraith_spots: Array[Vector2] = [
		Vector2(240.0, 250.0),
		Vector2(464.0, 250.0),
		Vector2(290.0, 148.0),
		Vector2(414.0, 148.0),
	]
	for pos: Vector2 in wraith_spots:
		var w: FrostWraith = WRAITH_SCENE.instantiate() as FrostWraith
		w.position = pos
		_ysort.add_child(w)

	var shard_spots: Array[Vector2] = [
		Vector2(210.0, 356.0),
		Vector2(492.0, 356.0),
		Vector2(352.0, 232.0),
		Vector2(236.0, 96.0),
		Vector2(468.0, 96.0),
	]
	for sp: Vector2 in shard_spots:
		var sh: CoreShardPickup = SHARD_SCENE.instantiate() as CoreShardPickup
		sh.position = sp
		_ysort.add_child(sh)


func _spawn_snow_particles() -> void:
	var snow: CPUParticles2D = CPUParticles2D.new()
	snow.name = "BlizzardParticles"
	snow.position = Vector2(float(MAP_W * TILE_PX) * 0.5, 0.0)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(float(MAP_W * TILE_PX) * 0.55, 20.0)
	snow.direction = Vector2(-0.35, 1.0)
	snow.spread = 14.0
	snow.gravity = Vector2.ZERO
	snow.initial_velocity_min = 24.0
	snow.initial_velocity_max = 42.0
	snow.amount = 64
	snow.lifetime = 12.0
	snow.preprocess = 6.0
	snow.scale_amount_min = 1.0
	snow.scale_amount_max = 2.0
	snow.color = Color(0.88, 0.95, 1.0, 0.55)
	snow.z_index = 15
	add_child(snow)


func _apply_pending_save() -> void:
	if GameManager.pending_save_data.is_empty():
		return
	var data: Dictionary = GameManager.pending_save_data
	if data.has("pos_x") and data.has("pos_y"):
		_player.position = Vector2(float(data.get("pos_x", 352.0)), float(data.get("pos_y", 392.0)))
		_camera.set_target(_player)
	if data.has("player_hp"):
		_player.health_component.set_current_hp(int(data.get("player_hp", 100)))
	GameManager.pending_save_data = {}


func _save_current_progress() -> void:
	if _player == null:
		return
	var payload: Dictionary = {
		"style_id": GameManager.selected_style_id,
		"player_hp": _player.health_component.current_hp,
		"score": GameManager.score,
		"pos_x": _player.position.x,
		"pos_y": _player.position.y,
		"rune_word_learned": GameManager.rune_word_learned,
		"dragon_repelled": GameManager.dragon_repelled,
	}
	var ok: bool = SaveManager.save_slot(0, payload)
	if ok:
		EventBus.save_notification_requested.emit(
			"Progresso salvo atomicamente (Slot 0) e HP restaurado!"
		)


func _on_word_wall_awakened() -> void:
	if _boss_spawned or GameManager.dragon_repelled:
		return
	_boss_spawned = true
	EventBus.objective_updated.emit(
		"Kravok-Veyr despertou! Ative [L/Q] 3o Despertar e repila o dragao!"
	)
	var intro_lines: Array[Dictionary] = [
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": "As runas queimam no meu antebraco... meu Nucleo de Forca esta vibrando alem do limite!",
		},
		{
			"speaker": "Kravok-Veyr",
			"portrait": "kravok",
			"text": "DOVAH-KHOR! Mortal ousado... o selo glacial se partiu e a Voz retorna a Vaelareth!",
		},
	]
	EventBus.dialogue_finished.connect(_spawn_kravok_after_dialogue, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(intro_lines)


func _spawn_kravok_after_dialogue() -> void:
	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	var boss: KravokVeyr = KRAVOK_SCENE.instantiate() as KravokVeyr
	boss.position = Vector2(352.0, 96.0)
	_ysort.add_child(boss)


func _on_boss_defeated(_boss_name: String) -> void:
	EventBus.music_requested.emit(BGM_EXPLORE, 1.0)
	EventBus.objective_updated.emit(
		"Kravok-Veyr repelido! Retorne ao Sabio Aldric na vila ao sul."
	)
