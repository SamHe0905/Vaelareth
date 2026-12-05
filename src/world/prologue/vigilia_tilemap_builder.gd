class_name VigiliaTilemapBuilder
extends RefCounted

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/vigilia_norte_map.png")
const TILESET_TEX: Texture2D = preload("res://src/assets/sprites/north_tileset_16.png")
const TILE_PX: int = 16
const MAP_COLS: int = 72
const MAP_ROWS: int = 48

const T_SNOW: Vector2i = Vector2i(0, 0)
const W_SOLID: Vector2i = Vector2i(1, 1)
const W_FENCE: Vector2i = Vector2i(15, 1)
const D_MARKER: Vector2i = Vector2i(0, 2)


static func build_into(level: Node2D) -> void:
	var bg: Sprite2D = Sprite2D.new()
	bg.name = "PaintedMap"
	bg.texture = MAP_TEX
	bg.centered = false
	bg.z_index = -5
	level.add_child(bg)

	var ts: TileSet = _create_tileset()

	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.z_index = -6
	ground.modulate = Color(1.0, 1.0, 1.0, 0.0)
	level.add_child(ground)

	var walls: TileMapLayer = TileMapLayer.new()
	walls.name = "WallsLayer"
	walls.tile_set = ts
	walls.z_index = -4
	walls.collision_enabled = true
	walls.modulate = Color(1.0, 1.0, 1.0, 0.0)
	level.add_child(walls)

	var decor: TileMapLayer = TileMapLayer.new()
	decor.name = "DecorLayer"
	decor.tile_set = ts
	decor.z_index = -3
	decor.collision_enabled = false
	decor.modulate = Color(1.0, 1.0, 1.0, 0.0)
	level.add_child(decor)

	_paint_collision_layout(ground, walls, decor)


static func _create_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE_PX, TILE_PX)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src: TileSetAtlasSource = TileSetAtlasSource.new()
	src.texture = TILESET_TEX
	src.texture_region_size = Vector2i(TILE_PX, TILE_PX)
	ts.add_source(src, 0)

	var full_poly: PackedVector2Array = PackedVector2Array([
		Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)
	])
	var half_bot_poly: PackedVector2Array = PackedVector2Array([
		Vector2(-8.0, -2.0), Vector2(8.0, -2.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)
	])

	for row: int in range(3):
		for col: int in range(16):
			var coords: Vector2i = Vector2i(col, row)
			src.create_tile(coords)
			var td: TileData = src.get_tile_data(coords, 0)
			if row == 1 and col != 6:
				td.add_collision_polygon(0)
				if col == 15:
					td.set_collision_polygon_points(0, 0, half_bot_poly)
				else:
					td.set_collision_polygon_points(0, 0, full_poly)
	return ts


static func _paint_collision_layout(
	g: TileMapLayer, w: TileMapLayer, dec: TileMapLayer
) -> void:
	# Base navigable grid marker on GroundLayer
	for y: int in range(MAP_ROWS):
		for x: int in range(MAP_COLS):
			g.set_cell(Vector2i(x, y), 0, T_SNOW)

	# Outer borders (top cliffs, side pines, bottom perimeter)
	_fill_solid(w, 0, 0, MAP_COLS, 3, W_SOLID)
	_fill_solid(w, 0, MAP_ROWS - 1, MAP_COLS, MAP_ROWS, W_SOLID)
	_fill_solid(w, 0, 0, 6, MAP_ROWS, W_SOLID)
	_fill_solid(w, 67, 0, MAP_COLS, MAP_ROWS, W_SOLID)

	# Northern Crater cliff flanks (leaving oval crater arena x=19..52, y=4..17 open)
	_fill_solid(w, 6, 3, 19, 17, W_SOLID)
	_fill_solid(w, 53, 3, 67, 17, W_SOLID)
	_fill_solid(w, 19, 3, 25, 6, W_SOLID)
	_fill_solid(w, 47, 3, 53, 6, W_SOLID)
	_fill_solid(w, 19, 14, 24, 17, W_SOLID)
	_fill_solid(w, 48, 14, 53, 17, W_SOLID)

	# Central Glacial Ravine & Cliffs (bridge open cleanly at tx=33..38!)
	_fill_solid(w, 6, 17, 33, 29, W_SOLID)
	_fill_solid(w, 39, 17, 67, 29, W_SOLID)

	# Tower & Upper-West Barracks House (tx=8..25, ty=29..33; front courtyard y>=544 open)
	_fill_solid(w, 8, 29, 25, 34, W_SOLID)
	# Lower-West Houses (leaving paved courtyard x>=368 and west lane open)
	_fill_solid(w, 6, 34, 15, 43, W_SOLID)
	_fill_solid(w, 11, 38, 22, 47, W_SOLID)

	# Eastern Training Yard fences (with wide west entrance at ty=34..39!)
	_fill_solid(w, 46, 29, 67, 30, W_FENCE)
	_fill_solid(w, 46, 44, 67, 45, W_FENCE)
	_fill_solid(w, 66, 29, 67, 45, W_FENCE)
	_fill_solid(w, 46, 30, 47, 34, W_FENCE)
	_fill_solid(w, 46, 40, 47, 45, W_FENCE)

	dec.set_cell(Vector2i(36, 7), 0, D_MARKER)


static func _fill_solid(
	w: TileMapLayer, x0: int, y0: int, x1: int, y1: int, tile: Vector2i
) -> void:
	for y: int in range(y0, y1):
		for x: int in range(x0, x1):
			w.set_cell(Vector2i(x, y), 0, tile)
