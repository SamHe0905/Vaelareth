extends State

const MOVE_ACCEL: float = 1280.0


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p != null:
		p.anim_timer = 0.0
		p.update_sprite_pose(&"walk", 0.0)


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
		transition_requested.emit(&"Idle")
		return

	var target_dir: Vector2 = dir.normalized()
	p.facing_dir = target_dir
	var max_spd: float = p.get_move_speed()
	p.velocity = p.velocity.move_toward(target_dir * max_spd, MOVE_ACCEL * delta)
	p.move_and_slide()

	var spd_ratio: float = clampf(p.velocity.length() / maxf(1.0, max_spd), 0.35, 1.35)
	p.anim_timer += delta * spd_ratio
	p.update_sprite_pose(&"walk", p.anim_timer)
