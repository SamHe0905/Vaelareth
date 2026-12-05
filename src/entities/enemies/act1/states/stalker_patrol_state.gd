class_name StalkerPatrolState
extends State

var _timer: float = 0.0
var _dir: Vector2 = Vector2.RIGHT


func enter(_prev_state: StringName) -> void:
	_timer = 1.4
	_dir = Vector2.RIGHT if randf() > 0.5 else Vector2.LEFT


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null or e.stagger_timer > 0.0:
		if e != null:
			e.velocity = Vector2.ZERO
			e.move_and_slide()
		return
	var pl: Node2D = e.find_player()
	if pl != null and e.global_position.distance_to(pl.global_position) <= e.aggro_radius:
		transition_requested.emit(&"Rush")
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 1.8
		var to_home: Vector2 = e.home_position - e.global_position
		_dir = to_home.normalized() if to_home.length() > 36.0 else -_dir
	e.velocity = _dir * e.get_effective_speed() * 0.45
	if e.sprite != null and absf(_dir.x) > 0.1:
		e.sprite.flip_h = _dir.x < 0.0
	e.move_and_slide()
