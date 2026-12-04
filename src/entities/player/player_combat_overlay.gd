class_name PlayerCombatOverlay
extends Node2D

var player_ref: Player = null


func _ready() -> void:
	z_index = 6


func _process(_delta: float) -> void:
	if player_ref == null:
		return
	var kit: PlayerCombatKit = player_ref.combat_kit
	if kit.is_parrying() or kit.is_charging or kit.perfect_dodge_flash > 0.0:
		queue_redraw()
	elif visible:
		queue_redraw()


func _draw() -> void:
	if player_ref == null:
		return
	var kit: PlayerCombatKit = player_ref.combat_kit

	if kit.is_parrying():
		var ratio: float = clampf(kit.parry_window / maxf(0.05, kit.parry_window_max), 0.0, 1.0)
		var rad: float = 17.0 + 4.0 * ratio
		var shield_col: Color = Color(0.42, 0.96, 1.0, 0.45 + 0.45 * ratio)
		var gold_col: Color = Color(1.0, 0.90, 0.36, 0.85)
		draw_arc(Vector2(0.0, -14.0), rad, 0.0, TAU, 24, shield_col, 2.0)
		var aim_ang: float = player_ref.facing_dir.angle()
		draw_arc(
			Vector2(0.0, -14.0), rad + 2.0, aim_ang - 0.85, aim_ang + 0.85, 14, gold_col, 2.5
		)

	if kit.perfect_dodge_flash > 0.0:
		var t: float = clampf(kit.perfect_dodge_flash / 0.25, 0.0, 1.0)
		draw_arc(
			Vector2(0.0, -12.0),
			14.0 + (1.0 - t) * 18.0,
			0.0,
			TAU,
			20,
			Color(0.36, 0.96, 1.0, t * 0.85),
			2.0
		)

	if kit.is_charging:
		var prog: float = clampf(kit.charge_time / PlayerCombatKit.CHARGE_THRESHOLD, 0.0, 1.0)
		var ready: bool = prog >= 1.0
		var bar_w: float = 24.0
		draw_rect(Rect2(-12.0, 5.0, bar_w, 4.0), Color(0.04, 0.06, 0.12, 0.90))
		var fill_col: Color = (
			Color(1.0, 0.88, 0.30, 1.0) if ready else Color(0.36, 0.92, 1.0, 0.95)
		)
		draw_rect(Rect2(-11.0, 6.0, (bar_w - 2.0) * prog, 2.0), fill_col)
		if ready:
			draw_arc(Vector2(0.0, -12.0), 19.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.30, 0.72), 1.5)
