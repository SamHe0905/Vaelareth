class_name ZoneDoorway
extends Area2D

const PORTAL_TEX: Texture2D = preload("res://src/assets/sprites/warp_portal_sprite.png")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

@export var target_region_id: String = "geada_rubra"
@export var prompt_text: String = "[E] Entrar"
@export var accent_color: Color = Color(0.45, 0.94, 1.0, 1.0)
@export var required_flag: String = ""

var _player_near: bool = false
var _time: float = 0.0
var _sprite: Sprite2D
var _prompt_lbl: Label


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	_build_nodes()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	if _sprite != null:
		var pulse: float = 0.92 + 0.14 * sin(_time * 3.6)
		_sprite.modulate = Color(
			accent_color.r * pulse, accent_color.g * pulse, accent_color.b * pulse, 1.0
		)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		if not required_flag.is_empty() and not GameManager.get_flag(required_flag):
			var lock_msg: Array[Dictionary] = [
				{
					"speaker": "Passagem Selada",
					"portrait": "kaelen",
					"text": "Esta passagem ainda esta selada. Avance na regiao para abri-la.",
				},
			]
			EventBus.dialogue_requested.emit(lock_msg)
		else:
			EventBus.sfx_requested.emit(SFX_WARP, 0.02)
			GameManager.unlock_region(target_region_id)
			GameManager.travel_to_region(target_region_id)
		get_viewport().set_input_as_handled()


func _build_nodes() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: CircleShape2D = CircleShape2D.new()
	sh.radius = 24.0
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	_sprite.texture = PORTAL_TEX
	_sprite.position = Vector2(0.0, -18.0)
	_sprite.scale = Vector2(0.88, 0.88)
	add_child(_sprite)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = prompt_text
	_prompt_lbl.position = Vector2(-58.0, -48.0)
	_prompt_lbl.custom_minimum_size = Vector2(116.0, 14.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.visible = false
	UiStyleHelper.style_label(_prompt_lbl, 6, UiStyleHelper.COL_GOLD, true)
	_prompt_lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_prompt_lbl.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt_lbl)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		_prompt_lbl.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		_prompt_lbl.visible = false
