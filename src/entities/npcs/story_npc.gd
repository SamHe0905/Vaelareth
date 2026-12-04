class_name StoryNpc
extends Area2D

signal interacted(npc_id: String)

@export var npc_id: String = "npc"
@export var prompt_text: String = "[E] Falar"
@export var sprite_texture: Texture2D = null
@export var flip_horizontal: bool = false

var _player_near: bool = false
var _anim_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	if sprite_texture != null:
		sprite.texture = sprite_texture
	sprite.flip_h = flip_horizontal
	sprite.position = Vector2(0.0, -18.0)
	prompt_label.text = prompt_text
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, UiStyleHelper.COL_GOLD)
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_anim_timer += delta
	var breath: float = sin(_anim_timer * 2.4) * 0.02
	sprite.scale = Vector2(1.0, 1.0 + breath)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		interacted.emit(npc_id)
		get_viewport().set_input_as_handled()


func set_sprite_tex(tex: Texture2D) -> void:
	sprite_texture = tex
	if sprite != null:
		sprite.texture = tex


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
