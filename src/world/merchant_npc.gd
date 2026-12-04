class_name MerchantNpc
extends Area2D

const TEX: Texture2D = preload("res://src/assets/sprites/kora_sprite.png")
const SFX_BUY: AudioStream = preload("res://src/assets/sfx/sfx_forge.wav")
const SFX_DENY: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

@export var merchant_name: String = "Mercador Orin"
@export var allow_boss_rush: bool = false

var _player_near: bool = false
var _awaiting_choice: bool = false
var _sprite: Sprite2D
var _prompt: Label


func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	_build_nodes()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	EventBus.dialogue_choice_selected.connect(_on_choice_selected)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		_open_shop()
		get_viewport().set_input_as_handled()


func _build_nodes() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: CircleShape2D = CircleShape2D.new()
	sh.radius = 24.0
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.position = Vector2(0.0, -21.0)
	_sprite.modulate = Color(1.0, 0.90, 0.72, 1.0)
	add_child(_sprite)

	_prompt = Label.new()
	_prompt.text = "[E] " + merchant_name
	_prompt.position = Vector2(-46.0, -54.0)
	_prompt.custom_minimum_size = Vector2(92.0, 12.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	UiStyleHelper.style_label(_prompt, 6, UiStyleHelper.COL_GOLD, true)
	_prompt.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_prompt.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt)


func _open_shop() -> void:
	var prog: PlayerProgression = GameManager.progression
	var choices: Array[Dictionary] = []

	if prog.flask_level < 4:
		var f_cost: int = 140 + (prog.flask_level - 1) * 110
		choices.append({
			"id": "shop_flask",
			"label": "Aprimorar Frasco Runico Nv.%d (-%d Core)" % [prog.flask_level + 1, f_cost],
		})
	for r: Dictionary in RelicRegistry.get_shop_relics():
		var rid: String = str(r.get("id", ""))
		if not prog.unlocked_relics.has(rid):
			choices.append({
				"id": "shop_relic_" + rid,
				"label": "%s (-%d Core)" % [str(r.get("name", "")), int(r.get("cost", 150))],
			})
	choices.append({
		"id": "shop_respec",
		"label": "Redistribuir Skills / Respec (-80 Core)",
	})
	if allow_boss_rush:
		choices.append({
			"id": "shop_boss_rush",
			"label": "Entrar na Arena Boss Rush (5 Chefes)",
		})
	choices.append({"id": "shop_close", "label": "Sair da Loja"})

	_awaiting_choice = true
	var lines: Array[Dictionary] = [
		{
			"speaker": merchant_name,
			"portrait": "caldris",
			"text": (
				"Bem-vindo, batedor! Voce tem %d Fragmentos Core e Frasco Runico Nv.%d (%d/%d). "
				+ "O que deseja adquirir hoje?"
			) % [GameManager.score, prog.flask_level, prog.flask_charges, prog.get_max_flask_charges()],
			"choices": choices,
		},
	]
	EventBus.dialogue_requested.emit(lines)


func _on_choice_selected(choice_id: String) -> void:
	if not _awaiting_choice:
		return
	_awaiting_choice = false
	var prog: PlayerProgression = GameManager.progression
	if choice_id == "shop_flask":
		var f_cost: int = 140 + (prog.flask_level - 1) * 110
		if GameManager.score >= f_cost and prog.upgrade_flask():
			GameManager.score -= f_cost
			EventBus.score_changed.emit(GameManager.score)
			EventBus.sfx_requested.emit(SFX_BUY, 0.04)
			EventBus.banner_requested.emit(
				"FRASCO RUNICO NV.%d!" % prog.flask_level,
				"+1 carga maxima e cura ampliada! Use [H] em combate.",
				3.2
			)
		else:
			EventBus.ui_sfx_requested.emit(SFX_DENY)
			EventBus.banner_requested.emit("CORE INSUFICIENTE", "Precisa de %d Core." % f_cost, 2.2)
	elif choice_id.begins_with("shop_relic_"):
		var rid: String = choice_id.trim_prefix("shop_relic_")
		var info: Dictionary = RelicRegistry.get_relic(rid)
		var r_cost: int = int(info.get("cost", 150))
		if GameManager.score >= r_cost and prog.unlock_relic(rid, true):
			GameManager.score -= r_cost
			EventBus.score_changed.emit(GameManager.score)
			EventBus.sfx_requested.emit(SFX_BUY, 0.04)
		else:
			EventBus.ui_sfx_requested.emit(SFX_DENY)
			EventBus.banner_requested.emit("CORE INSUFICIENTE", "Precisa de %d Core." % r_cost, 2.2)
	elif choice_id == "shop_respec":
		if GameManager.score >= 80:
			var sp_back: int = prog.respec_skills(GameManager.selected_style_id)
			GameManager.score -= 80
			EventBus.score_changed.emit(GameManager.score)
			EventBus.sfx_requested.emit(SFX_BUY, 0.04)
			EventBus.banner_requested.emit(
				"SKILLS REDEFINIDAS!",
				"%d SP devolvidos — monte sua nova build no Grimorio [TAB]!" % sp_back,
				3.2
			)
		else:
			EventBus.ui_sfx_requested.emit(SFX_DENY)
			EventBus.banner_requested.emit("CORE INSUFICIENTE", "Precisa de 80 Core.", 2.2)
	elif choice_id == "shop_boss_rush":
		GameManager.start_boss_rush()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = true
		_prompt.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_near = false
		_prompt.visible = false
