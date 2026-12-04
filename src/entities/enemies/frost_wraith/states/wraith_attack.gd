extends State

const SFX_WARN: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_SWING: AudioStream = preload("res://src/assets/sfx/sfx_attack_2.wav")

var _windup: float = 0.38
var _strike_dur: float = 0.16
var _recover_dur: float = 0.26
var _elapsed: float = 0.0
var _phase: int = 0
var _lunge_dir: Vector2 = Vector2.DOWN
var _is_aoe: bool = false


func enter(_prev_state: StringName) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	_elapsed = 0.0
	_phase = 0
	_is_aoe = (
		w.archetype == FrostWraith.Archetype.HEAVY_SLAMMER
		or w.archetype == FrostWraith.Archetype.ELITE_CAPTAIN
	)
	_windup = 0.48 if _is_aoe else 0.36
	w.hitbox.deactivate()

	var player: Node2D = w.find_player()
	if player != null:
		var diff: Vector2 = player.global_position - w.global_position
		_lunge_dir = diff.normalized() if diff.length_squared() > 0.01 else Vector2.DOWN
		w.sprite.flip_h = (_lunge_dir.x < 0.0)
	w.velocity = -_lunge_dir * 20.0
	w.apply_squash(1.16, 0.84)
	AudioManager.play_sfx_pitched(SFX_WARN, 1.45 if not _is_aoe else 0.82, 0.03)
	if w.telegraph_overlay != null:
		w.telegraph_overlay.set_telegraph(_lunge_dir, 0.05, _is_aoe)


func exit() -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	w.hitbox.deactivate()
	w.clear_telegraph()
	w.attack_cooldown = 1.15 if _is_aoe else 0.85


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		w.velocity = Vector2.ZERO
		return
	if w.stagger_timer > 0.0:
		w.hitbox.deactivate()
		w.clear_telegraph()
		transition_requested.emit(&"Chase")
		return

	_elapsed += delta
	if _phase == 0:
		w.velocity = w.velocity.move_toward(Vector2.ZERO, 220.0 * delta)
		w.move_and_slide()
		if w.telegraph_overlay != null:
			w.telegraph_overlay.set_telegraph(_lunge_dir, _elapsed / _windup, _is_aoe)
		if _elapsed >= _windup:
			_start_strike(w)
	elif _phase == 1:
		w.velocity = w.velocity.move_toward(Vector2.ZERO, 260.0 * delta)
		w.move_and_slide()
		if _elapsed >= _windup + _strike_dur:
			_phase = 2
			w.hitbox.deactivate()
			w.apply_squash(1.06, 0.94)
	else:
		w.velocity = w.velocity.move_toward(Vector2.ZERO, 320.0 * delta)
		w.move_and_slide()
		if _elapsed >= _windup + _strike_dur + _recover_dur:
			transition_requested.emit(&"Chase")


func _start_strike(w: FrostWraith) -> void:
	_phase = 1
	w.clear_telegraph()
	var lunge_spd: float = 138.0 if _is_aoe else 192.0
	w.velocity = _lunge_dir * lunge_spd
	w.apply_squash(0.84, 1.18)
	w.hitbox.activate(w.get_attack_damage(), 145.0 if _is_aoe else 120.0)
	AudioManager.play_sfx_pitched(SFX_SWING, 0.72 if _is_aoe else 1.12, 0.04)
	EventBus.impact_ring_requested.emit(
		w.global_position + _lunge_dir * 10.0,
		Color(1.0, 0.36, 0.40, 1.0),
		1.45 if _is_aoe else 0.95
	)
