class_name LoreTablet
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/bm3_rune.png")

@export var codex_id: String = "codex_01"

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
	var entry: Dictionary = CodexRegistry.get_lore_entry(codex_id)
	var newly_found: bool = GameManager.progression.unlock_codex(
		codex_id, GameManager.story_flags
	)
	var spk: String = str(entry.get("speaker", "Registro Antigo"))
	var port: String = str(entry.get("portrait", "caldris"))
	var lines: Array[Dictionary] = []
	var raw_lines: Variant = entry.get("lines", [])
	if raw_lines is Array:
		for txt: Variant in (raw_lines as Array):
			lines.append({"speaker": spk, "portrait": port, "text": str(txt)})
	if newly_found:
		EventBus.banner_requested.emit(
			"CODICE DESCOBERTO (%d/24)" % GameManager.progression.unlocked_codex.size(),
			str(entry.get("title", "")),
			3.0
		)
	EventBus.dialogue_requested.emit(lines)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		prompt_label.visible = false
