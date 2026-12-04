extends Node2D

const TILESET_TEX: Texture2D = preload("res://src/assets/tilesets/geada_rubra_tileset.png")
const HALO_TEX: Texture2D = preload("res://src/assets/sprites/glow_halo.png")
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
const CRATE_SCENE: PackedScene = preload("res://src/world/destructible_crate.tscn")
const ELIXIR_SCENE: PackedScene = preload("res://src/world/healing_elixir_pickup.tscn")
const LORE_SCENE: PackedScene = preload("res://src/world/lore_tablet.tscn")
const HUD_SCENE: PackedScene = preload("res://src/ui/hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://src/ui/pause_menu.tscn")

const MAP_W: int = 44
const MAP_H: int = 30
const TILE_PX: int = 16
const ALDRIC_POS: Vector2 = Vector2(304.0, 368.0)
const WORD_WALL_POS: Vector2 = Vector2(352.0, 56.0)

var _player: Player
var _camera: PixelCamera
var _ysort: Node2D
var _halos: Array[Sprite2D] = []
var _halo_time: float = 0.0
var _boss_spawned: bool = false
var _storm_tint: CanvasModulate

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

	var vfx: VfxSpawner = VfxSpawner.new()
	vfx.name = "VfxSpawner"
	add_child(vfx)

	_storm_tint = CanvasModulate.new()
	_storm_tint.color = Color(0.95, 0.97, 1.0, 1.0)
	add_child(_storm_tint)

	_spawn_entities()
	_spawn_light_halos()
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
		EventBus.objective_target_changed.emit(ALDRIC_POS, true)
	elif GameManager.rune_word_learned:
		EventBus.objective_updated.emit("Repila Kravok-Veyr na mina ao norte!")
		EventBus.objective_target_changed.emit(WORD_WALL_POS, true)
	else:
		EventBus.objective_updated.emit("Fale com o Sabio Aldric ou explore a mina ao norte.")
		EventBus.objective_target_changed.emit(WORD_WALL_POS, true)


func _process(delta: float) -> void:
	_halo_time += delta
	for i: int in range(_halos.size()):
		var h: Sprite2D = _halos[i]
		var pulse: float = 0.88 + 0.14 * sin(_halo_time * 3.2 + float(i) * 1.1)
		h.scale = Vector2(pulse, pulse)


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

			var is_border: bool = (x == 0 or y == 0 or x == MAP_W - 1 or y == MAP_H - 1)
			if is_border:
				var w_tile: Vector2i = Vector2i(1, 1) if y <= 10 else Vector2i(0, 1)
				wall_layer.set_cell(Vector2i(x, y), 0, w_tile)

	for ry: int in range(6, 21):
		ground_layer.set_cell(Vector2i(21, ry), 0, Vector2i(6, 0))
		ground_layer.set_cell(Vector2i(22, ry), 0, Vector2i(6, 0))

	for rx: int in range(18, 26):
		for ry: int in range(4, 8):
			ground_layer.set_cell(Vector2i(rx, ry), 0, Vector2i(7, 0))

	for x: int in range(1, MAP_W - 1):
		if x < 18 or x > 25:
			wall_layer.set_cell(Vector2i(x, 11), 0, Vector2i(1, 1))
		if (x >= 10 and x <= 14) or (x >= 29 and x <= 33):
			wall_layer.set_cell(Vector2i(x, 19), 0, Vector2i(2, 1))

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
	aldric.position = ALDRIC_POS
	_ysort.add_child(aldric)

	var checkpoint: CheckpointCrystal = CHECKPOINT_SCENE.instantiate() as CheckpointCrystal
	checkpoint.position = Vector2(400.0, 368.0)
	checkpoint.save_triggered.connect(_save_current_progress)
	_ysort.add_child(checkpoint)

	var wall: WordWall = WORD_WALL_SCENE.instantiate() as WordWall
	wall.position = WORD_WALL_POS
	wall.wall_awakened.connect(_on_word_wall_awakened)
	_ysort.add_child(wall)

	var tablet: LoreTablet = LORE_SCENE.instantiate() as LoreTablet
	tablet.position = Vector2(292.0, 198.0)
	_ysort.add_child(tablet)

	var crate_spots: Array[Vector2] = [
		Vector2(296.0, 296.0),
		Vector2(408.0, 296.0),
		Vector2(280.0, 214.0),
		Vector2(424.0, 214.0),
	]
	for idx: int in range(crate_spots.size()):
		var crate: DestructibleCrate = CRATE_SCENE.instantiate() as DestructibleCrate
		crate.position = crate_spots[idx]
		crate.drop_elixir = (idx == 1 or idx == 3)
		_ysort.add_child(crate)

	var elixir_spots: Array[Vector2] = [Vector2(176.0, 108.0), Vector2(528.0, 108.0)]
	for ep: Vector2 in elixir_spots:
		var el: HealingElixirPickup = ELIXIR_SCENE.instantiate() as HealingElixirPickup
		el.position = ep
		_ysort.add_child(el)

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


func _spawn_light_halos() -> void:
	var lights: Array[Dictionary] = [
		{"pos": Vector2(19.5 * 16.0, 20.3 * 16.0), "col": Color(1.0, 0.72, 0.28, 0.42)},
		{"pos": Vector2(24.5 * 16.0, 20.3 * 16.0), "col": Color(1.0, 0.72, 0.28, 0.42)},
		{"pos": Vector2(19.5 * 16.0, 11.3 * 16.0), "col": Color(1.0, 0.72, 0.28, 0.42)},
		{"pos": Vector2(24.5 * 16.0, 11.3 * 16.0), "col": Color(1.0, 0.72, 0.28, 0.42)},
		{"pos": Vector2(400.0, 358.0), "col": Color(0.32, 0.88, 1.0, 0.40)},
		{"pos": Vector2(352.0, 44.0), "col": Color(0.45, 0.90, 1.0, 0.50)},
	]
	for item: Dictionary in lights:
		var h: Sprite2D = Sprite2D.new()
		h.texture = HALO_TEX
		h.position = item["pos"] as Vector2
		h.modulate = item["col"] as Color
		h.z_index = 6
		add_child(h)
		_halos.append(h)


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
			"text": (
				"As runas queimam no meu antebraco... meu Nucleo de Forca "
				+ "esta vibrando alem do limite!"
			),
		},
		{
			"speaker": "Kravok-Veyr",
			"portrait": "kravok",
			"text": (
				"DOVAH-KHOR! Mortal ousado... o selo glacial se partiu e a Voz "
				+ "retorna a Vaelareth!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_spawn_kravok_after_dialogue, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(intro_lines)


func _spawn_kravok_after_dialogue() -> void:
	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	if _storm_tint != null:
		var tw: Tween = create_tween()
		tw.tween_property(_storm_tint, "color", Color(0.76, 0.84, 0.98, 1.0), 0.9)
	var boss: KravokVeyr = KRAVOK_SCENE.instantiate() as KravokVeyr
	boss.position = Vector2(352.0, 96.0)
	_ysort.add_child(boss)


func _on_boss_defeated(_boss_name: String) -> void:
	EventBus.music_requested.emit(BGM_EXPLORE, 1.0)
	if _storm_tint != null:
		var tw: Tween = create_tween()
		tw.tween_property(_storm_tint, "color", Color(0.95, 0.97, 1.0, 1.0), 1.2)
	EventBus.objective_updated.emit(
		"Kravok-Veyr repelido! Retorne ao Sabio Aldric na vila ao sul."
	)
	EventBus.objective_target_changed.emit(ALDRIC_POS, true)
