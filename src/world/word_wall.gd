class_name WordWall
extends Area2D

signal wall_awakened

const HALO_TEX: Texture2D = preload("res://src/assets/sprites/glow_halo.png")
const SFX_WORD_WALL: AudioStream = preload("res://src/assets/sfx/sfx_word_wall.wav")

var _player_near: bool = false
var _player_ref: Player = null
var _activated: bool = false
var _time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	# The carved Draconic Word Wall archway is painted directly into geada_rubra_map.png;
	# use the Sprite2D here as a soft runic glow overlay over the archway!
	sprite.texture = HALO_TEX
	sprite.hframes = 1
	sprite.position = Vector2(0.0, -14.0)
	sprite.scale = Vector2(1.6, 1.4)
	_activated = GameManager.rune_word_learned
	sprite.modulate = (
		Color(1.0, 0.88, 0.36, 0.55) if _activated else Color(0.35, 0.88, 1.0, 0.35)
	)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, UiStyleHelper.COL_GOLD)
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	var pulse: float = 1.45 + 0.22 * sin(_time * 3.4)
	sprite.scale = Vector2(pulse, pulse * 0.9)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or _activated:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_awaken_wall()
		get_viewport().set_input_as_handled()


func _awaken_wall() -> void:
	_activated = true
	sprite.modulate = Color(1.0, 0.88, 0.36, 0.62)
	prompt_label.visible = false
	AudioManager.duck_music_for_voice(-5.5, 0.9)
	EventBus.sfx_requested.emit(SFX_WORD_WALL, 0.0)
	EventBus.camera_shake_requested.emit(4.5, 0.5)
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -10.0), Color(0.45, 0.96, 1.0), 22
	)
	if _player_ref != null:
		_player_ref.add_energy(100.0)
	EventBus.rune_word_learned.emit(
		"VAEL-KHOR (ECO DO DESPERTAR)",
		"Runas gravadas no braco de Kaelen! Pressione [L / Q] para o 3o Despertar."
	)
	wall_awakened.emit()


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not _activated:
		_player_near = true
		_player_ref = body as Player
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player_ref:
		_player_near = false
		_player_ref = null
		prompt_label.visible = false
