class_name TimedRelayCrystal
extends Area2D

signal relay_state_changed(relay_id: int, active: bool)

const FALLBACK_TEX: Texture2D = preload("res://src/assets/sprites/checkpoint_sprite.png")
const RELAY_TEX_PATH: String = "res://src/assets/sprites/puzzle_relay_sprite.png"
const SFX_CHARGE: AudioStream = preload("res://src/assets/sfx/sfx_pickup.wav")

@export var relay_id: int = 0
@export var charge_duration: float = 7.5
@export var active_color: Color = Color(0.32, 0.98, 0.88, 1.0)

var is_active: bool = false
var is_locked: bool = false

var _timer: float = 0.0
var _player_near: bool = false
var _hit_cd: float = 0.0
var _sprite: Sprite2D
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _prompt_lbl: Label


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2 | 8
	_build_nodes()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	_refresh_visuals()


func _process(delta: float) -> void:
	if _hit_cd > 0.0:
		_hit_cd = maxf(0.0, _hit_cd - delta)
	if is_active and not is_locked:
		_timer = maxf(0.0, _timer - delta)
		if _bar_fill != null:
			var ratio: float = _timer / maxf(0.1, charge_duration)
			_bar_fill.size.x = roundf(22.0 * ratio)
		if _timer <= 0.0:
			is_active = false
			_refresh_visuals()
			relay_state_changed.emit(relay_id, false)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		charge()
		get_viewport().set_input_as_handled()


func charge() -> void:
	if is_locked or _hit_cd > 0.0:
		return
	_hit_cd = 0.22
	var was_active: bool = is_active
	is_active = true
	_timer = charge_duration
	_refresh_visuals()
	EventBus.sfx_requested.emit(SFX_CHARGE, 0.06)
	EventBus.impact_ring_requested.emit(global_position + Vector2(0.0, -14.0), active_color, 1.05)
	if not was_active:
		relay_state_changed.emit(relay_id, true)


func lock_solved() -> void:
	is_locked = true
	is_active = true
	_timer = charge_duration
	_refresh_visuals()


func _refresh_visuals() -> void:
	if _sprite != null:
		if is_locked:
			_sprite.modulate = Color(1.0, 0.92, 0.44, 1.0)
		elif is_active:
			_sprite.modulate = active_color.lightened(0.25)
		else:
			_sprite.modulate = Color(0.54, 0.60, 0.74, 1.0)
	if _bar_bg != null:
		_bar_bg.visible = is_active and not is_locked
	if _prompt_lbl != null and is_locked:
		_prompt_lbl.visible = false


func _build_nodes() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: CircleShape2D = CircleShape2D.new()
	sh.radius = 22.0
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	if ResourceLoader.exists(RELAY_TEX_PATH):
		_sprite.texture = load(RELAY_TEX_PATH) as Texture2D
	else:
		_sprite.texture = FALLBACK_TEX
	_sprite.position = Vector2(0.0, -16.0)
	add_child(_sprite)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.05, 0.07, 0.14, 0.92)
	_bar_bg.position = Vector2(-12.0, -42.0)
	_bar_bg.size = Vector2(24.0, 4.0)
	_bar_bg.visible = false
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = active_color
	_bar_fill.position = Vector2(1.0, 1.0)
	_bar_fill.size = Vector2(22.0, 2.0)
	_bar_bg.add_child(_bar_fill)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "[E / J] Carregar"
	_prompt_lbl.position = Vector2(-38.0, -54.0)
	_prompt_lbl.custom_minimum_size = Vector2(76.0, 12.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.visible = false
	UiStyleHelper.style_label(_prompt_lbl, 6, active_color)
	_prompt_lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_prompt_lbl.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt_lbl)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player") and not is_locked:
		_player_near = true
		_prompt_lbl.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		_prompt_lbl.visible = false


func _on_area_entered(area: Area2D) -> void:
	if (area.collision_layer & 8) != 0:
		charge()
