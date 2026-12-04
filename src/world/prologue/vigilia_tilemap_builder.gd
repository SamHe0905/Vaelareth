class_name VigiliaTilemapBuilder
extends RefCounted

const TILESET_TEX: Texture2D = preload("res://src/assets/sprites/north_tileset_16.png")
const TILE_PX: int = 16
const MAP_COLS: int = 72
const MAP_ROWS: int = 48

# Row 0 (Ground)
const T_SNOW_0: Vector2i = Vector2i(0, 0)
const T_SNOW_1: Vector2i = Vector2i(1, 0)
const T_SNOW_2: Vector2i = Vector2i(2, 0)
const T_COBBLE_0: Vector2i = Vector2i(3, 0)
const T_COBBLE_1: Vector2i = Vector2i(4, 0)
const T_COBBLE_2: Vector2i = Vector2i(5, 0)
const T_BRIDGE_V: Vector2i = Vector2i(7, 0)
const T_CHASM: Vector2i = Vector2i(8, 0)
const T_ICE_CRACK: Vector2i = Vector2i(9, 0)
const T_CRATER_ASH: Vector2i = Vector2i(10, 0)
const T_CRATER_GLOW: Vector2i = Vector2i(11, 0)
const T_TRAIL: Vector2i = Vector2i(12, 0)
const T_RUNE_FLOOR: Vector2i = Vector2i(13, 0)
const T_STAIRS: Vector2i = Vector2i(15, 0)

# Row 1 (Solid Walls / Props)
const W_WALL_TOP: Vector2i = Vector2i(0, 1)
const W_WALL_FRONT: Vector2i = Vector2i(1, 1)
const W_CLIFF_TOP: Vector2i = Vector2i(3, 1)
const W_CLIFF_FACE: Vector2i = Vector2i(4, 1)
const W_PINE_TOP: Vector2i = Vector2i(6, 1)
const W_PINE_BOT: Vector2i = Vector2i(7, 1)
const W_ROOF_L: Vector2i = Vector2i(8, 1)
const W_ROOF_M: Vector2i = Vector2i(9, 1)
const W_ROOF_R: Vector2i = Vector2i(10, 1)
const W_HOUSE_WALL: Vector2i = Vector2i(11, 1)
const W_HOUSE_WIN: Vector2i = Vector2i(12, 1)
const W_DOOR_TOP: Vector2i = Vector2i(13, 1)
const W_DOOR_BOT: Vector2i = Vector2i(14, 1)
const W_FENCE: Vector2i = Vector2i(15, 1)

# Row 2 (Decor)
const D_ROCK: Vector2i = Vector2i(0, 2)
const D_LANTERN: Vector2i = Vector2i(1, 2)
const D_BANNER: Vector2i = Vector2i(2, 2)
const D_CRYSTAL: Vector2i = Vector2i(3, 2)
const D_BRAZIER: Vector2i = Vector2i(4, 2)


static func build_into(level: Node2D) -> void:
	var ts: TileSet = _create_tileset()

	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.z_index = -6
	level.add_child(ground)

	var walls: TileMapLayer = TileMapLayer.new()
	walls.name = "WallsLayer"
	walls.tile_set = ts
	walls.z_index = -4
	walls.collision_enabled = true
	level.add_child(walls)

	var decor: TileMapLayer = TileMapLayer.new()
	decor.name = "DecorLayer"
	decor.tile_set = ts
	decor.z_index = -3
	decor.collision_enabled = false
	level.add_child(decor)

	_paint_ground(ground)
	_paint_walls_and_houses(walls, decor)
	_paint_decor(decor)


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
			elif row == 0 and (col == 8 or col == 9):
				# Ice chasm tiles are solid boundaries so player cannot walk into the abyss
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_poly)

	return ts


static func _paint_ground(g: TileMapLayer) -> void:
	for y: int in range(MAP_ROWS):
		for x: int in range(MAP_COLS):
			var h: int = (x * 13 + y * 29) % 11
			var snow: Vector2i = T_SNOW_1 if h == 0 else (T_SNOW_2 if h == 5 else T_SNOW_0)
			g.set_cell(Vector2i(x, y), 0, snow)

	# Southern Tower Courtyard (cobblestone plaza)
	_fill_rect(g, 8, 28, 42, 44, T_COBBLE_0, true)
	# Rune central hearth plaza
	_fill_rect(g, 21, 34, 29, 39, T_RUNE_FLOOR, false)
	# Eastern Training Yard & East Gate road
	_fill_rect(g, 42, 31, 66, 42, T_TRAIL, false)
	_fill_rect(g, 48, 30, 62, 40, T_COBBLE_1, false)
	# Bridge across the glacial ravine (x=31..39, y=20..28)
	for y: int in range(20, 28):
		for x: int in range(31, 39):
			g.set_cell(Vector2i(x, y), 0, T_BRIDGE_V)
	# Stairs up onto bridge & into crater
	for x: int in range(32, 38):
		g.set_cell(Vector2i(x, 28), 0, T_STAIRS)
		g.set_cell(Vector2i(x, 19), 0, T_STAIRS)

	# Northern Reactor Crater (circular ash + glowing Core fissures)
	var center: Vector2 = Vector2(35.0, 11.5)
	for y: int in range(4, 19):
		for x: int in range(16, 54):
			var d: float = Vector2(float(x) - center.x, (float(y) - center.y) * 1.45).length()
			if d <= 13.5:
				var is_fissure: bool = (
					(absf(float(x) - center.x) < 1.3 and absf(float(y) - center.y) < 7.5)
					or (absf(float(y) - center.y) < 1.1 and absf(float(x) - center.x) < 9.5)
				)
				g.set_cell(
					Vector2i(x, y), 0, T_CRATER_GLOW if (is_fissure and d > 2.2) else T_CRATER_ASH
				)
			elif d <= 15.5:
				g.set_cell(Vector2i(x, y), 0, T_TRAIL)


static func _paint_walls_and_houses(w: TileMapLayer, dec: TileMapLayer) -> void:
	# Outer perimeter cliffs & battlements
	for x: int in range(MAP_COLS):
		w.set_cell(Vector2i(x, 0), 0, W_CLIFF_TOP)
		w.set_cell(Vector2i(x, 1), 0, W_CLIFF_FACE)
		w.set_cell(Vector2i(x, 2), 0, W_CLIFF_FACE)
		w.set_cell(Vector2i(x, MAP_ROWS - 2), 0, W_WALL_TOP)
		w.set_cell(Vector2i(x, MAP_ROWS - 1), 0, W_WALL_FRONT)
	for y: int in range(3, MAP_ROWS - 2):
		w.set_cell(Vector2i(0, y), 0, W_CLIFF_FACE)
		w.set_cell(Vector2i(1, y), 0, W_CLIFF_FACE)
		w.set_cell(Vector2i(MAP_COLS - 2, y), 0, W_CLIFF_FACE)
		w.set_cell(Vector2i(MAP_COLS - 1, y), 0, W_CLIFF_FACE)

	# Glacial Ravine separating South Post from North Reactor Crater (leaving bridge x=31..38 open!)
	for y: int in range(20, 27):
		for x: int in range(2, 31):
			w.set_cell(Vector2i(x, y), 0, T_ICE_CRACK if (x + y) % 5 == 0 else T_CHASM)
		for x: int in range(39, MAP_COLS - 2):
			w.set_cell(Vector2i(x, y), 0, T_ICE_CRACK if (x + y) % 5 == 0 else T_CHASM)
	for x: int in range(2, 31):
		w.set_cell(Vector2i(x, 19), 0, W_CLIFF_TOP)
		w.set_cell(Vector2i(x, 27), 0, W_CLIFF_FACE)
	for x: int in range(39, MAP_COLS - 2):
		w.set_cell(Vector2i(x, 19), 0, W_CLIFF_TOP)
		w.set_cell(Vector2i(x, 27), 0, W_CLIFF_FACE)

	# Two proportionate Tower Barracks Houses (2-tile tall doors matching Kaelen!)
	_build_house(w, 10, 29, 7)
	_build_house(w, 52, 28, 7)

	# Fencing around Training Yard
	for x: int in range(47, 63):
		if x < 53 or x > 56:
			w.set_cell(Vector2i(x, 41), 0, W_FENCE)

	# Snow-laden pine groves framing the map
	var pine_spots: Array[Vector2i] = [
		Vector2i(4, 30), Vector2i(6, 33), Vector2i(4, 38), Vector2i(6, 42),
		Vector2i(65, 29), Vector2i(67, 33), Vector2i(66, 42),
		Vector2i(6, 8), Vector2i(10, 12), Vector2i(8, 16),
		Vector2i(60, 8), Vector2i(64, 12), Vector2i(62, 16),
	]
	for pt: Vector2i in pine_spots:
		dec.set_cell(Vector2i(pt.x, pt.y - 1), 0, W_PINE_TOP)
		w.set_cell(pt, 0, W_PINE_BOT)


static func _build_house(w: TileMapLayer, x0: int, y0: int, width: int) -> void:
	var door_x: int = x0 + int(width / 2)
	for dx: int in range(width):
		var roof_t: Vector2i = W_ROOF_L if dx == 0 else (W_ROOF_R if dx == width - 1 else W_ROOF_M)
		w.set_cell(Vector2i(x0 + dx, y0), 0, roof_t)
		w.set_cell(Vector2i(x0 + dx, y0 + 1), 0, roof_t)
		if x0 + dx == door_x:
			w.set_cell(Vector2i(x0 + dx, y0 + 2), 0, W_DOOR_TOP)
			w.set_cell(Vector2i(x0 + dx, y0 + 3), 0, W_DOOR_BOT)
		elif dx == 1 or dx == width - 2:
			w.set_cell(Vector2i(x0 + dx, y0 + 2), 0, W_HOUSE_WIN)
			w.set_cell(Vector2i(x0 + dx, y0 + 3), 0, W_HOUSE_WALL)
		else:
			w.set_cell(Vector2i(x0 + dx, y0 + 2), 0, W_HOUSE_WALL)
			w.set_cell(Vector2i(x0 + dx, y0 + 3), 0, W_HOUSE_WALL)


static func _paint_decor(dec: TileMapLayer) -> void:
	for lx: int in [30, 39]:
		dec.set_cell(Vector2i(lx, 28), 0, D_LANTERN)
		dec.set_cell(Vector2i(lx, 19), 0, D_LANTERN)
	for bx: int in [20, 30]:
		dec.set_cell(Vector2i(bx, 34), 0, D_BRAZIER)
		dec.set_cell(Vector2i(bx, 39), 0, D_BRAZIER)
	for bn: Vector2i in [Vector2i(13, 33), Vector2i(55, 32), Vector2i(64, 35)]:
		dec.set_cell(bn, 0, D_BANNER)
	for cr: Vector2i in [
		Vector2i(21, 8), Vector2i(49, 8), Vector2i(22, 16), Vector2i(48, 16),
		Vector2i(35, 5),
	]:
		dec.set_cell(cr, 0, D_CRYSTAL)
	for rk: Vector2i in [Vector2i(15, 42), Vector2i(44, 43), Vector2i(16, 15), Vector2i(55, 14)]:
		dec.set_cell(rk, 0, D_ROCK)


static func _fill_rect(
	g: TileMapLayer, x0: int, y0: int, x1: int, y1: int, tile: Vector2i, vary_cobble: bool
) -> void:
	for y: int in range(y0, y1):
		for x: int in range(x0, x1):
			var chosen: Vector2i = tile
			if vary_cobble:
				var m: int = (x * 7 + y * 11) % 7
				chosen = T_COBBLE_1 if m == 0 else (T_COBBLE_2 if m == 3 else T_COBBLE_0)
			g.set_cell(Vector2i(x, y), 0, chosen)
