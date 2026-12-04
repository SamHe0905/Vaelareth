extends State

const STOP_DECEL: float = 980.0


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p != null:
		p.anim_timer = 0.0
		p.update_sprite_pose(&"idle", 0.0)


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	if p.velocity.length_squared() > 1.0:
		p.velocity = p.velocity.move_toward(Vector2.ZERO, STOP_DECEL * delta)
		p.move_and_slide()
	else:
		p.velocity = Vector2.ZERO

	p.anim_timer += delta
	p.update_sprite_pose(&"idle", p.anim_timer)

	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if Input.is_action_just_pressed(&"attack"):
		transition_requested.emit(&"Attack")
		return
	if Input.is_action_just_pressed(&"action_secondary") and p.dash_cooldown <= 0.0:
		transition_requested.emit(&"Dash")
		return
	var dir: Vector2 = p.get_move_input()
	if dir.length_squared() > 0.01:
		transition_requested.emit(&"Move")
