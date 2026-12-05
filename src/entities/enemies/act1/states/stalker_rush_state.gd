class_name StalkerRushState
extends State

var _weave_t: float = 0.0
var _cooldown: float = 0.0


func enter(_prev_state: StringName) -> void:
	_weave_t = 0.0
	_cooldown = 0.25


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
		transition_requested.emit(&"Patrol")
		return
	var diff: Vector2 = pl.global_position - e.global_position
	var dist: float = diff.length()
	if dist > e.aggro_radius * 1.45:
		transition_requested.emit(&"Patrol")
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if dist <= 46.0 and _cooldown <= 0.0:
		transition_requested.emit(&"Slash")
		return
	_weave_t += delta
	var fwd: Vector2 = diff / maxf(1.0, dist)
	var perp: Vector2 = Vector2(-fwd.y, fwd.x) * sin(_weave_t * 4.5) * 0.28
	var move_dir: Vector2 = (fwd + perp).normalized()
	e.velocity = move_dir * e.get_effective_speed()
	if e.sprite != null and absf(fwd.x) > 0.08:
		e.sprite.flip_h = fwd.x < 0.0
	e.move_and_slide()
