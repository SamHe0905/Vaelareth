class_name ForgeAnvil
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/forge_anvil_sprite.png")
const SFX_FORGE: AudioStream = preload("res://src/assets/sfx/sfx_forge.wav")

var _player_near: bool = false
var _time: float = 0.0
var _awaiting_choice: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.position = Vector2(0.0, -18.0)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, UiStyleHelper.COL_GOLD)
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	EventBus.dialogue_choice_selected.connect(_on_choice_selected)


func _process(delta: float) -> void:
	_time += delta
	var glow: float = 0.96 + 0.08 * sin(_time * 3.5)
	sprite.modulate = Color(1.0, glow, glow, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_open_forge_dialogue()
		get_viewport().set_input_as_handled()


func _open_forge_dialogue() -> void:
	var cur: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var nxt: Dictionary = CampaignRegistry.get_next_weapon_tier(GameManager.weapon_tier)
	if nxt.is_empty():
		var max_lines: Array[Dictionary] = [
			{
				"speaker": "Forja de Nucleo",
				"portrait": "kaelen",
				"text": (
					"Sua arma ja alcancou o apice da Concordia: %s (%s). "
					+ "Nenhuma liga mortal supera esta lamina."
				) % [str(cur.get("name", "Archridium")), str(cur.get("desc", ""))],
			},
		]
		EventBus.dialogue_requested.emit(max_lines)
		return

	var req_flag: String = str(nxt.get("req_flag", ""))
	if not req_flag.is_empty() and not GameManager.get_flag(req_flag):
		var locked_lines: Array[Dictionary] = [
			{
				"speaker": "Forja de Nucleo",
				"portrait": "kaelen",
				"text": (
					"Liga atual: %s. A proxima forja (%s) exige o poder "
					+ "despertado nos Atos avancados da campanha."
				) % [str(cur.get("name", "Osmium")), str(nxt.get("name", ""))],
			},
		]
		EventBus.dialogue_requested.emit(locked_lines)
		return

	var base_cost: int = int(nxt.get("cost", 120))
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var cost: int = maxi(
		1, int(roundf(float(base_cost) * (1.0 + float(mods.get("forge_cost_pct", 0.0)))))
	)
	var nxt_name: String = str(nxt.get("name", ""))
	var nxt_desc: String = str(nxt.get("desc", ""))
	var can_afford: bool = GameManager.score >= cost
	_awaiting_choice = true
	var upgrade_lbl: String = (
		"Forjar %s (-%d Fragmentos Core)" % [nxt_name, cost]
		if can_afford
		else "Forjar %s (Precisa %d Core — voce tem %d)" % [nxt_name, cost, GameManager.score]
	)
	var forge_lines: Array[Dictionary] = [
		{
			"speaker": "Forja de Nucleo",
			"portrait": "kaelen",
			"text": (
				"Liga atual: %s. Proximo grau: %s — %s"
				% [str(cur.get("name", "Osmium")), nxt_name, nxt_desc]
			),
			"choices": [
				{"id": "forge_confirm", "label": upgrade_lbl},
				{"id": "forge_cancel", "label": "Voltar depois"},
			],
		},
	]
	EventBus.dialogue_requested.emit(forge_lines)


func _on_choice_selected(choice_id: String) -> void:
	if not _awaiting_choice:
		return
	_awaiting_choice = false
	if choice_id != "forge_confirm":
		return
	var res: Dictionary = GameManager.try_upgrade_weapon()
	if bool(res.get("ok", false)):
		EventBus.sfx_requested.emit(SFX_FORGE, 0.0)
		EventBus.camera_shake_requested.emit(3.5, 0.22)
	else:
		EventBus.banner_requested.emit(
			"FRAGMENTOS INSUFICIENTES",
			"Colete mais Fragmentos Core derrotando inimigos e caixas.",
			2.4
		)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
