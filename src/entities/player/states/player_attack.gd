extends State

const ATTACK_DURATION: float = 0.20
const HITBOX_START: float = 0.03
const HITBOX_END: float = 0.14

var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _queued_next: bool = false


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed = 0.0
	_hitbox_on = false
	_queued_next = false

	var move_dir: Vector2 = p.get_move_input()
	if move_dir.length_squared() > 0.01:
		p.facing_dir = move_dir.normalized()

	p.velocity = p.facing_dir * 42.0
	p.update_sprite_frame(4)
	p.perform_slash_vfx(p.combo_step)


func exit() -> void:
	var p: Player = actor as Player
	if p == null:
		return
	p.hitbox.deactivate()
	p.hide_slash_vfx()
	p.combo_step = (p.combo_step + 1) % 3
	p.combo_window_timer = 0.45


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed += delta
	p.velocity = p.velocity.move_toward(Vector2.ZERO, 280.0 * delta)
	p.move_and_slide()

	if _elapsed >= HITBOX_START and _elapsed <= HITBOX_END and not _hitbox_on:
		_hitbox_on = true
		var kb: float = p.style_data.stats.knockback_force if p.style_data != null else 140.0
		p.hitbox.activate(p.get_attack_damage(p.combo_step), kb)
	elif _elapsed > HITBOX_END and _hitbox_on:
		_hitbox_on = false
		p.hitbox.deactivate()
		p.hide_slash_vfx()

	if _elapsed > 0.10 and Input.is_action_just_pressed(&"attack"):
		_queued_next = true

	if _elapsed >= ATTACK_DURATION:
		if _queued_next:
			exit()
			enter(&"Attack")
			return
		var dir: Vector2 = p.get_move_input()
		if dir.length_squared() > 0.01:
			transition_requested.emit(&"Move")
		else:
			transition_requested.emit(&"Idle")
