class_name StalkerSlashState
extends State

const SFX_WINDUP: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_SLASH: AudioStream = preload("res://src/assets/sfx/sfx_attack_1.wav")
const WINDUP_DUR: float = 0.34
const LUNGE_DUR: float = 0.16
const RECOVER_DUR: float = 0.32

var _phase: int = 0
var _timer: float = 0.0
var _aim_dir: Vector2 = Vector2.DOWN


func enter(_prev_state: StringName) -> void:
	_phase = 0
	_timer = 0.0
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.velocity = Vector2.ZERO
	var pl: Node2D = e.find_player()
	if pl != null:
		var d: Vector2 = pl.global_position - e.global_position
		_aim_dir = d.normalized() if d.length_squared() > 0.01 else Vector2.DOWN
	if e.sprite != null and absf(_aim_dir.x) > 0.05:
		e.sprite.flip_h = _aim_dir.x < 0.0
	AudioManager.play_sfx_pitched(SFX_WINDUP, 1.45, 0.05)


func exit() -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null:
		e.hitbox.deactivate()
		if e.telegraph_overlay != null:
			e.telegraph_overlay.clear_telegraph()


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"Rush")
		return
	_timer += delta
	if _phase == 0:
		e.velocity = Vector2.ZERO
		if e.telegraph_overlay != null:
			e.telegraph_overlay.set_telegraph(_aim_dir, _timer / WINDUP_DUR, false)
		if _timer >= WINDUP_DUR:
			_phase = 1
			_timer = 0.0
			if e.telegraph_overlay != null:
				e.telegraph_overlay.clear_telegraph()
			e.hitbox.activate(e.get_effective_damage(), 145.0)
			AudioManager.play_sfx_pitched(SFX_SLASH, 1.15, 0.06)
	elif _phase == 1:
		e.velocity = _aim_dir * 225.0
		e.move_and_slide()
		if _timer >= LUNGE_DUR:
			_phase = 2
			_timer = 0.0
			e.hitbox.deactivate()
	else:
		e.velocity = e.velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		e.move_and_slide()
		if _timer >= RECOVER_DUR:
			transition_requested.emit(&"Rush")
