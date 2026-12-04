class_name JournalOverlay
extends CanvasLayer

const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

var _focus_guard: UiFocusGuard
var _tab_idx: int = 0
var _lore_sub_tab: int = 0
var _selected_id: String = ""
var _header_lbl: Label
var _tab_btns: Array[Button] = []
var _list_vbox: VBoxContainer
var _detail_title: Label
var _detail_meta: Label
var _detail_body: Label
var _action_row: HBoxContainer
var _close_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 42
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	visible = false
	_focus_guard.set_active(false)
	EventBus.journal_requested.connect(open_journal)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (
		event.is_action_pressed(&"ui_cancel")
		or event.is_action_pressed(&"open_journal")
		or event.is_action_pressed(&"pause")
	):
		close_journal()
		get_viewport().set_input_as_handled()


func open_journal(initial_tab: int = 0) -> void:
	if visible:
		close_journal()
		return
	_tab_idx = clampi(initial_tab, 0, 4)
	_selected_id = ""
	visible = true
	GameManager.set_state(GameManager.GameState.JOURNAL)
	_refresh_view()
	_focus_guard.set_active(true)
	_focus_guard.focus_first_deferred()


func close_journal() -> void:
	if not visible:
		return
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	visible = false
	_focus_guard.set_active(false)
	GameManager.set_state(GameManager.GameState.PLAYING)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.07, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var root_panel: PanelContainer = PanelContainer.new()
	root_panel.position = Vector2(8.0, 6.0)
	root_panel.size = Vector2(464.0, 258.0)
	root_panel.focus_mode = Control.FOCUS_NONE
	root_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(root_panel)

	var main_v: VBoxContainer = VBoxContainer.new()
	main_v.add_theme_constant_override(&"separation", 4)
	root_panel.add_child(main_v)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override(&"separation", 4)
	main_v.add_child(top_row)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_header_lbl, 7, UiStyleHelper.COL_GOLD, true)
	top_row.add_child(_header_lbl)

	_close_btn = Button.new()
	_close_btn.text = "FECHAR [TAB]"
	UiStyleHelper.style_button(_close_btn, 6)
	_close_btn.pressed.connect(close_journal)
	_close_btn.focus_entered.connect(_play_move)
	top_row.add_child(_close_btn)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 4)
	main_v.add_child(tab_row)
	var tab_names: Array[String] = ["SKILLS", "TRACOS", "RELIQUIAS", "MISSOES", "LORE"]
	for i: int in range(tab_names.size()):
		var tb: Button = Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyleHelper.style_button(tb, 6)
		tb.pressed.connect(_select_tab.bind(i))
		tb.focus_entered.connect(_play_move)
		tab_row.add_child(tb)
		_tab_btns.append(tb)

	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override(&"separation", 6)
	main_v.add_child(split)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(182.0, 194.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override(&"separation", 3)
	scroll.add_child(_list_vbox)

	var detail_panel: PanelContainer = PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.focus_mode = Control.FOCUS_NONE
	detail_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_BORDER)
	)
	split.add_child(detail_panel)

	var det_v: VBoxContainer = VBoxContainer.new()
	det_v.add_theme_constant_override(&"separation", 4)
	detail_panel.add_child(det_v)

	_detail_title = Label.new()
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_detail_title, 8, UiStyleHelper.COL_GOLD, true)
	det_v.add_child(_detail_title)

	_detail_meta = Label.new()
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_detail_meta, 6, Color(0.55, 0.94, 1.0, 1.0))
	det_v.add_child(_detail_meta)

	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_detail_body, 7, UiStyleHelper.COL_TEXT)
	det_v.add_child(_detail_body)

	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override(&"separation", 4)
	det_v.add_child(_action_row)


func _select_tab(idx: int) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_tab_idx = clampi(idx, 0, 4)
	_selected_id = ""
	_refresh_view()


func _refresh_view() -> void:
	var prog: PlayerProgression = GameManager.progression
	var ch: Dictionary = QuestRegistry.get_current_chapter(GameManager.story_flags)
	_header_lbl.text = (
		"NV %d | XP %d/%d | SP: %d | TRACOS %d/%d | %s CAP.%d"
		% [
			prog.level,
			prog.xp,
			prog.xp_for_next_level(),
			prog.skill_points,
			prog.equipped_traits.size(),
			prog.max_trait_slots,
			str(ch.get("act_name", "ATO I")),
			int(ch.get("num", 1)),
		]
	)
	for i: int in range(_tab_btns.size()):
		_tab_btns[i].modulate = (
			Color(1.0, 0.92, 0.48, 1.0) if i == _tab_idx else Color(0.76, 0.84, 0.96, 1.0)
		)

	for child: Node in _list_vbox.get_children():
		_list_vbox.remove_child(child)
		child.free()

	var focusables: Array[Control] = []
	for tb: Button in _tab_btns:
		focusables.append(tb)

	if _tab_idx == 0:
		_populate_skills_list(focusables)
	elif _tab_idx == 1:
		_populate_traits_list(focusables)
	elif _tab_idx == 2:
		_populate_relics_list(focusables)
	elif _tab_idx == 3:
		_populate_quests_list(focusables)
	else:
		_populate_codex_list(focusables)

	_render_detail_panel(focusables)
	focusables.append(_close_btn)
	_focus_guard.bind_vertical_cycle(focusables)


func _populate_skills_list(focusables: Array[Control]) -> void:
	var prog: PlayerProgression = GameManager.progression
	for sk: Dictionary in SkillRegistry.get_all_skills():
		var sid: String = str(sk.get("id", ""))
		if _selected_id.is_empty():
			_selected_id = sid
		var owned: bool = prog.has_skill(sid)
		var tag: String = "[P]"
		if str(sk.get("type", "")) == "active":
			if prog.equipped_active_skills[0] == sid:
				tag = "[U]"
			elif prog.equipped_active_skills[1] == sid:
				tag = "[I]"
			else:
				tag = "[A]"
		var mark: String = "* " if owned else "  "
		var b: Button = _make_list_btn(
			"%s%s %s" % [mark, tag, str(sk.get("name", ""))],
			_on_item_selected.bind(sid)
		)
		focusables.append(b)


func _populate_traits_list(focusables: Array[Control]) -> void:
	var prog: PlayerProgression = GameManager.progression
	for tr: Dictionary in TraitRegistry.get_all_traits():
		var tid: String = str(tr.get("id", ""))
		if _selected_id.is_empty():
			_selected_id = tid
		var prefix: String = "[X] "
		if prog.has_trait(tid):
			prefix = "[ON] "
		elif prog.unlocked_traits.has(tid):
			prefix = "[ ] "
		var b: Button = _make_list_btn(
			prefix + str(tr.get("name", "")),
			_on_item_selected.bind(tid)
		)
		focusables.append(b)


func _populate_quests_list(focusables: Array[Control]) -> void:
	var prog: PlayerProgression = GameManager.progression
	var ch: Dictionary = QuestRegistry.get_current_chapter(GameManager.story_flags)
	if _selected_id.is_empty():
		_selected_id = "main_chapter"
	var main_btn: Button = _make_list_btn(
		"[HISTORIA] %s: %s" % [str(ch.get("act_name", "")), str(ch.get("title", ""))],
		_on_item_selected.bind("main_chapter")
	)
	focusables.append(main_btn)

	for q: Dictionary in QuestRegistry.SIDE_QUESTS:
		var qid: String = str(q.get("id", ""))
		var df: String = str(q.get("done_flag", ""))
		var st: String = str(prog.quest_states.get(qid, ""))
		var done: bool = st == "completed" or GameManager.get_flag(df)
		var tag: String = "[V] " if done else ("[*] " if st == "active" else "[?] ")
		var b: Button = _make_list_btn(
			tag + str(q.get("title", "")), _on_item_selected.bind(qid)
		)
		focusables.append(b)

	for h: Dictionary in QuestRegistry.ELITE_HUNTS:
		var hid: String = str(h.get("id", ""))
		var done_h: bool = prog.defeated_elites.has(hid)
		var htag: String = "[V] CACADA: " if done_h else "[!] CACADA: "
		var hb: Button = _make_list_btn(
			htag + str(h.get("name", "")), _on_item_selected.bind(hid)
		)
		focusables.append(hb)


func _populate_codex_list(focusables: Array[Control]) -> void:
	var toggle_lbl: String = (
		"VER CODICE LORE (%d/24)" % GameManager.progression.unlocked_codex.size()
		if _lore_sub_tab == 0
		else "VER DOSSIE PERSONAGENS (12)"
	)
	var sw: Button = _make_list_btn(toggle_lbl, _toggle_lore_subtab)
	focusables.append(sw)

	if _lore_sub_tab == 0:
		for c: Dictionary in CodexRegistry.CHARACTERS:
			var cid: String = str(c.get("id", ""))
			if _selected_id.is_empty():
				_selected_id = cid
			var aff: int = GameManager.progression.get_affinity(cid)
			var b: Button = _make_list_btn(
				"%s (Vinc. %d)" % [str(c.get("name", "")), aff],
				_on_item_selected.bind(cid)
			)
			focusables.append(b)
	else:
		for e: Dictionary in CodexRegistry.LORE_ENTRIES:
			var eid: String = str(e.get("id", ""))
			if _selected_id.is_empty():
				_selected_id = eid
			var found: bool = GameManager.progression.unlocked_codex.has(eid)
			var txt: String = str(e.get("title", "")) if found else "??? (Nao descoberto)"
			var eb: Button = _make_list_btn(txt, _on_item_selected.bind(eid))
			focusables.append(eb)


func _render_detail_panel(focusables: Array[Control]) -> void:
	for child: Node in _action_row.get_children():
		_action_row.remove_child(child)
		child.free()

	if _tab_idx == 0:
		_render_skill_detail(focusables)
	elif _tab_idx == 1:
		_render_trait_detail(focusables)
	elif _tab_idx == 2:
		_render_relic_detail(focusables)
	elif _tab_idx == 3:
		_render_quest_detail(focusables)
	else:
		_render_codex_detail()


func _populate_relics_list(focusables: Array[Control]) -> void:
	var prog: PlayerProgression = GameManager.progression
	for r: Dictionary in RelicRegistry.get_all_relics():
		var rid: String = str(r.get("id", ""))
		if _selected_id.is_empty():
			_selected_id = rid
		var prefix: String = "[X] "
		if prog.equipped_relics.has(rid):
			prefix = "[ON] "
		elif prog.unlocked_relics.has(rid):
			prefix = "[ ] "
		var b: Button = _make_list_btn(
			prefix + str(r.get("name", "")), _on_item_selected.bind(rid)
		)
		focusables.append(b)


func _render_relic_detail(focusables: Array[Control]) -> void:
	var r: Dictionary = RelicRegistry.get_relic(_selected_id)
	if r.is_empty():
		return
	var prog: PlayerProgression = GameManager.progression
	var rid: String = str(r.get("id", ""))
	var owned: bool = prog.unlocked_relics.has(rid)
	var eq: bool = prog.equipped_relics.has(rid)
	_detail_title.text = str(r.get("name", "")).to_upper()
	_detail_meta.text = "RELIQUIA (%d/2 EQUIPADAS) | ORIGEM: %s" % [
		prog.equipped_relics.size(), str(r.get("source", ""))
	]
	_detail_body.text = "%s\n\nStatus: %s" % [
		str(r.get("desc", "")),
		"EQUIPADA" if eq else ("DESBLOQUEADA" if owned else "BLOQUEADA — Explore ou visite o Mercador"),
	]
	if owned:
		var btn: Button = _make_action_btn(
			"DESEQUIPAR" if eq else "EQUIPAR RELIQUIA", _on_toggle_relic.bind(rid)
		)
		focusables.append(btn)


func _on_toggle_relic(relic_id: String) -> void:
	if GameManager.progression.toggle_equip_relic(relic_id):
		EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
		_refresh_view()


func _render_skill_detail(focusables: Array[Control]) -> void:
	var sk: Dictionary = SkillRegistry.get_skill(_selected_id)
	if sk.is_empty():
		return
	var prog: PlayerProgression = GameManager.progression
	var sid: String = str(sk.get("id", ""))
	var is_active: bool = str(sk.get("type", "")) == "active"
	var owned: bool = prog.has_skill(sid)
	var avail: bool = SkillRegistry.is_unlockable(sid, GameManager.story_flags)
	_detail_title.text = str(sk.get("name", "")).to_upper()
	if is_active:
		_detail_meta.text = (
			"ATIVA TIER %d | %d SP | FORCA: %d | CD: %.1fs"
			% [
				int(sk.get("tier", 1)),
				int(sk.get("sp_cost", 1)),
				int(sk.get("energy_cost", 20)),
				float(sk.get("cooldown", 4.0)),
			]
		)
	else:
		_detail_meta.text = (
			"PASSIVA TIER %d | %d SP | SINERGIA: %s"
			% [int(sk.get("tier", 1)), int(sk.get("sp_cost", 1)), str(sk.get("synergy", ""))]
		)
	var status_txt: String = "DESBLOQUEADA" if owned else (
		"DISPONIVEL PARA DESBLOQUEIO" if avail else "BLOQUEADA (Avance na campanha)"
	)
	_detail_body.text = (
		"%s\n\nSinergia: %s\nStatus: %s\nSlots: [U] %s | [I] %s"
		% [
			str(sk.get("desc", "")),
			str(sk.get("synergy", "")),
			status_txt,
			_skill_short(prog.equipped_active_skills[0]),
			_skill_short(prog.equipped_active_skills[1]),
		]
	)
	if not owned:
		var cost: int = int(sk.get("sp_cost", 1))
		var ub: Button = _make_action_btn(
			"DESBLOQUEAR (%d SP)" % cost, _on_unlock_skill.bind(sid)
		)
		ub.disabled = (not avail) or (prog.skill_points < cost)
		focusables.append(ub)
	elif is_active:
		var b1: Button = _make_action_btn("EQUIPAR [U]", _on_equip_skill.bind(sid, 0))
		var b2: Button = _make_action_btn("EQUIPAR [I]", _on_equip_skill.bind(sid, 1))
		focusables.append(b1)
		focusables.append(b2)


func _render_trait_detail(focusables: Array[Control]) -> void:
	var tr: Dictionary = TraitRegistry.get_trait(_selected_id)
	if tr.is_empty():
		return
	var prog: PlayerProgression = GameManager.progression
	var tid: String = str(tr.get("id", ""))
	var unlocked: bool = prog.unlocked_traits.has(tid)
	var equipped: bool = prog.has_trait(tid)
	_detail_title.text = str(tr.get("name", "")).to_upper()
	_detail_meta.text = (
		"TAG DE DIALOGO: [%s] | %s"
		% [str(tr.get("tag", "")), "EQUIPADO" if equipped else ("LIVRE" if unlocked else "SELADO")]
	)
	_detail_body.text = (
		"+ POSITIVO: %s\n- RISCO: %s\n* NARRATIVA: %s"
		% [
			str(tr.get("positive", "")),
			str(tr.get("negative", "")),
			str(tr.get("narrative", "")),
		]
	)
	if unlocked:
		var lbl: String = "REMOVER TRACO" if equipped else "EQUIPAR TRACO"
		var tb: Button = _make_action_btn(lbl, _on_toggle_trait.bind(tid))
		tb.disabled = (not equipped and prog.equipped_traits.size() >= prog.max_trait_slots)
		focusables.append(tb)


func _render_quest_detail(focusables: Array[Control]) -> void:
	if _selected_id == "main_chapter":
		var ch: Dictionary = QuestRegistry.get_current_chapter(GameManager.story_flags)
		var reg: Dictionary = CampaignRegistry.get_region(str(ch.get("region", "vigilia_norte")))
		_detail_title.text = (
			"%s — CAPITULO %d: %s"
			% [str(ch.get("act_name", "")), int(ch.get("num", 1)), str(ch.get("title", ""))]
		)
		_detail_meta.text = "REGIAO ALVO: %s" % str(reg.get("name", ""))
		_detail_body.text = (
			"%s\n\nProgresso: %d/15 zonas desbloqueadas | %d/24 Codice"
			% [
				str(ch.get("summary", "")),
				GameManager.unlocked_regions.size(),
				GameManager.progression.unlocked_codex.size(),
			]
		)
		return

	var q: Dictionary = QuestRegistry.get_side_quest(_selected_id)
	if not q.is_empty():
		var reg_q: Dictionary = CampaignRegistry.get_region(str(q.get("region", "")))
		var df: String = str(q.get("done_flag", ""))
		var done_q: bool = (
			str(GameManager.progression.quest_states.get(_selected_id, "")) == "completed"
			or GameManager.get_flag(df)
		)
		_detail_title.text = str(q.get("title", "")).to_upper()
		_detail_meta.text = (
			"ATO %d | %s | RECOMPENSA: +%d XP / +%d Core"
			% [
				int(q.get("act", 1)),
				str(reg_q.get("name", "")),
				int(q.get("xp", 100)),
				int(q.get("core", 60)),
			]
		)
		var st_str: String = "CONCLUIDA" if done_q else "EM ANDAMENTO / DISPONIVEL"
		_detail_body.text = (
			"%s\n\nOrigem: %s\nStatus: %s"
			% [str(q.get("summary", "")), str(q.get("giver", "")), st_str]
		)
		if not done_q:
			var trk: Button = _make_action_btn(
				"RASTREAR MISSAO", _on_track_quest.bind(_selected_id)
			)
			focusables.append(trk)
		return

	var h: Dictionary = QuestRegistry.get_elite_hunt(_selected_id)
	if not h.is_empty():
		var reg_h: Dictionary = CampaignRegistry.get_region(str(h.get("region", "")))
		var defeated: bool = GameManager.progression.defeated_elites.has(_selected_id)
		_detail_title.text = "CACADA: " + str(h.get("name", "")).to_upper()
		_detail_meta.text = (
			"REGIAO: %s | +%d XP / +%d Core"
			% [str(reg_h.get("name", "")), int(h.get("xp", 200)), int(h.get("core", 120))]
		)
		_detail_body.text = (
			"Alvo de Elite regional de alto risco.\nStatus: %s"
			% ("ABATIDO" if defeated else "ATIVO NA REGIAO")
		)


func _render_codex_detail() -> void:
	if _lore_sub_tab == 0:
		var c: Dictionary = CodexRegistry.get_character(_selected_id)
		if c.is_empty():
			return
		var cid: String = str(c.get("id", ""))
		var aff: int = GameManager.progression.get_affinity(cid)
		var arc: String = CodexRegistry.get_character_arc_text(cid, GameManager.story_flags)
		_detail_title.text = "%s — %s" % [str(c.get("name", "")), str(c.get("role", ""))]
		_detail_meta.text = "ORIGEM: %s | VINCULO: %d/100" % [str(c.get("origin", "")), aff]
		_detail_body.text = (
			"Falha: %s\nConflito: %s\nArco Atual: %s"
			% [str(c.get("flaw", "")), str(c.get("conflict", "")), arc]
		)
	else:
		var found: bool = GameManager.progression.unlocked_codex.has(_selected_id)
		var e: Dictionary = CodexRegistry.get_lore_entry(_selected_id)
		if not found:
			_detail_title.text = "REGISTRO NAO DESCOBERTO"
			_detail_meta.text = "Explore tabletes runicos nas regioes de Vaelareth."
			_detail_body.text = "Este arquivo da Era Honoravel ainda aguarda decifracao."
			return
		var reg: Dictionary = CampaignRegistry.get_region(str(e.get("region", "")))
		_detail_title.text = str(e.get("title", "")).to_upper()
		_detail_meta.text = "LOCAL: %s | %s" % [str(reg.get("name", "")), str(e.get("speaker", ""))]
		var joined: String = ""
		var raw_lines: Variant = e.get("lines", [])
		if raw_lines is Array:
			for ln: Variant in (raw_lines as Array):
				joined += str(ln) + "\n\n"
		_detail_body.text = joined.strip_edges()


func _make_list_btn(txt: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiStyleHelper.style_button(b, 6)
	b.pressed.connect(cb)
	b.focus_entered.connect(_play_move)
	_list_vbox.add_child(b)
	return b


func _make_action_btn(txt: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = txt
	UiStyleHelper.style_button(b, 6)
	b.pressed.connect(cb)
	b.focus_entered.connect(_play_move)
	_action_row.add_child(b)
	return b


func _skill_short(sid: String) -> String:
	if sid.is_empty():
		return "---"
	return str(SkillRegistry.get_skill(sid).get("short", sid.to_upper()))


func _on_item_selected(item_id: String) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_selected_id = item_id
	_refresh_view()


func _toggle_lore_subtab() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_lore_sub_tab = 1 - _lore_sub_tab
	_selected_id = ""
	_refresh_view()


func _on_unlock_skill(sid: String) -> void:
	if GameManager.progression.unlock_skill(sid, GameManager.story_flags):
		EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
		_refresh_view()


func _on_equip_skill(sid: String, slot_idx: int) -> void:
	if GameManager.progression.equip_active_skill(sid, slot_idx):
		EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
		_refresh_view()


func _on_toggle_trait(tid: String) -> void:
	if GameManager.progression.toggle_equip_trait(tid):
		EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
		_refresh_view()


func _on_track_quest(qid: String) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.progression.tracked_quest_id = qid
	var q: Dictionary = QuestRegistry.get_side_quest(qid)
	var reg: Dictionary = CampaignRegistry.get_region(str(q.get("region", "")))
	EventBus.objective_updated.emit(
		"[%s] %s" % [str(reg.get("name", "")), str(q.get("title", ""))]
	)
	_refresh_view()


func _play_move() -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
