class_name HealingElixirPickup
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/elixir_sprite.png")
const SFX_HEAL: AudioStream = preload("res://src/assets/sfx/sfx_heal.wav")

@export var heal_amount: int = 35

var _time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.position = Vector2(0.0, -8.0)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = -8.0 + sin(_time * 3.8) * 2.0


func _on_body_entered(body: Node2D) -> void:
	if not (body is Player):
		return
	var p: Player = body as Player
	if p.health_component.current_hp >= p.health_component.max_hp:
		return
	p.health_component.heal(heal_amount)
	EventBus.sfx_requested.emit(SFX_HEAL, 0.04)
	EventBus.hit_burst_requested.emit(global_position, Color(0.42, 0.96, 0.62, 1.0), 10)
	queue_free()
