extends State

var _patrol_target: Vector2 = Vector2.ZERO
var _wait_timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w != null:
		_pick_target(w)


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		w.velocity = Vector2.ZERO
		return

	w.anim_timer += delta
	w.sprite.frame = 0 if int(w.anim_timer * 3.0) % 2 == 0 else 1

	var player: Node2D = w.find_player()
	if player != null and w.global_position.distance_to(player.global_position) <= w.aggro_radius:
		transition_requested.emit(&"Chase")
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		w.velocity = Vector2.ZERO
		return

	var to_target: Vector2 = _patrol_target - w.global_position
	if to_target.length() <= 6.0:
		_wait_timer = randf_range(0.6, 1.4)
		_pick_target(w)
		w.velocity = Vector2.ZERO
		return

	w.velocity = to_target.normalized() * (w.get_move_speed() * 0.55)
	w.sprite.flip_h = w.velocity.x < 0.0
	w.move_and_slide()


func _pick_target(w: FrostWraith) -> void:
	var angle: float = randf_range(0.0, TAU)
	var dist: float = randf_range(12.0, w.patrol_radius)
	_patrol_target = w.home_position + Vector2(cos(angle), sin(angle)) * dist
