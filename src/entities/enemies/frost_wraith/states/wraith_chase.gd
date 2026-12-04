extends State


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		w.velocity = Vector2.ZERO
		return

	var player: Node2D = w.find_player()
	if player == null:
		transition_requested.emit(&"Patrol")
		return

	var diff: Vector2 = player.global_position - w.global_position
	var dist: float = diff.length()
	if dist > w.aggro_radius * 1.55:
		transition_requested.emit(&"Patrol")
		return

	w.anim_timer += delta
	w.sprite.frame = 3 if dist < 34.0 else (2 if int(w.anim_timer * 5.0) % 2 == 0 else 1)
	w.velocity = diff.normalized() * w.get_move_speed()
	w.sprite.flip_h = w.velocity.x < 0.0
	w.move_and_slide()
