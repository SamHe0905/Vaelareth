class_name ArcherRetreatState
extends State

const SAFE_DIST: float = 122.0
const MAX_RETREAT_TIME: float = 0.85

var _timer: float = 0.0
var _strafe_sign: float = 1.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.0
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"Kite")
		return
	var pl: Node2D = e.find_player()
	if pl == null:
		transition_requested.emit(&"Watch")
		return
	var diff: Vector2 = e.global_position - pl.global_position
	var dist: float = diff.length()
	_timer += delta
	if dist >= SAFE_DIST or _timer >= MAX_RETREAT_TIME:
		transition_requested.emit(&"AimShoot")
		return
	var away: Vector2 = diff / maxf(1.0, dist) if dist > 1.0 else Vector2.UP
	var strafe: Vector2 = Vector2(-away.y, away.x) * _strafe_sign * 0.35
	var flee_dir: Vector2 = (away + strafe).normalized()
	e.velocity = flee_dir * e.get_effective_speed() * 1.28
	if e.sprite != null and absf(away.x) > 0.1:
		e.sprite.flip_h = away.x > 0.0
	e.move_and_slide()
