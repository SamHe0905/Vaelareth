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
var _add_mat: CanvasItemMaterial = null


func _ready() -> void:
	z_index = 6
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _add_mat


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
		_draw_stagger_orbit()
		return
	if not active:
		return
	if is_aoe:
		_draw_runic_aoe()
	else:
		_draw_energy_lane()
	_draw_warning_crest()


func _draw_stagger_orbit() -> void:
	var gold: Color = Color(1.0, 0.90, 0.32, 0.95)
	var halo: Color = Color(1.0, 0.78, 0.24, 0.32)
	draw_arc(Vector2(0.0, -34.0), 11.0, 0.0, TAU, 24, halo, 1.4)
	for i: int in range(3):
		var ang: float = _time * 5.6 + float(i) * (TAU / 3.0)
		var pt: Vector2 = Vector2(cos(ang) * 11.0, -34.0 + sin(ang) * 3.8)
		var trail: Vector2 = Vector2(
			cos(ang - 0.35) * 11.0, -34.0 + sin(ang - 0.35) * 3.8
		)
		draw_line(trail, pt, Color(1.0, 0.84, 0.28, 0.45), 1.6)
		draw_circle(pt, 2.4, gold)
		draw_circle(pt, 1.1, Color(1.0, 1.0, 0.85, 1.0))


func _draw_runic_aoe() -> void:
	var pulse: float = 0.82 + 0.18 * sin(_time * 24.0)
	var rim: Color = Color(
		custom_color.r, custom_color.g, custom_color.b, (0.55 + 0.42 * progress) * pulse
	)
	var core_glow: Color = Color(
		custom_color.r, custom_color.g, custom_color.b, 0.16 + 0.18 * progress
	)
	var hot: Color = Color(1.0, 0.92, 0.62, 0.85 * progress)

	# Soft multi-layer radial fill + crisp pulsing outer rune boundary
	draw_circle(Vector2.ZERO, aoe_radius * progress, core_glow)
	var inner_glow: Color = Color(custom_color.r, custom_color.g, custom_color.b, 0.14)
	draw_circle(Vector2.ZERO, aoe_radius * progress * 0.65, inner_glow)
	draw_arc(Vector2.ZERO, aoe_radius, 0.0, TAU, 36, rim, 2.2)
	draw_arc(Vector2.ZERO, aoe_radius - 3.0, 0.0, TAU, 32, Color(rim.r, rim.g, rim.b, 0.35), 1.0)
	draw_arc(Vector2.ZERO, maxf(3.0, aoe_radius * progress), 0.0, TAU, 32, hot, 1.6)

	# Rotating 6-point runic sigil ticks around perimeter
	var rot: float = _time * (2.2 + progress * 3.2)
	for i: int in range(6):
		var a: float = rot + float(i) * (TAU / 6.0)
		var p_in: Vector2 = Vector2(cos(a), sin(a)) * (aoe_radius - 6.0)
		var p_out: Vector2 = Vector2(cos(a), sin(a)) * (aoe_radius + 2.0)
		draw_line(p_in, p_out, hot, 1.6)


func _draw_energy_lane() -> void:
	var origin: Vector2 = Vector2(0.0, -6.0)
	var reach: float = maxf(34.0, aoe_radius) + 14.0 * progress
	var tip: Vector2 = origin + aim_dir * reach
	var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)
	var aura: Color = Color(custom_color.r, custom_color.g, custom_color.b, 0.28 + 0.36 * progress)
	var core: Color = Color(1.0, 0.94, 0.72, 0.75 + 0.25 * progress)

	# Soft wide energy ribbon + hot core beam
	var ribbon: PackedVector2Array = PackedVector2Array([
		origin + perp * 6.0,
		tip + perp * (3.0 + 2.5 * progress),
		tip - perp * (3.0 + 2.5 * progress),
		origin - perp * 6.0,
	])
	var rib_col: Color = Color(
		custom_color.r, custom_color.g, custom_color.b, 0.18 + 0.16 * progress
	)
	draw_colored_polygon(ribbon, rib_col)
	draw_line(origin, tip, aura, 5.0)
	draw_line(origin, tip, core, 1.8)

	# Animated sliding chevrons along the attack trajectory
	var phase_shift: float = fmod(_time * 3.2, 1.0)
	for idx: int in range(3):
		var frac: float = clampf((float(idx) + phase_shift) / 3.0, 0.08, 0.92)
		var c_pos: Vector2 = origin + aim_dir * (reach * frac)
		var wing: float = 5.5
		draw_line(c_pos - aim_dir * 4.5 + perp * wing, c_pos, core, 1.6)
		draw_line(c_pos - aim_dir * 4.5 - perp * wing, c_pos, core, 1.6)

	# Bright spearhead tip
	var head: PackedVector2Array = PackedVector2Array([
		tip + aim_dir * 4.0,
		tip - aim_dir * 6.0 + perp * 6.0,
		tip - aim_dir * 6.0 - perp * 6.0,
	])
	draw_colored_polygon(head, core)


func _draw_warning_crest() -> void:
	var flash: float = 0.78 + 0.22 * sin(_time * 28.0)
	var glow_col: Color = Color(1.0, 0.86, 0.36, 0.55 * flash)
	var core_col: Color = Color(1.0, 0.96, 0.78, 0.98)
	draw_circle(Vector2(0.0, -40.0), 7.5, glow_col)
	draw_rect(Rect2(-1.5, -45.5, 3.0, 7.5), core_col)
	draw_rect(Rect2(-1.5, -36.0, 3.0, 2.5), core_col)
