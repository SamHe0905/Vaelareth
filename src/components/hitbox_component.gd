class_name HitboxComponent
extends Area2D

signal hit_confirmed(hurtbox: Area2D)

@export var damage: int = 10
@export var knockback_force: float = 120.0
@export var one_shot_per_activation: bool = true

var _hit_targets: Dictionary[int, bool] = {}


func _ready() -> void:
	monitoring = false
	monitorable = true


func activate(override_damage: int = -1, override_kb: float = -1.0) -> void:
	if override_damage >= 0:
		damage = override_damage
	if override_kb >= 0.0:
		knockback_force = override_kb
	_hit_targets.clear()
	set_deferred(&"monitorable", true)
	for child: Node in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred(&"disabled", false)


func deactivate() -> void:
	_hit_targets.clear()
	set_deferred(&"monitorable", false)
	for child: Node in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred(&"disabled", true)


func register_hit(hurtbox: Area2D) -> bool:
	var target_id: int = hurtbox.get_instance_id()
	if one_shot_per_activation and _hit_targets.has(target_id):
		return false
	_hit_targets[target_id] = true
	hit_confirmed.emit(hurtbox)
	return true
