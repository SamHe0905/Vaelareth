class_name HurtboxComponent
extends Area2D

signal hit_received(hitbox: HitboxComponent, knockback: Vector2)

@export var health_component: HealthComponent

var parry_interceptor: Callable = Callable()


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if not (area is HitboxComponent):
		return
	var hitbox: HitboxComponent = area as HitboxComponent
	if parry_interceptor.is_valid():
		var parried: bool = bool(parry_interceptor.call(hitbox))
		if parried:
			return
	if not hitbox.register_hit(self):
		return
	var diff: Vector2 = global_position - hitbox.global_position
	var direction: Vector2 = diff.normalized() if diff.length_squared() > 0.001 else Vector2.DOWN
	var knockback: Vector2 = direction * hitbox.knockback_force
	if health_component != null:
		var applied: bool = health_component.take_damage(hitbox.damage, knockback)
		if applied:
			hit_received.emit(hitbox, knockback)
	else:
		hit_received.emit(hitbox, knockback)
