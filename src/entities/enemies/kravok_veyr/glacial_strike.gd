class_name GlacialStrike
extends Node2D

const RING_TEX: Texture2D = preload("res://src/assets/sprites/telegraph_ring.png")
const SFX_WARN: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

const WARN_DURATION: float = 0.90
const ACTIVE_DURATION: float = 0.22
const RADIUS: float = 26.0

var _elapsed: float = 0.0
var _erupted: bool = false
var _add_mat: CanvasItemMaterial = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: HitboxComponent = $HitboxComponent


func _ready() -> void:
	z_index = 5
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _add_mat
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
		var pulse: float = 0.75 + 0.25 * sin(_elapsed * 24.0)
		sprite.modulate = Color(0.55, 0.92, 1.0, 0.65 * pulse)
		var sc: float = lerpf(1.26, 0.84, prog)
		sprite.scale = Vector2(sc, sc)
		sprite.rotation = _elapsed * 1.8
		queue_redraw()
		if _elapsed >= WARN_DURATION:
			_erupt()
	else:
		queue_redraw()
		if _elapsed >= WARN_DURATION + ACTIVE_DURATION:
			hitbox.deactivate()
			queue_free()


func _draw() -> void:
	if _erupted:
		var fade: float = clampf(1.0 - (_elapsed - WARN_DURATION) / ACTIVE_DURATION, 0.0, 1.0)
		var pillar_w: float = 16.0 * fade + 6.0
		var pillar_h: float = 78.0 * (0.4 + 0.6 * fade)
		draw_rect(
			Rect2(-pillar_w * 0.5, -pillar_h, pillar_w, pillar_h + 6.0),
			Color(0.45, 0.92, 1.0, 0.58 * fade)
		)
		draw_rect(
			Rect2(-pillar_w * 0.22, -pillar_h, pillar_w * 0.44, pillar_h + 4.0),
			Color(1.0, 1.0, 1.0, 0.90 * fade)
		)
		draw_circle(Vector2.ZERO, RADIUS * (1.15 - 0.2 * fade), Color(0.50, 0.95, 1.0, 0.35 * fade))
		return

	var prog: float = clampf(_elapsed / WARN_DURATION, 0.0, 1.0)
	var rim_col: Color = Color(1.0, 0.34, 0.48, 0.55 + 0.42 * prog)
	var ice_col: Color = Color(0.44, 0.94, 1.0, 0.42 + 0.40 * prog)
	draw_circle(Vector2.ZERO, RADIUS * prog, Color(0.95, 0.28, 0.44, 0.24))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, rim_col, 2.2)
	draw_arc(Vector2.ZERO, maxf(2.0, RADIUS * (1.0 - prog * 0.85)), 0.0, TAU, 24, ice_col, 1.5)
	var rot: float = _elapsed * 3.0
	for i: int in range(4):
		var a: float = rot + float(i) * (TAU / 4.0)
		var p1: Vector2 = Vector2(cos(a), sin(a)) * (RADIUS - 5.0)
		var p2: Vector2 = Vector2(cos(a), sin(a)) * (RADIUS + 3.0)
		draw_line(p1, p2, Color(1.0, 0.90, 0.55, 0.90), 1.6)


func _erupt() -> void:
	_erupted = true
	sprite.visible = false
	queue_redraw()
	hitbox.activate(20, 150.0)
	AudioManager.play_sfx_pitched(SFX_HIT, 1.05, 0.06)
	EventBus.camera_shake_requested.emit(3.8, 0.18)
	EventBus.impact_ring_requested.emit(global_position, Color(0.50, 0.94, 1.0, 1.0), 1.55)
	EventBus.hit_burst_requested.emit(global_position, Color(0.62, 0.96, 1.0, 1.0), 18)
