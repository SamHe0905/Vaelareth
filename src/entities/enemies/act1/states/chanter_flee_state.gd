class_name ChanterFleeState
extends State

const SAFE_DIST: float = 115.0
const MAX_FLEE_TIME: float = 0.80

var _timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.0


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"Orbit")
		return
	var pl: Node2D = e.find_player()
	if pl == null:
		transition_requested.emit(&"Orbit")
		return
	var diff: Vector2 = e.global_position - pl.global_position
	var dist: float = diff.length()
	_timer += delta
	if dist >= SAFE_DIST or _timer >= MAX_FLEE_TIME:
		transition_requested.emit(&"Orbit")
		return
	var away: Vector2 = diff / maxf(1.0, dist) if dist > 1.0 else Vector2.DOWN
	e.velocity = away * e.get_effective_speed() * 1.25
	if e.sprite != null and absf(away.x) > 0.1:
		e.sprite.flip_h = away.x > 0.0
	e.move_and_slide()
