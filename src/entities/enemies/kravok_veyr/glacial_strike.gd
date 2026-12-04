class_name GlacialStrike
extends Node2D

const RING_TEX: Texture2D = preload("res://src/assets/sprites/telegraph_ring.png")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")

const WARN_DURATION: float = 0.85
const ACTIVE_DURATION: float = 0.16

var _elapsed: float = 0.0
var _erupted: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: HitboxComponent = $HitboxComponent


func _ready() -> void:
	z_index = 2
	sprite.texture = RING_TEX
	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.damage = 20
	hitbox.knockback_force = 150.0
	hitbox.deactivate()


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_elapsed += delta
	if not _erupted:
		var pulse: float = 0.7 + 0.3 * sin(_elapsed * 22.0)
		sprite.modulate = Color(1.0, 0.35 + pulse * 0.4, 0.55, 0.85)
		var sc: float = lerpf(1.25, 0.85, clampf(_elapsed / WARN_DURATION, 0.0, 1.0))
		sprite.scale = Vector2(sc, sc)
		if _elapsed >= WARN_DURATION:
			_erupt()
	elif _elapsed >= WARN_DURATION + ACTIVE_DURATION:
		hitbox.deactivate()
		queue_free()


func _erupt() -> void:
	_erupted = true
	sprite.visible = false
	hitbox.activate(20, 150.0)
	EventBus.sfx_requested.emit(SFX_HIT, -0.15)
	EventBus.camera_shake_requested.emit(3.5, 0.16)
	EventBus.hit_burst_requested.emit(global_position, Color(0.55, 0.94, 1.0, 1.0), 16)
