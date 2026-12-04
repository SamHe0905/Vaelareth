class_name CoreShardPickup
extends Area2D

const SHEET: Texture2D = preload("res://src/assets/sprites/core_shard.png")
const SFX_PICKUP: AudioStream = preload("res://src/assets/sfx/sfx_pickup.wav")

@export var score_value: int = 10
@export var energy_value: float = 20.0

var _time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = SHEET
	sprite.hframes = 4
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	sprite.frame = int(_time * 6.0) % 4
	sprite.position.y = sin(_time * 4.0) * 2.0


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	EventBus.sfx_requested.emit(SFX_PICKUP, 0.06)
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var core_mult: float = maxf(0.5, 1.0 + float(mods.get("core_pct", 0.0)))
	var val: int = maxi(1, int(roundf(float(score_value) * core_mult)))
	EventBus.score_changed.emit(GameManager.score + val)
	if body is Player:
		(body as Player).add_energy(energy_value)
	queue_free()
