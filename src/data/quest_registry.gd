class_name QuestRegistry
extends RefCounted

const MAIN_CHAPTERS: Array[Dictionary] = [
	{
		"num": 1,
		"act": 0,
		"act_name": "PROLOGO",
		"title": "Vigilia das Cinzas",
		"region": "vigilia_norte",
		"done_flag": "prologue_briefed",
		"summary": (
			"No Posto Norte da Torre, Kaelen desperta do pesadelo do Reator "
			+ "Norte e se reune a Lorian, Elara, Kora e aos emissarios das nacoes."
		),
	},
	{
		"num": 2,
		"act": 0,
		"act_name": "PROLOGO",
		"title": "A Cicatriz na Neve",
		"region": "vigilia_norte",
		"done_flag": "prologue_done",
		"summary": (
			"Treine combate com Kora e investigue a Cratera do Reator Norte "
			+ "onde a fivela da Mascara-Carmesim prova a sabotagem de 12 anos."
		),
	},
	{
		"num": 3,
		"act": 1,
		"act_name": "ATO I",
		"title": "Eco sob Geada Rubra",
		"region": "geada_rubra",
		"done_flag": "rune_word_learned",
		"summary": (
			"Investigue a vila mineradora de Geada Rubra, fale com Sabio "
			+ "Aldric e desperte o Muro Runico VAEL-KHOR na mina ao norte."
		),
	},
	{
		"num": 4,
		"act": 1,
		"act_name": "ATO I",
		"title": "Asas do Gelo Primordial",
		"region": "geada_rubra",
		"done_flag": "act1_done",
		"summary": (
			"Repila o dragao glacial Kravok-Veyr e confronte Aldric sobre "
			+ "o pulso safira de seu Olho Core para liberar os Portais Warp."
		),
	},
	{
		"num": 5,
		"act": 2,
		"act_name": "ATO II",
		"title": "Extracao nas Dunas do Clamor",
		"region": "dunas_clamor",
		"done_flag": "dunas_done",
		"summary": (
			"Encare a doutrina do Imperio de Noctis com Varek e resgate a "
			+ "prodigio Vesper da sobrecarga runica no tumulo draconico."
		),
	},
	{
		"num": 6,
		"act": 2,
		"act_name": "ATO II",
		"title": "Raizes da Selva do Lamento",
		"region": "selva_lamento",
		"done_flag": "selva_done",
		"summary": (
			"Escute a Chanceler Lyra de Solaria e decifre o Santuario da "
			+ "Era Honoravel: toda Tecnologia de Nucleo nasce da Voz roubada."
		),
	},
	{
		"num": 7,
		"act": 2,
		"act_name": "ATO II",
		"title": "O Cais ao Por do Sol",
		"region": "porto_brasa",
		"done_flag": "porto_dock_scene",
		"summary": (
			"Em Porto Brasa, Kaelen, Lorian, Elara e Kora compartilham suas "
			+ "feridas e selam a promessa antes da tempestade politica."
		),
	},
	{
		"num": 8,
		"act": 2,
		"act_name": "ATO II",
		"title": "A Bandeira do Despertar",
		"region": "porto_brasa",
		"done_flag": "faction_chosen",
		"summary": (
			"Escolha a alianca de Kaelen no Conselho de Porto Brasa: "
			+ "Solaria, Noctis ou Torre dos Sabios."
		),
	},
	{
		"num": 9,
		"act": 2,
		"act_name": "ATO II",
		"title": "Arquivos do Bastiao Quebrado",
		"region": "bastiao_quebrado",
		"done_flag": "caldris_notes",
		"summary": (
			"Recupere os cadernos cifrados de Sir Caldris e descubra o "
			+ "Subsolo Proibido onde o segredo de Lorian dorme."
		),
	},
	{
		"num": 10,
		"act": 3,
		"act_name": "ATO III",
		"title": "Cerco a Forja de Ferro",
		"region": "forja_ferro",
		"done_flag": "eclipse_ambush",
		"summary": (
			"Invada a cidadela industrial da Ordem do Eclipse, enfrente "
			+ "a revelacao do Selo Rubi em Vesper e o sequestro de Lorian."
		),
	},
	{
		"num": 11,
		"act": 3,
		"act_name": "ATO III",
		"title": "Ecos de Theron no Pico",
		"region": "trono_brumas",
		"done_flag": "q11_done",
		"summary": (
			"Suba ao Trono das Brumas e testemunhe nas estelas como os "
			+ "Sete Sabios traíram seu aliado draconico ha mil anos."
		),
	},
	{
		"num": 12,
		"act": 3,
		"act_name": "ATO III",
		"title": "O Pacto do Chifre Quebrado",
		"region": "trono_brumas",
		"done_flag": "solvyrn_met",
		"summary": (
			"Ouca a confissao de Solvyrn, o Asas-de-Cinza, sobre o Olho "
			+ "Core de Aldric e desperte plenamente o Terceiro Despertar."
		),
	},
	{
		"num": 13,
		"act": 4,
		"act_name": "ATO IV",
		"title": "As Tres Silabas da Mortalidade",
		"region": "canion_nevoas",
		"done_flag": "canion_done",
		"summary": (
			"Reencontre Sir Caldris no Canion das Nevoas e conquiste MOR, "
			+ "THAL e VAER dos Guardioes da Voz."
		),
	},
	{
		"num": 14,
		"act": 4,
		"act_name": "ATO IV",
		"title": "Julgamento do Selo Rubi",
		"region": "limiar_cinzas",
		"done_flag": "vesper_resolved",
		"summary": (
			"Em Limiar das Cinzas, decida o destino de Vesper: arriscar "
			+ "o ritual de libertacao ou cortar o elo do Eclipse a ferro."
		),
	},
	{
		"num": 15,
		"act": 4,
		"act_name": "ATO IV",
		"title": "O Conselho da Tregua",
		"region": "limiar_cinzas",
		"done_flag": "solvyrn_resolved",
		"summary": (
			"Exponha a mentira da Torre diante de Lyra, Varek e Aldric "
			+ "e decida se Solvyrn vive ou se a era dos dragoes termina."
		),
	},
	{
		"num": 16,
		"act": 5,
		"act_name": "ATO V",
		"title": "Bastidor das Sete Coroas",
		"region": "cidadela_eclipse",
		"done_flag": "cidadela_done",
		"summary": (
			"Atravesse a Cidadela Interna do Eclipse e quebre a barreira "
			+ "das Sete Coroas para abrir passagem a vanguarda aliada."
		),
	},
	{
		"num": 17,
		"act": 5,
		"act_name": "ATO V",
		"title": "Acerto de Contas na Fenda",
		"region": "fenda_vestigio",
		"done_flag": "vaelor_defeated",
		"summary": (
			"Destrua o Golem da Furia e encare Vaelor, o Mascara-Carmesim, "
			+ "vingando a noite do Reator Norte."
		),
	},
	{
		"num": 18,
		"act": 5,
		"act_name": "ATO V",
		"title": "Altar da Eternidade",
		"region": "altar_eternidade",
		"done_flag": "valkharon_defeated",
		"summary": (
			"Ancore a alma de Lorian com Elara e Kora e derrube Valkharon "
			+ "com a Palavra da Mortalidade."
		),
	},
]

const SIDE_QUESTS: Array[Dictionary] = [
	{
		"id": "q01",
		"title": "Estilhacos sob a Neve",
		"act": 0,
		"region": "vigilia_norte",
		"giver": "Kaelen / Memorial",
		"summary": "Inspecione a Cratera do Reator Norte e recupere o relicario da familia.",
		"xp": 95,
		"core": 60,
		"reward_trait": "",
		"prereq_flag": "",
		"done_flag": "q01_done",
	},
	{
		"id": "q02",
		"title": "A Veia Congelada",
		"act": 1,
		"region": "geada_rubra",
		"giver": "Capataz Doran",
		"summary": "Neutralize os espectros que cercam a galeria leste e apure a radiacao.",
		"xp": 130,
		"core": 85,
		"reward_trait": "",
		"prereq_flag": "",
		"done_flag": "q02_done",
	},
	{
		"id": "q03",
		"title": "Sangue e Areia em Noctis",
		"act": 2,
		"region": "dunas_clamor",
		"giver": "Desertor Imperial",
		"summary": "Decida o destino dos operarios fugitivos das torres de extracao de Varek.",
		"xp": 180,
		"core": 100,
		"reward_trait": "disciplina_noctis",
		"prereq_flag": "act1_done",
		"done_flag": "q03_done",
	},
	{
		"id": "q04",
		"title": "Lente Rachada de Vesper",
		"act": 2,
		"region": "dunas_clamor",
		"giver": "Vesper",
		"summary": "Apos o resgate, ajude Vesper a calibrar o prisma de ressonancia Core.",
		"xp": 190,
		"core": 90,
		"reward_trait": "olho_prisma_vesper",
		"prereq_flag": "vesper_bonded",
		"done_flag": "q04_done",
	},
	{
		"id": "q05",
		"title": "As Raizes que Choram",
		"act": 2,
		"region": "selva_lamento",
		"giver": "Chanceler Lyra / Elara",
		"summary": "Desmascare o contrabando de seiva draconica ligado ao Senado de Solaria.",
		"xp": 190,
		"core": 110,
		"reward_trait": "harmonia_solaria",
		"prereq_flag": "act1_done",
		"done_flag": "q05_done",
	},
	{
		"id": "q06",
		"title": "Divida de Laminas Gemeas",
		"act": 2,
		"region": "porto_brasa",
		"giver": "Kora",
		"summary": "Encare o corsario Draven no cais leste e encerre o passado sombrio de Kora.",
		"xp": 210,
		"core": 130,
		"reward_trait": "",
		"prereq_flag": "porto_dock_scene",
		"done_flag": "q06_done",
	},
	{
		"id": "q07",
		"title": "Os Sonhos do Rei sem Nome",
		"act": 2,
		"region": "subsolo_bastiao",
		"giver": "Lorian",
		"summary": "Desca ao Subsolo do Bastiao com Lorian e revele a origem dos tanques clonais.",
		"xp": 250,
		"core": 140,
		"reward_trait": "juramento_cais",
		"prereq_flag": "porto_dock_scene",
		"done_flag": "q07_done",
	},
	{
		"id": "q08",
		"title": "O Ultimo Trem da Concordia",
		"act": 2,
		"region": "bastiao_quebrado",
		"giver": "Terminal Ferroviario",
		"summary": "Reative o registro ferroviario da Era Honoravel no Bastiao Quebrado.",
		"xp": 195,
		"core": 115,
		"reward_trait": "",
		"prereq_flag": "act1_done",
		"done_flag": "q08_done",
	},
	{
		"id": "q09",
		"title": "Sabotagem nas Fornalhas",
		"act": 3,
		"region": "forja_ferro",
		"giver": "Ferreiro Cativo",
		"summary": "Liberte os artesaos presos pela Ordem do Eclipse e desligue a caldeira rubi.",
		"xp": 260,
		"core": 150,
		"reward_trait": "",
		"prereq_flag": "caldris_notes",
		"done_flag": "q09_done",
	},
	{
		"id": "q10",
		"title": "Cinzas do Juramento de Elara",
		"act": 3,
		"region": "trono_brumas",
		"giver": "Elara",
		"summary": "Apoie Elara apos descobrir a mentira fundadora da Torre dos Sabios.",
		"xp": 240,
		"core": 120,
		"reward_trait": "",
		"prereq_flag": "forja_done",
		"done_flag": "q10_done",
	},
	{
		"id": "q11",
		"title": "Memorias de Theron no Pico",
		"act": 3,
		"region": "trono_brumas",
		"giver": "Estelas do Pico",
		"summary": "Ative as 3 Estelas do Eco de Theron e encare a memoria do Primeiro Sabio.",
		"xp": 280,
		"core": 160,
		"reward_trait": "penitencia_cinza",
		"prereq_flag": "forja_done",
		"done_flag": "q11_done",
	},
	{
		"id": "q12",
		"title": "O Antidoto de Cristal",
		"act": 4,
		"region": "raizes_submersas",
		"giver": "Sir Caldris",
		"summary": "Colete seiva pura nas Raizes Submersas para conter a cristalizacao de Caldris.",
		"xp": 320,
		"core": 180,
		"reward_trait": "memoria_cristal",
		"prereq_flag": "caldris_met",
		"done_flag": "q12_done",
	},
	{
		"id": "q13",
		"title": "Ecos do Selo Rubi",
		"act": 4,
		"region": "limiar_cinzas",
		"giver": "Vesper",
		"summary": "Se Vesper foi salva, ajude-a a purgar os residuos mentais de Vaelor.",
		"xp": 290,
		"core": 150,
		"reward_trait": "",
		"prereq_flag": "vesper_resolved",
		"done_flag": "q13_done",
	},
	{
		"id": "q14",
		"title": "Desertores da Ordem do Eclipse",
		"act": 5,
		"region": "cidadela_eclipse",
		"giver": "Acolito Arrependido",
		"summary": "Interrogue um sobrevivente da equipe de Vaelor no Reator Norte.",
		"xp": 330,
		"core": 175,
		"reward_trait": "",
		"prereq_flag": "solvyrn_resolved",
		"done_flag": "q14_done",
	},
	{
		"id": "q15",
		"title": "O Tratado das Tres Bandeiras",
		"act": 4,
		"region": "limiar_cinzas",
		"giver": "Conselho da Tregua",
		"summary": "Medie a tregua final entre Lyra, Varek e Aldric para unir os exercitos.",
		"xp": 340,
		"core": 200,
		"reward_trait": "",
		"prereq_flag": "solvyrn_resolved",
		"done_flag": "q15_done",
	},
	{
		"id": "q16",
		"title": "As Sete Estelas da Concordia",
		"act": 5,
		"region": "fenda_vestigio",
		"giver": "Arquivo Vivo",
		"summary": "Reuna ao menos 12 entradas do Codice de Lore espalhadas por Vaelareth.",
		"xp": 400,
		"core": 260,
		"reward_trait": "",
		"prereq_flag": "",
		"done_flag": "q16_done",
	},
	{
		"id": "q17",
		"title": "O Rosario de Porto Brasa",
		"act": 5,
		"region": "fenda_vestigio",
		"giver": "Elara & Kora",
		"summary": "Realize a vigilia final com os aliados na Fenda para ancorar Lorian.",
		"xp": 350,
		"core": 180,
		"reward_trait": "",
		"prereq_flag": "solvyrn_resolved",
		"done_flag": "q17_done",
	},
	{
		"id": "q18",
		"title": "Provas do Terceiro Despertar",
		"act": 5,
		"region": "cidadela_eclipse",
		"giver": "Altar das Sete Coroas",
		"summary": "Sobreviva a Prova das Sete Coroas na Cidadela do Eclipse.",
		"xp": 420,
		"core": 240,
		"reward_trait": "",
		"prereq_flag": "solvyrn_resolved",
		"done_flag": "q18_done",
	},
]

const ELITE_HUNTS: Array[Dictionary] = [
	{
		"id": "hunt_01",
		"name": "Vorag, Carcereiro da Cratera",
		"region": "geada_rubra",
		"act": 2,
		"xp": 180,
		"core": 110,
	},
	{
		"id": "hunt_02",
		"name": "Colosso Escaravelho MK-IV",
		"region": "dunas_clamor",
		"act": 2,
		"xp": 210,
		"core": 125,
	},
	{
		"id": "hunt_03",
		"name": "Micelio-Rei Sussurrante",
		"region": "selva_lamento",
		"act": 2,
		"xp": 220,
		"core": 130,
	},
	{
		"id": "hunt_04",
		"name": "Lamina-Negra Draven",
		"region": "porto_brasa",
		"act": 2,
		"xp": 230,
		"core": 140,
	},
	{
		"id": "hunt_05",
		"name": "Unidade Zero de Caldris",
		"region": "subsolo_bastiao",
		"act": 2,
		"xp": 260,
		"core": 160,
	},
	{
		"id": "hunt_06",
		"name": "Forjador-Chefe Ignivar",
		"region": "forja_ferro",
		"act": 3,
		"xp": 290,
		"core": 175,
	},
	{
		"id": "hunt_07",
		"name": "Eco de Theron, Primeiro Sabio",
		"region": "trono_brumas",
		"act": 3,
		"xp": 320,
		"core": 195,
	},
	{
		"id": "hunt_08",
		"name": "Hidra das Brumas Abissais",
		"region": "raizes_submersas",
		"act": 4,
		"xp": 360,
		"core": 220,
	},
	{
		"id": "hunt_09",
		"name": "Arauto das Sete Coroas",
		"region": "cidadela_eclipse",
		"act": 5,
		"xp": 420,
		"core": 260,
	},
]


static func get_current_chapter(flags: Dictionary) -> Dictionary:
	for ch: Dictionary in MAIN_CHAPTERS:
		var df: String = str(ch.get("done_flag", ""))
		if df == "rune_word_learned":
			if not (bool(flags.get(df, false)) or GameManager.rune_word_learned):
				return ch
		elif not bool(flags.get(df, false)):
			return ch
	return MAIN_CHAPTERS[MAIN_CHAPTERS.size() - 1]


static func get_side_quest(quest_id: String) -> Dictionary:
	for q: Dictionary in SIDE_QUESTS:
		if str(q.get("id", "")) == quest_id:
			return q
	return {}


static func get_elite_hunt(hunt_id: String) -> Dictionary:
	for h: Dictionary in ELITE_HUNTS:
		if str(h.get("id", "")) == hunt_id:
			return h
	return {}


static func get_region_pending_quests(
	region_id: String, quest_states: Dictionary, flags: Dictionary
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in SIDE_QUESTS:
		if str(q.get("region", "")) != region_id:
			continue
		var qid: String = str(q.get("id", ""))
		var df: String = str(q.get("done_flag", ""))
		if str(quest_states.get(qid, "")) == "completed" or bool(flags.get(df, false)):
			continue
		var pre: String = str(q.get("prereq_flag", ""))
		if pre.is_empty() or bool(flags.get(pre, false)):
			out.append(q)
	return out
