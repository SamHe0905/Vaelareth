class_name FrostBolt
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/frost_bolt.png")

var direction: Vector2 = Vector2.DOWN
var speed: float = 115.0
var lifetime: float = 3.2

@onready var hitbox: HitboxComponent = $HitboxComponent


func _ready() -> void:
	var spr: Sprite2D = $Sprite2D
	spr.texture = TEX
	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.damage = 16
	hitbox.knockback_force = 120.0
	hitbox.hit_confirmed.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit(_target: Area2D) -> void:
	queue_free()
