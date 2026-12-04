extends State


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p != null:
		p.velocity = Vector2.ZERO
		p.anim_timer = 0.0
		p.update_sprite_frame(0)


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	p.anim_timer += delta
	var frame_idx: int = 0 if int(p.anim_timer * 2.4) % 2 == 0 else 1
	p.update_sprite_frame(frame_idx)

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
