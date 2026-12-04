class_name WarpPortal
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/warp_portal_sprite.png")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

@export var requires_act1_done: bool = false

var _player_near: bool = false
var _time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	sprite.texture = TEX
	sprite.position = Vector2(0.0, -20.0)
	prompt_label.visible = false
	UiStyleHelper.style_label(prompt_label, 7, Color(0.55, 0.94, 1.0, 1.0))
	prompt_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	prompt_label.add_theme_constant_override(&"outline_size", 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	var unlocked: bool = _is_portal_active()
	if unlocked:
		var pulse: float = 0.95 + 0.12 * sin(_time * 4.0)
		sprite.modulate = Color(pulse, pulse, 1.15, 1.0)
	else:
		sprite.modulate = Color(0.45, 0.50, 0.62, 0.85)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		if _is_portal_active():
			EventBus.sfx_requested.emit(SFX_WARP, 0.02)
			EventBus.world_map_requested.emit()
		else:
			var locked_lines: Array[Dictionary] = [
				{
					"speaker": "Portal Warp",
					"portrait": "aldric",
					"text": (
						"Selo da Torre ativo. Repila Kravok-Veyr e fale com o Sabio "
						+ "Aldric para liberar os Portais Warp de Vaelareth."
					),
				},
			]
			EventBus.dialogue_requested.emit(locked_lines)
		get_viewport().set_input_as_handled()


func _is_portal_active() -> bool:
	if not requires_act1_done:
		return true
	return GameManager.get_flag("act1_done") or GameManager.unlocked_regions.size() > 1


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.text = "[E] Mapa Warp" if _is_portal_active() else "[E] Portal Selado"
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
