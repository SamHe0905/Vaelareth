class_name CheckpointCrystal
extends Area2D

signal save_triggered

const TEX: Texture2D = preload("res://src/assets/sprites/checkpoint_sprite.png")
const SFX_SAVE: AudioStream = preload("res://src/assets/sfx/sfx_save.wav")

var _player_near: bool = false
var _player_ref: Player = null
var _time: float = 0.0
var _lit_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.hframes = 1
	sprite.position = Vector2(0.0, -16.0)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, Color(0.45, 0.94, 1.0, 1.0))
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	if _lit_timer > 0.0:
		_lit_timer = maxf(0.0, _lit_timer - delta)
		sprite.modulate = Color(1.25, 1.18, 0.85, 1.0)
	else:
		var glow: float = 0.96 + 0.08 * sin(_time * 3.0)
		sprite.modulate = Color(glow, glow, 1.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_activate_checkpoint()
		get_viewport().set_input_as_handled()


func _activate_checkpoint() -> void:
	_lit_timer = 1.6
	EventBus.sfx_requested.emit(SFX_SAVE, 0.0)
	if _player_ref != null:
		_player_ref.health_component.heal(_player_ref.health_component.max_hp)
	GameManager.progression.refill_flask()
	save_triggered.emit()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_near = true
		_player_ref = body as Player
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player_ref:
		_player_near = false
		_player_ref = null
		prompt_label.visible = false
