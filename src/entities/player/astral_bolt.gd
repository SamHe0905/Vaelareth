class_name AstralBolt
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/astral_bolt.png")

var direction: Vector2 = Vector2.RIGHT
var speed: float = 210.0
var lifetime: float = 0.72
var bolt_damage: int = 16
var bolt_color: Color = Color(0.62, 0.85, 1.0, 1.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: HitboxComponent = $HitboxComponent


func _ready() -> void:
	sprite.texture = TEX
	sprite.modulate = bolt_color
	rotation = direction.angle()
	hitbox.collision_layer = 8
	hitbox.collision_mask = 0
	hitbox.damage = bolt_damage
	hitbox.knockback_force = 95.0
	hitbox.hit_confirmed.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit(_target: Area2D) -> void:
	EventBus.hit_burst_requested.emit(global_position, bolt_color, 8)
	queue_free()
