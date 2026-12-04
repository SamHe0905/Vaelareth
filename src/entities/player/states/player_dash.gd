extends State

const DASH_DURATION: float = 0.16
const DASH_COOLDOWN: float = 0.40
const GHOST_INTERVAL: float = 0.042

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
	p.dash_cooldown = p.get_dash_cooldown_duration()
	p.combat_kit.start_perfect_dodge_window()
	p.health_component.trigger_invulnerability(DASH_DURATION + 0.08 + p.get_dash_iframe_bonus())
	if GameManager.progression.has_skill("passo_fantasma") and p.get_parent() != null:
		for node: Node in p.get_parent().get_children():
			if node is FrostWraith:
				var d: float = (node as Node2D).global_position.distance_to(p.global_position)
				if d <= 68.0:
					p.add_energy(10.0)
					break
	p.apply_squash(1.22, 0.80)
	p.update_sprite_pose(&"dash", 0.0)
	p.emit_footstep_dust(1.25)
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
	var t: float = clampf(_elapsed / DASH_DURATION, 0.0, 1.0)
	var spd: float = p.get_dash_speed() * (1.08 - 0.28 * t)
	p.velocity = _dash_dir * spd
	p.move_and_slide()
	if _elapsed >= DASH_DURATION:
		p.apply_squash(1.12, 0.88)
		p.emit_footstep_dust(1.0)
		p.velocity = _dash_dir * (p.get_move_speed() * 0.45)
		if p.get_move_input().length_squared() > 0.01:
			transition_requested.emit(&"Move")
		else:
			transition_requested.emit(&"Idle")
