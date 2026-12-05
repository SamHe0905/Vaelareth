class_name ChanterBuffState
extends State

const SFX_CHANT: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")
const CAST_DUR: float = 0.56
const BUFF_RADIUS: float = 220.0

var _timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.0
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null:
		e.velocity = Vector2.ZERO
	AudioManager.play_sfx_pitched(SFX_CHANT, 1.35, 0.04)


func exit() -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null and e.telegraph_overlay != null:
		e.telegraph_overlay.clear_telegraph()


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"Orbit")
		return
	e.velocity = Vector2.ZERO
	e.move_and_slide()
	_timer += delta
	var prog: float = clampf(_timer / CAST_DUR, 0.0, 1.0)
	if e.telegraph_overlay != null:
		e.telegraph_overlay.set_telegraph(
			Vector2.DOWN, prog, true, 42.0, Color(0.84, 0.44, 1.0, 1.0)
		)
	if _timer >= CAST_DUR:
		_apply_buff_to_allies(e)
		transition_requested.emit(&"Orbit")


func _apply_buff_to_allies(e: Act1EnemyBase) -> void:
	if e.telegraph_overlay != null:
		e.telegraph_overlay.clear_telegraph()
	EventBus.impact_ring_requested.emit(
		e.global_position + Vector2(0.0, -10.0), Color(0.88, 0.50, 1.0, 1.0), 1.6
	)
	var parent: Node = e.get_parent()
	if parent == null:
		return
	var buffed: int = 0
	for child: Node in parent.get_children():
		if child == e or not (child is Act1EnemyBase):
			continue
		var ally: Act1EnemyBase = child as Act1EnemyBase
		if ally.health_component == null or ally.health_component.is_dead:
			continue
		if ally.global_position.distance_to(e.global_position) <= BUFF_RADIUS:
			ally.apply_support_buff(6.5, 14)
			buffed += 1
	if buffed > 0:
		EventBus.damage_number_requested.emit(
			e.global_position + Vector2(0.0, -32.0), "BENCAO!", Color(0.92, 0.68, 1.0, 1.0), false
		)
