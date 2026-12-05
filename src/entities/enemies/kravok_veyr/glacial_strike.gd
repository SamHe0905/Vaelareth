class_name GlacialStrike
extends Node2D

const RING_TEX: Texture2D = preload("res://src/assets/sprites/telegraph_ring.png")
const SFX_WARN: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

const WARN_DURATION: float = 0.90
const ACTIVE_DURATION: float = 0.16
const RADIUS: float = 24.0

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
	AudioManager.play_sfx_pitched(SFX_WARN, 1.42, 0.05)


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_elapsed += delta
	if not _erupted:
		var prog: float = clampf(_elapsed / WARN_DURATION, 0.0, 1.0)
		var pulse: float = 0.7 + 0.3 * sin(_elapsed * 22.0)
		sprite.modulate = Color(1.0, 0.35 + pulse * 0.4, 0.55, 0.85)
		var sc: float = lerpf(1.22, 0.86, prog)
		sprite.scale = Vector2(sc, sc)
		queue_redraw()
		if _elapsed >= WARN_DURATION:
			_erupt()
	elif _elapsed >= WARN_DURATION + ACTIVE_DURATION:
		hitbox.deactivate()
		queue_free()


func _draw() -> void:
	if _erupted:
		return
	var prog: float = clampf(_elapsed / WARN_DURATION, 0.0, 1.0)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Color(1.0, 0.30, 0.42, 0.90), 1.8)
	draw_circle(Vector2.ZERO, RADIUS * prog, Color(1.0, 0.25, 0.38, 0.28))


func _erupt() -> void:
	_erupted = true
	sprite.visible = false
	queue_redraw()
	hitbox.activate(20, 150.0)
	AudioManager.play_sfx_pitched(SFX_HIT, 1.05, 0.06)
	EventBus.camera_shake_requested.emit(3.5, 0.16)
	EventBus.impact_ring_requested.emit(global_position, Color(0.50, 0.92, 1.0, 1.0), 1.4)
	EventBus.hit_burst_requested.emit(global_position, Color(0.55, 0.94, 1.0, 1.0), 16)
