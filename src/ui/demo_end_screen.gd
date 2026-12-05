class_name DemoEndScreen
extends CanvasLayer

const TITLE_BG: Texture2D = preload("res://src/assets/sprites/title_bg.png")
const BGM_MENU: AudioStream = preload("res://src/assets/music/bgm_menu.ogg")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")

var summary_label: Label = null

var _focus_guard: UiFocusGuard
var _replay_btn: Button
var _menu_btn: Button


func _ready() -> void:
	layer = 30
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	EventBus.music_requested.emit(BGM_MENU, 0.8)
	EventBus.ambience_requested.emit(null, 0.5)
	_focus_guard.bind_vertical_cycle([_replay_btn, _menu_btn])
	_focus_guard.focus_first_deferred()


static func format_playtime(total_sec: float) -> String:
	var secs: int = maxi(0, int(floorf(total_sec)))
	var hours: int = secs / 3600
	var mins: int = (secs % 3600) / 60
	var rem: int = secs % 60
	if hours > 0:
		return "%02d:%02d:%02d" % [hours, mins, rem]
	return "%02d:%02d" % [mins, rem]


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = TITLE_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var scrim: ColorRect = ColorRect.new()
	scrim.color = Color(0.03, 0.04, 0.10, 0.78)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -196.0
	panel.offset_right = 196.0
	panel.offset_top = -114.0
	panel.offset_bottom = 114.0
	panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override(&"separation", 7)
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "FIM DA DEMO — VAELARETH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 11, UiStyleHelper.COL_GOLD, true)
	vbox.add_child(title)

	var sub: Label = Label.new()
	sub.text = "PROLOGO (VIGILIA DO NORTE) & ATO I (GEADA RUBRA) CONCLUIDOS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(sub, 6, Color(0.56, 0.94, 1.0, 1.0), true)
	vbox.add_child(sub)

	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)

	summary_label = Label.new()
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.text = _build_summary_text()
	UiStyleHelper.style_label(summary_label, 7, UiStyleHelper.COL_TEXT)
	vbox.add_child(summary_label)

	var invite: Label = Label.new()
	invite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	invite.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invite.text = (
		"Obrigado por jogar o Vertical Slice de Vaelareth!\n"
		+ "Na campanha completa (Atos II a V), continue a jornada pelas Dunas do Clamor, "
		+ "Selva do Lamento, Porto Brasa, Bastiao Quebrado e a Fenda do Vestigio."
	)
	UiStyleHelper.style_label(invite, 7, Color(0.95, 0.88, 0.66, 1.0))
	vbox.add_child(invite)

	var btn_box: VBoxContainer = VBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override(&"separation", 4)
	vbox.add_child(btn_box)

	_replay_btn = Button.new()
	_replay_btn.text = "JOGAR NOVAMENTE (PROLOGO)"
	UiStyleHelper.style_button(_replay_btn, 8)
	_replay_btn.pressed.connect(_on_replay_pressed)
	_replay_btn.focus_entered.connect(_play_move)
	btn_box.add_child(_replay_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "VOLTAR AO MENU PRINCIPAL"
	UiStyleHelper.style_button(_menu_btn, 8)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_menu_btn.focus_entered.connect(_play_move)
	btn_box.add_child(_menu_btn)


func _build_summary_text() -> String:
	var prog: PlayerProgression = GameManager.progression
	var pt: String = format_playtime(prog.playtime_sec)
	var style_name: String = _get_style_display(GameManager.selected_style_id)
	var boss_txt: String = "Kravok-Veyr Repelido" if GameManager.dragon_repelled else "Em Curso"
	return (
		"TEMPO DE JOGO: %s   |   NIVEL: %d (%s)\n" % [pt, prog.level, style_name]
		+ "PONTUACAO: %d   |   FORJA: +%d   |   CHEFE: %s"
		% [GameManager.score, GameManager.weapon_tier, boss_txt]
	)


func _get_style_display(style_id: String) -> String:
	if style_id == "guerreiro_midreth":
		return "Guerreiro"
	if style_id == "arcanista_forca":
		return "Arcanista"
	return "Espadachim"


func _on_replay_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.start_new_game(GameManager.selected_style_id)


func _on_menu_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.change_scene(GameManager.MAIN_MENU_SCENE, GameManager.GameState.MAIN_MENU)


func _play_move() -> void:
	EventBus.ui_sfx_requested.emit(SFX_MOVE)
