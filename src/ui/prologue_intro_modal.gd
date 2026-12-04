class_name PrologueIntroModal
extends PanelContainer

signal dismissed
signal campaign_confirmed(origin_traits: Array[String])

const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

const CHRONICLE_PAGES: Array[Dictionary] = [
	{
		"title": "CRONICA I — A CONCORDIA DE FERRO",
		"body": (
			"Ha mil anos, os tecnocratas da Concordia de Ferro aprisionaram "
			+ "a alma do dragao primordial Valkharon em um Reator Absoluto. "
			+ "Daquela ruina nasceu a Tecnologia de Nucleo que hoje ilumina "
			+ "todas as cidades de Vaelareth."
		),
	},
	{
		"title": "CRONICA II — AS TRES BANDEIRAS",
		"body": (
			"Hoje o continente vive em guerra fria: a Republica de Solaria "
			+ "tenta conter a drenagem do mundo; o Imperio de Noctis extrai "
			+ "Nucleos para nao congelar; e a Torre dos Sabios guarda arquivos "
			+ "proibidos que ninguem ousa abrir."
		),
	},
	{
		"title": "CRONICA III — A CICATRIZ DO REATOR NORTE",
		"body": (
			"Ha doze anos, o Reator Norte explodiu e levou a vila natal de "
			+ "Kaelen. A Torre arquivou o caso como falha mineral — mas o "
			+ "garoto marcado pela cicatriz jurou descobrir a verdade.\n\n"
			+ "A seguir, escolha 2 TRACOS DE ORIGEM que moldarao seu combate "
			+ "e suas escolhas na campanha."
		),
	},
]

var _page_idx: int = 0
var _selected_traits: Array[String] = ["cicatriz_reator", "passo_vento"]
var _focus_guard: UiFocusGuard
var _title_lbl: Label
var _body_lbl: Label
var _trait_grid: GridContainer
var _trait_info_lbl: Label
var _trait_btns: Dictionary = {}
var _primary_btn: Button
var _back_btn: Button


func _ready() -> void:
	visible = false
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_focus_guard.set_active(false)
	_build_ui()


func open_modal() -> void:
	_page_idx = 0
	visible = true
	_render_step()
	_focus_guard.set_active(true)
	_focus_guard.focus_first_deferred()


func close_modal() -> void:
	visible = false
	_focus_guard.set_active(false)
	dismissed.emit()


func _build_ui() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 5)
	add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_title_lbl, 8, UiStyleHelper.COL_GOLD, true)
	vbox.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_body_lbl, 7, UiStyleHelper.COL_TEXT)
	vbox.add_child(_body_lbl)

	_trait_grid = GridContainer.new()
	_trait_grid.columns = 2
	_trait_grid.add_theme_constant_override(&"h_separation", 6)
	_trait_grid.add_theme_constant_override(&"v_separation", 3)
	_trait_grid.visible = false
	vbox.add_child(_trait_grid)

	for tr: Dictionary in TraitRegistry.get_origin_traits():
		var tid: String = str(tr.get("id", ""))
		var b: Button = Button.new()
		b.text = str(tr.get("name", ""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyleHelper.style_button(b, 6)
		b.pressed.connect(_on_trait_toggled.bind(tid))
		b.focus_entered.connect(_on_trait_focused.bind(tid))
		_trait_grid.add_child(b)
		_trait_btns[tid] = b

	_trait_info_lbl = Label.new()
	_trait_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trait_info_lbl.custom_minimum_size = Vector2(0.0, 44.0)
	_trait_info_lbl.visible = false
	UiStyleHelper.style_label(_trait_info_lbl, 6, Color(0.75, 0.94, 1.0, 1.0))
	vbox.add_child(_trait_info_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override(&"separation", 8)
	vbox.add_child(btn_row)

	_back_btn = Button.new()
	_back_btn.text = "VOLTAR"
	UiStyleHelper.style_button(_back_btn, 7)
	_back_btn.pressed.connect(_on_back)
	_back_btn.focus_entered.connect(_play_move)
	btn_row.add_child(_back_btn)

	_primary_btn = Button.new()
	_primary_btn.text = "AVANCAR >"
	UiStyleHelper.style_button(_primary_btn, 7)
	_primary_btn.pressed.connect(_on_primary)
	_primary_btn.focus_entered.connect(_play_move)
	btn_row.add_child(_primary_btn)


func _render_step() -> void:
	var focusables: Array[Control] = []
	if _page_idx < CHRONICLE_PAGES.size():
		var pg: Dictionary = CHRONICLE_PAGES[_page_idx]
		_title_lbl.text = str(pg.get("title", ""))
		_body_lbl.text = str(pg.get("body", ""))
		_body_lbl.visible = true
		_trait_grid.visible = false
		_trait_info_lbl.visible = false
		_primary_btn.text = (
			"ESCOLHER TRACOS >" if _page_idx == CHRONICLE_PAGES.size() - 1 else "PROXIMO >"
		)
		_primary_btn.disabled = false
		focusables = [_primary_btn, _back_btn]
	else:
		_title_lbl.text = (
			"ORIGEM DE KAELEN — SELECIONE 2 TRACOS (%d/2)" % _selected_traits.size()
		)
		_body_lbl.visible = false
		_trait_grid.visible = true
		_trait_info_lbl.visible = true
		for tr: Dictionary in TraitRegistry.get_origin_traits():
			var tid: String = str(tr.get("id", ""))
			var b: Button = _trait_btns[tid] as Button
			var sel: bool = _selected_traits.has(tid)
			b.text = ("[ON] " if sel else "[ ] ") + str(tr.get("name", ""))
			b.modulate = Color(0.56, 1.0, 0.78, 1.0) if sel else Color.WHITE
			focusables.append(b)
		_primary_btn.text = "INICIAR PROLOGO >"
		_primary_btn.disabled = (_selected_traits.size() != 2)
		focusables.append(_primary_btn)
		focusables.append(_back_btn)
		if not _selected_traits.is_empty():
			_show_trait_preview(_selected_traits[0])
	_focus_guard.bind_vertical_cycle(focusables)
	_focus_guard.focus_first_deferred()


func _show_trait_preview(tid: String) -> void:
	var tr: Dictionary = TraitRegistry.get_trait(tid)
	if tr.is_empty():
		return
	_trait_info_lbl.text = (
		"+ %s\n- %s\n* Dialogo: %s"
		% [
			str(tr.get("positive", "")),
			str(tr.get("negative", "")),
			str(tr.get("narrative", "")),
		]
	)


func _on_trait_focused(tid: String) -> void:
	if visible:
		_play_move()
		_show_trait_preview(tid)


func _on_trait_toggled(tid: String) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	if _selected_traits.has(tid):
		_selected_traits.erase(tid)
	elif _selected_traits.size() < 2:
		_selected_traits.append(tid)
	else:
		_selected_traits.remove_at(0)
		_selected_traits.append(tid)
	_render_step()


func _on_primary() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	if _page_idx < CHRONICLE_PAGES.size():
		_page_idx += 1
		_render_step()
	else:
		visible = false
		_focus_guard.set_active(false)
		campaign_confirmed.emit(_selected_traits.duplicate())


func _on_back() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	if _page_idx > 0:
		_page_idx -= 1
		_render_step()
	else:
		close_modal()


func _play_move() -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
