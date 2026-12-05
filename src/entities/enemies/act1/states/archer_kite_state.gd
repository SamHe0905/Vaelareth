class_name ArcherKiteState
extends State

const RETREAT_DIST: float = 88.0
const IDEAL_MAX: float = 165.0

var _shot_cd: float = 0.45


func enter(_prev_state: StringName) -> void:
	_shot_cd = 0.45


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		e.velocity = Vector2.ZERO
		e.move_and_slide()
		return
	var pl: Node2D = e.find_player()
	if pl == null:
		transition_requested.emit(&"Watch")
		return
	var diff: Vector2 = pl.global_position - e.global_position
	var dist: float = diff.length()
	if dist > e.aggro_radius * 1.45:
		transition_requested.emit(&"Watch")
		return
	if e.sprite != null and absf(diff.x) > 4.0:
		e.sprite.flip_h = diff.x < 0.0
	if dist < RETREAT_DIST:
		transition_requested.emit(&"Retreat")
		return
	_shot_cd = maxf(0.0, _shot_cd - delta)
	if dist <= IDEAL_MAX and _shot_cd <= 0.0:
		transition_requested.emit(&"AimShoot")
		return
	if dist > IDEAL_MAX:
		e.velocity = (diff / maxf(1.0, dist)) * e.get_effective_speed() * 0.85
	else:
		var perp: Vector2 = Vector2(-diff.y, diff.x).normalized()
		e.velocity = perp * e.get_effective_speed() * 0.40
	e.move_and_slide()
