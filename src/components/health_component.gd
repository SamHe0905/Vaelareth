class_name HealthComponent
extends Node

signal health_changed(current: int, max_hp: int)
signal damaged(amount: int, knockback: Vector2)
signal healed(amount: int)
signal died

@export var stats: EntityStats
@export var fallback_max_hp: int = 100
@export var fallback_invuln_duration: float = 0.4

var max_hp: int = 100
var current_hp: int = 100
var invuln_duration: float = 0.4
var is_dead: bool = false
var damage_modifier: Callable = Callable()

var _invuln_timer: float = 0.0


func _ready() -> void:
	_init_from_stats()


func _process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)


func apply_stats(new_stats: EntityStats, preserve_ratio: bool = false) -> void:
	stats = new_stats
	var ratio: float = 1.0
	if preserve_ratio and max_hp > 0:
		ratio = float(current_hp) / float(max_hp)
	_init_from_stats()
	if preserve_ratio:
		current_hp = clampi(int(roundf(float(max_hp) * ratio)), 1, max_hp)
	health_changed.emit(current_hp, max_hp)


func set_current_hp(value: int) -> void:
	current_hp = clampi(value, 0, max_hp)
	is_dead = (current_hp <= 0)
	health_changed.emit(current_hp, max_hp)


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0


func trigger_invulnerability(duration: float = -1.0) -> void:
	var target: float = invuln_duration if duration < 0.0 else duration
	_invuln_timer = maxf(_invuln_timer, target)


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> bool:
	if is_dead or amount <= 0 or _invuln_timer > 0.0:
		return false
	var final_amount: int = amount
	if damage_modifier.is_valid():
		final_amount = maxi(1, int(damage_modifier.call(amount)))
	current_hp = maxi(0, current_hp - final_amount)
	_invuln_timer = invuln_duration
	health_changed.emit(current_hp, max_hp)
	damaged.emit(final_amount, knockback)
	if current_hp <= 0 and not is_dead:
		is_dead = true
		died.emit()
	return true


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	var prev: int = current_hp
	current_hp = mini(max_hp, current_hp + amount)
	if current_hp != prev:
		healed.emit(current_hp - prev)
		health_changed.emit(current_hp, max_hp)


func _init_from_stats() -> void:
	if stats != null:
		max_hp = maxi(1, stats.max_hp)
		invuln_duration = maxf(0.0, stats.invuln_duration)
	else:
		max_hp = maxi(1, fallback_max_hp)
		invuln_duration = maxf(0.0, fallback_invuln_duration)
	current_hp = max_hp
	is_dead = false
	_invuln_timer = 0.0
