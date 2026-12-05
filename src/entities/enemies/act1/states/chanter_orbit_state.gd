class_name ChanterOrbitState
extends State

const FLEE_DIST: float = 78.0
const BUFF_RANGE: float = 220.0

var _buff_cd: float = 0.6


func enter(_prev_state: StringName) -> void:
	_buff_cd = 0.6


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		e.velocity = Vector2.ZERO
		e.move_and_slide()
		return
	var pl: Node2D = e.find_player()
	if pl == null:
		e.velocity = Vector2.ZERO
		e.move_and_slide()
		return
	var diff: Vector2 = pl.global_position - e.global_position
	var dist: float = diff.length()
	if dist > e.aggro_radius * 1.45:
		e.velocity = Vector2.ZERO
		e.move_and_slide()
		return
	if e.sprite != null and absf(diff.x) > 4.0:
		e.sprite.flip_h = diff.x < 0.0
	if dist < FLEE_DIST:
		transition_requested.emit(&"Flee")
		return
	_buff_cd = maxf(0.0, _buff_cd - delta)
	if _buff_cd <= 0.0 and _has_unbuffed_ally(e):
		transition_requested.emit(&"ChantBuff")
		return
	var perp: Vector2 = Vector2(-diff.y, diff.x).normalized()
	if dist > 155.0:
		e.velocity = (diff / maxf(1.0, dist)) * e.get_effective_speed() * 0.65
	else:
		e.velocity = perp * e.get_effective_speed() * 0.55
	e.move_and_slide()


func _has_unbuffed_ally(e: Act1EnemyBase) -> bool:
	var parent: Node = e.get_parent()
	if parent == null:
		return false
	for child: Node in parent.get_children():
		if child == e or not (child is Act1EnemyBase):
			continue
		var ally: Act1EnemyBase = child as Act1EnemyBase
		if ally.health_component == null or ally.health_component.is_dead:
			continue
		if ally.global_position.distance_to(e.global_position) <= BUFF_RANGE:
			if ally.buff_timer <= 1.2:
				return true
	return false
