class_name TacticalMinimap
extends Control

const WORLD_SIZE: Vector2 = Vector2(768.0, 512.0)
const MAP_SIZE: Vector2 = Vector2(74.0, 50.0)

var _accum: float = 0.0
var _world_size: Vector2 = WORLD_SIZE
var _player_dot: Vector2 = Vector2(-1.0, -1.0)
var _enemy_dots: Array[Vector2] = []
var _npc_dots: Array[Vector2] = []
var _door_dots: Array[Vector2] = []
var _puzzle_dots: Array[Vector2] = []


func _ready() -> void:
	custom_minimum_size = MAP_SIZE
	size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	call_deferred(&"_initial_scan")


func _initial_scan() -> void:
	_scan_world()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_accum += delta
	if _accum >= 0.12:
		_accum = 0.0
		_scan_world()
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.04, 0.06, 0.12, 0.78), true)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), UiStyleHelper.COL_GOLD_DIM, false, 1.0)

	for pt: Vector2 in _puzzle_dots:
		draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(0.32, 0.98, 0.64, 0.95))
	for pt: Vector2 in _door_dots:
		draw_rect(Rect2(pt - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.34, 0.92, 1.0, 1.0))
	for pt: Vector2 in _npc_dots:
		draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.84, 0.34, 0.95))
	for pt: Vector2 in _enemy_dots:
		draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(0.98, 0.30, 0.40, 0.95))
	if _player_dot.x >= 0.0:
		draw_rect(Rect2(_player_dot - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color.WHITE)


func _scan_world() -> void:
	_player_dot = Vector2(-1.0, -1.0)
	_enemy_dots.clear()
	_npc_dots.clear()
	_door_dots.clear()
	_puzzle_dots.clear()

	var scene: Node = get_parent().get_parent() if get_parent() != null else null
	if scene == null or scene.get_node_or_null("YSortRoot") == null:
		scene = get_tree().current_scene
	if scene == null:
		return
	if scene.has_method(&"get_world_bounds_size"):
		_world_size = scene.call(&"get_world_bounds_size") as Vector2
	else:
		_world_size = WORLD_SIZE
	var ysort: Node = scene.get_node_or_null("YSortRoot")
	var roots: Array[Node] = [scene]
	if ysort != null:
		roots.append(ysort)

	for root: Node in roots:
		for child: Node in root.get_children():
			if not (child is Node2D):
				continue
			var n2d: Node2D = child as Node2D
			if not n2d.visible:
				continue
			var mapped: Vector2 = _to_mini(n2d.global_position)
			if child.is_in_group(&"player"):
				_player_dot = mapped
			elif (
				child is FrostWraith
				or child is Act1EnemyBase
				or child is CampaignBoss
				or child is KravokVeyr
			):
				_enemy_dots.append(mapped)
			elif child is ZoneDoorway or child is WarpPortal:
				_door_dots.append(mapped)
			elif (
				child is FloorPressurePlate
				or child is RuneOrderPillar
				or child is TimedRelayCrystal
				or child is PushRuneBlock
			):
				_puzzle_dots.append(mapped)
			elif (
				child is StoryNpc
				or child is MerchantNpc
				or child is ForgeAnvil
				or child is CheckpointCrystal
				or child is AldricNpc
			):
				_npc_dots.append(mapped)


func _to_mini(world_pos: Vector2) -> Vector2:
	var rx: float = clampf(world_pos.x / maxf(1.0, _world_size.x), 0.04, 0.96)
	var ry: float = clampf(world_pos.y / maxf(1.0, _world_size.y), 0.06, 0.94)
	return Vector2(rx * MAP_SIZE.x, ry * MAP_SIZE.y)
