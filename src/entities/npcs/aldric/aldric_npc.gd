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
		if GameManager.VERTICAL_SLICE_MODE:
			GameManager.set_flag("act1_done", true)
			if not EventBus.dialogue_finished.is_connected(_open_demo_end_screen):
				EventBus.dialogue_finished.connect(_open_demo_end_screen, CONNECT_ONE_SHOT)
		elif not GameManager.get_flag("act1_done"):
			GameManager.set_flag("act1_done", true)
			GameManager.unlock_region("dunas_clamor")
			GameManager.unlock_region("selva_lamento")
			GameManager.unlock_region("porto_brasa")
			GameManager.unlock_region("bastiao_quebrado")
			EventBus.objective_updated.emit(
				"Use o Portal Warp [E] ou Mapa Continental para iniciar o Ato II!"
			)
			EventBus.banner_requested.emit(
				"PORTAIS WARP LIBERADOS!",
				"Ato II aberto: Dunas do Clamor, Selva, Porto Brasa e Bastiao.",
				4.0
			)
		lines = [
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Voce repeliu Kravok-Veyr com o eco da Palavra Runica... "
					+ "(O Olho Core dourado de Aldric pulsa em safira intensa.)"
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Sabio... seu olho reagiu as marcas no meu braco! E quando "
					+ "toquei o Muro, vi uma mascara carmesim igual a do dia em que "
					+ "ganhei esta cicatriz no Reator Norte."
				),
			},
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"...Ha segredos da fundacao da Torre que nao posso revelar aqui. "
					+ "Libero os Portais Warp: procure a pesquisadora Vesper nas Dunas "
					+ "e reuna-se a Lorian, Elara e Kora em Porto Brasa."
				),
				"choices": [
					{
						"id": "aldric_press_scar",
						"label": "A fivela na cratera e a mascara provam que voce mentiu!",
						"req_trait": "cicatriz_reator",
						"affinity": {"char": "aldric", "val": -5},
						"xp": 45,
					},
					{
						"id": "aldric_eye_analyze",
						"label": "Seu Olho Core vibra na mesma frequencia do Muro Runico.",
						"req_trait": "mente_analitica",
						"affinity": {"char": "aldric", "val": 10},
						"xp": 50,
					},
					{
						"id": "aldric_accept",
						"label": "Vou encontrar Vesper e descobrir a verdade por conta propria.",
						"affinity": {"char": "aldric", "val": 6},
						"xp": 30,
					},
				],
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
					+ "um Muro de Palavra Runica na mina ao norte desta vila."
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"A energia que sai daquela mina e igual a da explosao do Reator "
					+ "Norte ha doze anos. Vou ate la descobrir o que a Torre esconde."
				),
			},
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Nao deixe o passado cegar sua guarda, rapaz. Salve seus "
					+ "registros no Cristal Core e siga pelos trilhos com cautela."
				),
			},
		]
		EventBus.objective_updated.emit("Avance para a mina ao norte e toque o Muro de Palavra.")
	EventBus.dialogue_requested.emit(lines)


func _open_demo_end_screen() -> void:
	GameManager.change_scene(GameManager.DEMO_END_SCENE, GameManager.GameState.MAIN_MENU)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
