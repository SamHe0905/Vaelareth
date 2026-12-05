class_name PlayerCombatOverlay
extends Node2D

var player_ref: Player = null

var _time: float = 0.0
var _add_mat: CanvasItemMaterial = null


func _ready() -> void:
	z_index = 6
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _add_mat


func _process(delta: float) -> void:
	_time += delta
	if player_ref == null:
		return
	queue_redraw()


func _draw() -> void:
	if player_ref == null:
		return
	var kit: PlayerCombatKit = player_ref.combat_kit
	var center: Vector2 = Vector2(0.0, -14.0)

	if kit.is_parrying():
		var ratio: float = clampf(kit.parry_window / maxf(0.05, kit.parry_window_max), 0.0, 1.0)
		var rad: float = 17.0 + 4.5 * ratio
		var shield_col: Color = Color(0.38, 0.96, 1.0, 0.42 + 0.48 * ratio)
		var gold_col: Color = Color(1.0, 0.92, 0.42, 0.92)
		draw_circle(center, rad, Color(0.32, 0.88, 1.0, 0.16 * ratio))
		draw_arc(center, rad, 0.0, TAU, 28, shield_col, 2.2)
		var aim_ang: float = player_ref.facing_dir.angle()
		draw_arc(center, rad + 2.5, aim_ang - 0.95, aim_ang + 0.95, 16, gold_col, 2.8)
		draw_arc(
			center, rad + 4.5, aim_ang - 0.65, aim_ang + 0.65, 12, Color(1.0, 1.0, 0.9, 0.75), 1.2
		)

	if kit.perfect_dodge_flash > 0.0:
		var t: float = clampf(kit.perfect_dodge_flash / 0.25, 0.0, 1.0)
		draw_arc(
			center, 14.0 + (1.0 - t) * 20.0, 0.0, TAU, 24, Color(0.36, 0.96, 1.0, t * 0.90), 2.4
		)
		draw_arc(
			center, 9.0 + (1.0 - t) * 14.0, 0.0, TAU, 20, Color(1.0, 0.94, 0.60, t * 0.70), 1.4
		)

	if kit.is_charging:
		var prog: float = clampf(kit.charge_time / PlayerCombatKit.CHARGE_THRESHOLD, 0.0, 1.0)
		var ready: bool = prog >= 1.0
		var bar_w: float = 24.0
		draw_rect(Rect2(-12.0, 5.0, bar_w, 4.0), Color(0.06, 0.09, 0.18, 0.82))
		var fill_col: Color = (
			Color(1.0, 0.90, 0.34, 1.0) if ready else Color(0.36, 0.92, 1.0, 0.95)
		)
		draw_rect(Rect2(-11.0, 6.0, (bar_w - 2.0) * prog, 2.0), fill_col)
		var pulse: float = 0.75 + 0.25 * sin(_time * 22.0)
		if ready:
			draw_arc(center, 19.0 + pulse * 2.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.34, 0.85), 2.0)
			draw_circle(center, 16.0, Color(1.0, 0.84, 0.26, 0.16 * pulse))
		else:
			draw_arc(center, 22.0 - 6.0 * prog, 0.0, TAU, 20, Color(0.40, 0.92, 1.0, 0.45), 1.3)
