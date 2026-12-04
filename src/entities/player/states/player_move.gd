extends State


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		p.velocity = Vector2.ZERO
		transition_requested.emit(&"Idle")
		return
	if Input.is_action_just_pressed(&"attack"):
		transition_requested.emit(&"Attack")
		return
	if Input.is_action_just_pressed(&"action_secondary") and p.dash_cooldown <= 0.0:
		transition_requested.emit(&"Dash")
		return

	var dir: Vector2 = p.get_move_input()
	if dir.length_squared() <= 0.01:
		p.velocity = Vector2.ZERO
		transition_requested.emit(&"Idle")
		return

	p.facing_dir = dir.normalized()
	p.velocity = p.facing_dir * p.get_move_speed()
	p.move_and_slide()

	p.anim_timer += delta
	var col: int = 2 if int(p.anim_timer * 7.5) % 2 == 0 else 3
	p.update_sprite_frame(col)
