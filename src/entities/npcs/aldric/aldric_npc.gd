class_name AldricNpc
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")

var _player_near: bool = false
var _anim_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.hframes = 1
	sprite.position = Vector2(0.0, -18.0)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, UiStyleHelper.COL_GOLD)
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_anim_timer += delta
	var breath: float = sin(_anim_timer * 2.2) * 0.02
	sprite.scale = Vector2(1.0, 1.0 + breath)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_trigger_dialogue()
		get_viewport().set_input_as_handled()


func _trigger_dialogue() -> void:
	var lines: Array[Dictionary] = []
	if GameManager.dragon_repelled:
		lines = [
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Voce repeliu Kravok-Veyr com o eco da Palavra Runica! "
					+ "Ha quase mil anos a Torre nao via essa ressonancia."
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"As marcas no meu braco reagiram ao Muro na mina... "
					+ "e meu Nucleo de Forca entrou em sobrecarga."
				),
			},
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Autorizo seu acesso aos Portais Warp. Siga para Dunas do Clamor "
					+ "e Selva do Lamento — o Terceiro Despertar comecou."
				),
			},
		]
	elif GameManager.rune_word_learned:
		lines = [
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Cuidado, Kaelen! Kravok-Veyr ainda ronda a mina. "
					+ "Use o 3o Despertar [L/Q] para quebrar sua barreira!"
				),
			},
		]
	else:
		lines = [
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Batedor Kaelen. Os mineradores de Geada Rubra desenterraram "
					+ "um Muro de Palavra Runica ao norte desta vila."
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Os espectros glaciais bloquearam os trilhos da mina. "
					+ "Vou abrir caminho e inspecionar o Muro."
				),
			},
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Se a Ordem do Eclipse ou os tumulos draconicos despertarem, "
					+ "salve seus registros no Cristal Core antes de avancar."
				),
			},
		]
		EventBus.objective_updated.emit("Avance para a mina ao norte e toque o Muro de Palavra.")
	EventBus.dialogue_requested.emit(lines)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
