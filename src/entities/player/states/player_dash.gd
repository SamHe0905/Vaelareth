extends State

const DASH_DURATION: float = 0.16
const DASH_COOLDOWN: float = 0.42
const GHOST_INTERVAL: float = 0.045

var _elapsed: float = 0.0
var _ghost_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.DOWN


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed = 0.0
	_ghost_timer = 0.0
	var inp: Vector2 = p.get_move_input()
	_dash_dir = inp.normalized() if inp.length_squared() > 0.01 else p.facing_dir.normalized()
	p.facing_dir = _dash_dir
	p.dash_cooldown = DASH_COOLDOWN
	p.health_component.trigger_invulnerability(DASH_DURATION + 0.07)
	p.update_sprite_pose(&"dash", 0.0)
	p.play_dash_sfx()
	p.spawn_dash_ghost()


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed += delta
	_ghost_timer += delta
	if _ghost_timer >= GHOST_INTERVAL:
		_ghost_timer = 0.0
		p.spawn_dash_ghost()
	p.velocity = _dash_dir * p.get_dash_speed()
	p.move_and_slide()
	if _elapsed >= DASH_DURATION:
		p.velocity = Vector2.ZERO
		if p.get_move_input().length_squared() > 0.01:
			transition_requested.emit(&"Move")
		else:
			transition_requested.emit(&"Idle")
