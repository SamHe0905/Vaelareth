class_name LoreTablet
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/bm3_rune.png")

var _player_near: bool = false
var _time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.position = Vector2(0.0, -14.0)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, Color(0.55, 0.92, 1.0, 1.0))
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = -14.0 + sin(_time * 3.2) * 2.0


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_open_lore()
		get_viewport().set_input_as_handled()


func _open_lore() -> void:
	var lines: Array[Dictionary] = [
		{
			"speaker": "Registro de Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Nota de Campo #42: Os circuitos da Concordia de Ferro jamais "
				+ "foram mera engenharia mineral — eles imitam a Voz dos dragoes."
			),
		},
		{
			"speaker": "Registro de Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Se um mortal suportar o eco de um Muro Runico sobre seu Nucleo, "
				+ "atingira uma frequencia alem da 5a Forca: o Terceiro Despertar."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Entao era isto que Sir Caldris pesquisava antes de desaparecer... "
				+ "e o Muro esta logo adiante nesta mina."
			),
		},
	]
	EventBus.dialogue_requested.emit(lines)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
