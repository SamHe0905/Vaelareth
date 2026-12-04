class_name FloorPressurePlate
extends Area2D

signal plate_activated(plate_id: int)

const PLATE_TEX_PATH: String = "res://src/assets/sprites/puzzle_plate_sprite.png"
const SFX_LOCK: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

@export var plate_id: int = 0

var is_pressed: bool = false

var _sprite: Sprite2D
var _fallback_rect: ColorRect


func _ready() -> void:
	z_index = -2
	collision_layer = 0
	collision_mask = 1
	_build_visuals()
	body_entered.connect(_on_body_entered)


func set_pressed_state(pressed: bool, silent: bool = false) -> void:
	if is_pressed == pressed:
		return
	is_pressed = pressed
	_refresh_color()
	if pressed and not silent:
		EventBus.sfx_requested.emit(SFX_LOCK, 0.04)
		EventBus.impact_ring_requested.emit(global_position, Color(0.42, 0.98, 0.72, 1.0), 1.2)
		plate_activated.emit(plate_id)


func _refresh_color() -> void:
	var col: Color = Color(0.45, 1.0, 0.72, 1.0) if is_pressed else Color(0.70, 0.80, 0.95, 0.92)
	if _sprite != null:
		_sprite.modulate = col
	if _fallback_rect != null:
		_fallback_rect.color = col


func _build_visuals() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: CircleShape2D = CircleShape2D.new()
	sh.radius = 15.0
	cs.shape = sh
	add_child(cs)

	if ResourceLoader.exists(PLATE_TEX_PATH):
		_sprite = Sprite2D.new()
		_sprite.texture = load(PLATE_TEX_PATH) as Texture2D
		add_child(_sprite)
	else:
		_fallback_rect = ColorRect.new()
		_fallback_rect.position = Vector2(-14.0, -14.0)
		_fallback_rect.size = Vector2(28.0, 28.0)
		_fallback_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fallback_rect)
	_refresh_color()


func _on_body_entered(body: Node2D) -> void:
	if is_pressed:
		return
	if body is PushRuneBlock:
		var blk: PushRuneBlock = body as PushRuneBlock
		if not blk.is_locked:
			blk.lock_to_position(global_position)
			set_pressed_state(true, false)
