class_name GolemMarchState
extends State

const SLAM_TRIGGER_DIST: float = 48.0

var _cooldown: float = 0.0


func enter(_prev_state: StringName) -> void:
	_cooldown = 0.35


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
		transition_requested.emit(&"Guard")
		return
	var diff: Vector2 = pl.global_position - e.global_position
	var dist: float = diff.length()
	if dist > e.aggro_radius * 1.45:
		transition_requested.emit(&"Guard")
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if dist <= SLAM_TRIGGER_DIST and _cooldown <= 0.0:
		transition_requested.emit(&"Slam")
		return
	var dir: Vector2 = diff / maxf(1.0, dist)
	e.velocity = dir * e.get_effective_speed()
	if e.sprite != null and absf(dir.x) > 0.08:
		e.sprite.flip_h = dir.x < 0.0
	e.move_and_slide()
