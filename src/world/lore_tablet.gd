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
				"Nota #42: Os arquivos da Torre mentem. A Tecnologia de Nucleo "
				+ "nao vem do solo — ela imita a Voz dos dragoes. Ate o reator "
				+ "da Torre foi forjado com um chifre quebrado..."
			),
		},
		{
			"speaker": "Registro de Sir Caldris",
			"portrait": "caldris",
			"text": (
				"No Incidente do Reator Norte, alguem sob uma mascara carmesim "
				+ "partiu o nucleo de proposito. Se um mortal suportar o eco de "
				+ "um Muro Runico, alcancara o Terceiro Despertar."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"O Reator Norte nao foi um acidente?! Preciso chegar ao Muro "
				+ "Runico na mina — agora isso e pessoal."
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
