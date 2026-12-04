class_name EpilogueScreen
extends CanvasLayer

const TITLE_BG: Texture2D = preload("res://src/assets/sprites/title_bg.png")
const LOGO_TEX: Texture2D = preload("res://src/assets/sprites/logo_vaelareth.png")
const BGM_EPILOGUE: AudioStream = preload("res://src/assets/music/bgm_epilogue.ogg")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")

var _slides: Array[Dictionary] = []
var _slide_idx: int = 0
var _focus_guard: UiFocusGuard
var _title_lbl: Label
var _body_lbl: Label
var _portrait_rect: TextureRect
var _progress_lbl: Label
var _next_btn: Button
var _ngp_btn: Button
var _rush_btn: Button
var _menu_btn: Button


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		GameManager.mark_campaign_cleared()
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_slides = build_epilogue_slides(
		GameManager.faction_id, GameManager.vesper_fate, GameManager.solvyrn_fate
	)
	_build_ui()
	EventBus.music_requested.emit(BGM_EPILOGUE, 0.8)
	EventBus.ambience_requested.emit(null, 0.4)
	_render_slide()
	_focus_guard.focus_first_deferred()


static func build_epilogue_slides(
	faction: String, vesper_fate: String, solvyrn_fate: String
) -> Array[Dictionary]:
	var treaty: bool = GameManager.get_flag("q15_done")
	var fac_text: String = (
		"Sob a bandeira da Torre dos Sabios, Aldric abriu os arquivos secretos "
		+ "e inaugurou uma nova ordem de transparencia sobre a Tecnologia de Nucleo."
	)
	var fac_portrait: String = "aldric"
	if faction == "solaria":
		fac_text = (
			"Com o apoio da Republica de Solaria, a Chanceler Lyra liderou o "
			+ "Tratado da Aurora, reconstruindo as cidades devastadas com energia limpa."
		)
		fac_portrait = "lyra"
	elif faction == "noctis":
		fac_text = (
			"Sob a disciplina do Imperio de Noctis, o Alto-Comandante Varek forjou "
			+ "uma guarda continental para impedir que outra seita jamais toque um Nucleo."
		)
		fac_portrait = "varek"
	if treaty:
		fac_text += (
			" Gracas ao Tratado das Tres Bandeiras, Solaria, Noctis e a Torre "
			+ "selaram a primeira paz duradoura em dois seculos."
		)

	var vesper_text: String = (
		"Livre do selo rubi de Vaelor, Vesper assumiu a catedra de Pesquisa de "
		+ "Nucleos da Torre, eternamente grata ao batedor que arriscou tudo por ela."
		if vesper_fate == "saved"
		else (
			"O sacrificio de Vesper em Limiar das Cinzas ficou gravado nos memoriais "
			+ "da Torre — lembrete sombrio do preco cobrado pela Ordem do Eclipse."
		)
	)

	var solvyrn_text: String = (
		"Poupado no Conselho da Tregua, Solvyrn, o Asas-de-Cinza, retornou ao "
		+ "Trono das Brumas como guardiao da paz entre mortais e dragoes."
		if solvyrn_fate == "spared"
		else (
			"Com a queda de Solvyrn e de Valkharon, a era dos dragoes chegou ao "
			+ "fim definitivo. Pela primeira vez, o futuro de Vaelareth pertence "
			+ "apenas aos mortais."
		)
	)

	var caldris_text: String = (
		"Estabilizado pela seiva simbiotica das Raizes Submersas, Sir Caldris "
		+ "ensinou engenheiros das tres nacoes a construir reatores livres do "
		+ "sofrimento draconico — redimindo mil anos de culpa da Concordia."
		if GameManager.get_flag("raizes_done")
		else (
			"Embora o cristal tenha silenciado o corpo de Sir Caldris no Canion "
			+ "das Nevoas, seus cadernos cifrados tornaram-se o fundamento da nova "
			+ "ciencia etica de Vaelareth."
		)
	)

	var full_bond: bool = (
		GameManager.get_flag("porto_dock_scene")
		and GameManager.get_flag("q07_done")
		and GameManager.get_flag("q17_done")
	)
	var lorian_text: String = (
		"Ao por do sol no cais de Porto Brasa, Kaelen, Elara e Kora ergueram "
		+ "lanternas — e pela primeira vez, Lorian sorriu em paz ao lado deles, "
		+ "liberto da coroa abissal gracas ao vinculo inquebravel que construiram."
		if full_bond
		else (
			"Ao por do sol no cais de Porto Brasa, Kaelen, Elara e Kora "
			+ "ergueram lanternas ao mar em memoria da coragem de Lorian, cuja "
			+ "ultima fagulha de lucidez salvou o mundo inteiro."
		)
	)

	var prog: PlayerProgression = GameManager.progression
	var trait_names: Array[String] = []
	for tid: String in prog.equipped_traits:
		trait_names.append(TraitRegistry.get_trait_tag(tid))
	var traits_line: String = ", ".join(trait_names) if not trait_names.is_empty() else "Padrao"
	var mastery_body: String = (
		"Nivel Alcancado: %d  |  Skills: %d/18  |  Reliquias: %d/10\n"
		+ "Tracos Ativos: %s\n"
		+ "Codice de Lore: %d/24  |  Cacadas de Elite: %d/9\n"
		+ "Zonas Exploradas: %d/19"
	) % [
		prog.level,
		prog.unlocked_skills.size(),
		prog.unlocked_relics.size(),
		traits_line,
		prog.unlocked_codex.size(),
		prog.defeated_elites.size(),
		GameManager.unlocked_regions.size(),
	]

	var tier_info: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var credits_body: String = (
		"VAELARETH: VESTIGIO DO TERCEIRO DESPERTAR\n"
		+ "Campanha Completa (Prologo + Atos I a V)\n\n"
		+ "Lamina Final: %s  |  Fragmentos Core: %d\n"
		+ "Direcao, Historia, Arte 16-bit & Som: Equipe Vaelareth\n"
		+ "Engine: Godot 4.7.2 (GL Compatibility 480x270)\n"
		+ "Obrigado por jogar!"
	) % [str(tier_info.get("name", "Osmium")), GameManager.score]

	return [
		{
			"title": "EPILOGO I — A CICATRIZ DO REATOR NORTE",
			"portrait": "kaelen",
			"text": (
				"Com Vaelor derrotado e Valkharon selado pela Palavra da Mortalidade, "
				+ "Kaelen retornou a Vigilia do Norte e as neves de Geada Rubra. "
				+ "A cicatriz deixou de arder — a verdade foi devolvida ao seu povo."
			),
		},
		{
			"title": "EPILOGO II — O DESTINO DAS NACOES",
			"portrait": fac_portrait,
			"text": fac_text,
		},
		{
			"title": "EPILOGO III — O DESTINO DE VESPER",
			"portrait": "vesper",
			"text": vesper_text,
		},
		{
			"title": "EPILOGO IV — O ECO DOS DRAGOES",
			"portrait": "solvyrn",
			"text": solvyrn_text,
		},
		{
			"title": "EPILOGO V — A CIENCIA DE SIR CALDRIS",
			"portrait": "caldris",
			"text": caldris_text,
		},
		{
			"title": "EPILOGO VI — A PROMESSA DE PORTO BRASA",
			"portrait": "elara",
			"text": lorian_text,
		},
		{
			"title": "EPILOGO VII — LEGADO DO PORTADOR",
			"portrait": "kaelen",
			"text": mastery_body,
		},
		{
			"title": "CREDITOS FINAIS — FIM DA CAMPANHA",
			"portrait": "kaelen",
			"text": credits_body,
		},
	]


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = TITLE_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var scrim: ColorRect = ColorRect.new()
	scrim.color = Color(0.03, 0.04, 0.09, 0.72)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO_TEX
	logo.position = Vector2(150.0, 6.0)
	logo.size = Vector2(180.0, 62.0)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(28.0, 74.0)
	card.custom_minimum_size = Vector2(424.0, 146.0)
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 10)
	card.add_child(hbox)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(72.0, 72.0)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_portrait_rect)

	var text_v: VBoxContainer = VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_v.add_theme_constant_override(&"separation", 6)
	hbox.add_child(text_v)

	_title_lbl = Label.new()
	UiStyleHelper.style_label(_title_lbl, 8, UiStyleHelper.COL_GOLD, true)
	text_v.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_body_lbl, 7, UiStyleHelper.COL_TEXT)
	text_v.add_child(_body_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyleHelper.style_label(_progress_lbl, 6, Color(0.62, 0.88, 1.0, 0.9))
	text_v.add_child(_progress_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.position = Vector2(36.0, 232.0)
	btn_row.custom_minimum_size = Vector2(408.0, 26.0)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override(&"separation", 8)
	add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "PROXIMO EPILOGO >"
	UiStyleHelper.style_button(_next_btn, 7)
	_next_btn.pressed.connect(_on_next_pressed)
	btn_row.add_child(_next_btn)

	_ngp_btn = Button.new()
	_ngp_btn.text = "NEW GAME+"
	UiStyleHelper.style_button(_ngp_btn, 7)
	_ngp_btn.pressed.connect(_on_ng_plus_pressed)
	_ngp_btn.visible = false
	btn_row.add_child(_ngp_btn)

	_rush_btn = Button.new()
	_rush_btn.text = "BOSS RUSH"
	UiStyleHelper.style_button(_rush_btn, 7)
	_rush_btn.pressed.connect(_on_boss_rush_pressed)
	_rush_btn.visible = false
	btn_row.add_child(_rush_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "MENU PRINCIPAL"
	UiStyleHelper.style_button(_menu_btn, 7)
	_menu_btn.pressed.connect(_on_menu_pressed)
	btn_row.add_child(_menu_btn)

	var btns: Array[Control] = [_next_btn, _ngp_btn, _rush_btn, _menu_btn]
	_focus_guard.bind_vertical_cycle(btns)


func _render_slide() -> void:
	var item: Dictionary = _slides[_slide_idx]
	_title_lbl.text = str(item.get("title", ""))
	_body_lbl.text = str(item.get("text", ""))
	_progress_lbl.text = "%d / %d" % [_slide_idx + 1, _slides.size()]
	var p_key: String = str(item.get("portrait", "kaelen"))
	var path: String = "res://src/assets/portraits/portrait_%s.png" % p_key
	if ResourceLoader.exists(path):
		_portrait_rect.texture = load(path) as Texture2D
	var is_last: bool = (_slide_idx >= _slides.size() - 1)
	_next_btn.visible = not is_last
	_ngp_btn.visible = is_last
	_rush_btn.visible = is_last
	if is_last:
		_ngp_btn.grab_focus.call_deferred()


func _on_next_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	if _slide_idx < _slides.size() - 1:
		_slide_idx += 1
		_render_slide()


func _on_ng_plus_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.start_new_game_plus()


func _on_boss_rush_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.start_boss_rush()


func _on_menu_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.change_scene(GameManager.MAIN_MENU_SCENE, GameManager.GameState.MAIN_MENU)
