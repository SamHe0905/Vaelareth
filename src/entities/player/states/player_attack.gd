extends State

const WINDUP_TIME: float = 0.032

var _duration: float = 0.20
var _hitbox_end: float = 0.14
var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _struck: bool = false
var _queued_next: bool = false


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_duration = p.get_attack_duration()
	_hitbox_end = _duration * 0.68
	_elapsed = 0.0
	_hitbox_on = false
	_struck = false
	_queued_next = false

	var move_dir: Vector2 = p.get_move_input()
	if move_dir.length_squared() > 0.01:
		p.facing_dir = move_dir.normalized()

	# Anticipation windup squash
	p.velocity = -p.facing_dir * 18.0
	p.apply_squash(1.14, 0.86)
	p.update_sprite_pose(&"attack_windup", 0.0)


func exit() -> void:
	var p: Player = actor as Player
	if p == null:
		return
	p.hitbox.deactivate()
	p.hide_slash_vfx()
	p.combo_step = (p.combo_step + 1) % 3
	p.combo_window_timer = 0.50


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed += delta
	p.velocity = p.velocity.move_toward(Vector2.ZERO, 310.0 * delta)
	p.move_and_slide()

	if _elapsed >= WINDUP_TIME and not _struck:
		_struck = true
		_hitbox_on = true
		p.velocity = p.facing_dir * (76.0 if p.combo_step == 2 else 54.0)
		p.apply_squash(0.88, 1.15)
		p.update_sprite_pose(&"attack", _elapsed)
		p.perform_slash_vfx(p.combo_step)
		p.emit_footstep_dust(1.0)
		var kb: float = p.style_data.stats.knockback_force if p.style_data != null else 140.0
		p.hitbox.activate(p.get_attack_damage(p.combo_step), kb)
	elif _elapsed > _hitbox_end and _hitbox_on:
		_hitbox_on = false
		p.hitbox.deactivate()
		p.hide_slash_vfx()
		p.update_sprite_pose(&"attack_follow", _elapsed)

	# Responsive combo buffering & dash-cancel during follow-through
	if _elapsed > _duration * 0.42 and Input.is_action_just_pressed(&"attack"):
		_queued_next = true
	if _elapsed > _hitbox_end and Input.is_action_just_pressed(&"action_secondary"):
		if p.dash_cooldown <= 0.0:
			transition_requested.emit(&"Dash")
			return
	if _elapsed > _hitbox_end:
		if Input.is_action_just_pressed(&"skill_1") and p.skill_caster.try_cast_slot(p, 0):
			transition_requested.emit(&"Idle")
			return
		if Input.is_action_just_pressed(&"skill_2") and p.skill_caster.try_cast_slot(p, 1):
			transition_requested.emit(&"Idle")
			return

	if _elapsed >= _duration:
		if _queued_next:
			exit()
			enter(&"Attack")
			return
		var dir: Vector2 = p.get_move_input()
		if dir.length_squared() > 0.01:
			transition_requested.emit(&"Move")
		else:
			transition_requested.emit(&"Idle")
