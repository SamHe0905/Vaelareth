class_name EnemyTelegraphOverlay
extends Node2D

var active: bool = false
var is_aoe: bool = false
var aim_dir: Vector2 = Vector2.DOWN
var progress: float = 0.0
var is_staggered: bool = false
var aoe_radius: float = 34.0
var custom_color: Color = Color(1.0, 0.24, 0.32, 1.0)

var _time: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	if active or is_staggered:
		_time += delta
		queue_redraw()


func set_telegraph(
	dir: Vector2,
	prog: float,
	aoe: bool,
	radius: float = 34.0,
	tint: Color = Color(1.0, 0.24, 0.32, 1.0)
) -> void:
	active = true
	aim_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
	progress = clampf(prog, 0.0, 1.0)
	is_aoe = aoe
	aoe_radius = radius
	custom_color = tint
	queue_redraw()


func clear_telegraph() -> void:
	if active:
		active = false
		progress = 0.0
		queue_redraw()


func set_staggered(val: bool) -> void:
	if is_staggered != val:
		is_staggered = val
		queue_redraw()


func _draw() -> void:
	if is_staggered:
		for i: int in range(3):
			var ang: float = _time * 5.2 + float(i) * (TAU / 3.0)
			var pt: Vector2 = Vector2(cos(ang) * 10.0, -34.0 + sin(ang) * 3.5)
			draw_circle(pt, 2.0, Color(1.0, 0.90, 0.30, 0.95))
		return

	if not active:
		return

	var col: Color = Color(
		custom_color.r, custom_color.g, custom_color.b, 0.45 + 0.42 * progress
	)
	var fill_col: Color = Color(custom_color.r, custom_color.g, custom_color.b, 0.24)
	var bright: Color = Color(1.0, 0.86, 0.38, 0.95)
	if is_aoe:
		draw_arc(Vector2.ZERO, aoe_radius, 0.0, TAU, 28, col, 1.8)
		draw_circle(Vector2.ZERO, aoe_radius * progress, fill_col)
	else:
		var reach: float = 28.0 + 12.0 * progress
		var tip: Vector2 = aim_dir * reach
		draw_line(Vector2(0.0, -6.0), tip + Vector2(0.0, -6.0), col, 3.0)
		var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x) * 5.0
		var head: PackedVector2Array = PackedVector2Array([
			tip + Vector2(0.0, -6.0),
			tip - aim_dir * 7.0 + perp + Vector2(0.0, -6.0),
			tip - aim_dir * 7.0 - perp + Vector2(0.0, -6.0),
		])
		draw_colored_polygon(head, bright)

	# Crisp "!" warning spark above head during final telegraph frames
	draw_rect(Rect2(-1.5, -42.0, 3.0, 7.0), bright)
	draw_rect(Rect2(-1.5, -33.0, 3.0, 2.5), bright)
