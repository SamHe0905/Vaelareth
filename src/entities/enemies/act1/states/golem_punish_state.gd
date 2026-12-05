class_name GolemPunishState
extends State

const PUNISH_DUR: float = 1.25

var _timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.0
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.is_punishable = true
	e.velocity = Vector2.ZERO
	if e.sprite != null:
		e.sprite.scale = Vector2(1.14, 0.84)
		e.sprite.modulate = Color(1.0, 0.92, 0.58, 1.0)
	EventBus.damage_number_requested.emit(
		e.global_position + Vector2(0.0, -34.0), "EXPOSTO!", Color(1.0, 0.88, 0.34, 1.0), false
	)


func exit() -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.is_punishable = false
	if e.sprite != null:
		e.sprite.scale = Vector2.ONE
		if e.stagger_timer <= 0.0:
			e.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.velocity = Vector2.ZERO
	e.move_and_slide()
	_timer += delta
	if _timer >= PUNISH_DUR:
		transition_requested.emit(&"March")
