class_name RuneOrderPillar
extends Area2D

signal pillar_triggered(step_index: int)

const FALLBACK_TEX: Texture2D = preload("res://src/assets/sprites/syllable_shrine_sprite.png")
const PILLAR_TEX_PATH: String = "res://src/assets/sprites/puzzle_pillar_sprite.png"
const SFX_CHIME: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")
const SFX_ERR: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

@export var step_index: int = 0
@export var glyph_label: String = "I"
@export var pillar_color: Color = Color(0.35, 0.94, 1.0, 1.0)

var is_lit: bool = false

var _player_near: bool = false
var _cooldown: float = 0.0
var _time: float = 0.0
var _sprite: Sprite2D
var _glyph_lbl: Label
var _prompt_lbl: Label


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2 | 8
	_build_nodes()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	set_lit(false)


func _process(delta: float) -> void:
	_time += delta
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if _sprite != null and is_lit:
		var glow: float = 1.08 + 0.14 * sin(_time * 5.0)
		_sprite.modulate = Color(
			pillar_color.r * glow, pillar_color.g * glow, pillar_color.b * glow, 1.0
		)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		trigger()
		get_viewport().set_input_as_handled()


func set_lit(lit: bool) -> void:
	is_lit = lit
	if _sprite != null:
		_sprite.modulate = (
			pillar_color.lightened(0.25) if lit else Color(0.62, 0.66, 0.78, 1.0)
		)
	if _glyph_lbl != null:
		_glyph_lbl.add_theme_color_override(
			&"font_color", UiStyleHelper.COL_GOLD if lit else Color(0.84, 0.90, 1.0, 0.92)
		)


func flash_error() -> void:
	is_lit = false
	_cooldown = 0.0
	EventBus.sfx_requested.emit(SFX_ERR, 0.0)
	EventBus.camera_shake_requested.emit(2.4, 0.16)
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -16.0), Color(1.0, 0.28, 0.36, 1.0), 8
	)
	if _sprite != null:
		_sprite.modulate = Color(1.0, 0.30, 0.36, 1.0)
		var tw: Tween = create_tween()
		tw.tween_property(_sprite, "modulate", Color(0.62, 0.66, 0.78, 1.0), 0.35)


func trigger() -> void:
	if _cooldown > 0.0 or is_lit:
		return
	_cooldown = 0.25
	EventBus.sfx_requested.emit(SFX_CHIME, 0.05)
	EventBus.impact_ring_requested.emit(global_position + Vector2(0.0, -16.0), pillar_color, 1.1)
	pillar_triggered.emit(step_index)


func _build_nodes() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: CircleShape2D = CircleShape2D.new()
	sh.radius = 22.0
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	if ResourceLoader.exists(PILLAR_TEX_PATH):
		_sprite.texture = load(PILLAR_TEX_PATH) as Texture2D
	else:
		_sprite.texture = FALLBACK_TEX
	_sprite.position = Vector2(0.0, -18.0)
	add_child(_sprite)

	_glyph_lbl = Label.new()
	_glyph_lbl.text = glyph_label
	_glyph_lbl.position = Vector2(-24.0, -50.0)
	_glyph_lbl.custom_minimum_size = Vector2(48.0, 12.0)
	_glyph_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_glyph_lbl, 7, UiStyleHelper.COL_TEXT, true)
	_glyph_lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_glyph_lbl.add_theme_constant_override(&"outline_size", 2)
	add_child(_glyph_lbl)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "[E / J] Ativar"
	_prompt_lbl.position = Vector2(-36.0, -62.0)
	_prompt_lbl.custom_minimum_size = Vector2(72.0, 12.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.visible = false
	UiStyleHelper.style_label(_prompt_lbl, 6, UiStyleHelper.COL_GOLD)
	_prompt_lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_prompt_lbl.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt_lbl)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		if not is_lit:
			_prompt_lbl.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		_prompt_lbl.visible = false


func _on_area_entered(area: Area2D) -> void:
	if (area.collision_layer & 8) != 0:
		trigger()
