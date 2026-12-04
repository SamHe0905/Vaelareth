class_name DialogueActsEarly
extends RefCounted


static func prologue_opening() -> Array[Dictionary]:
	return [
		{
			"speaker": "Memoria — Reator Norte (12 Anos Atras)",
			"portrait": "vaelor",
			"text": (
				"Fumaca vermelha engole o ceu de Geada Rubra. Entre os "
				+ "destrocos do Setor 3, um vulto de mascara carmesim ergue "
				+ "um Nucleo partido antes da segunda explosao."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"(Acorda ofegante junto a fogueira da Vigilia Norte, levando "
				+ "a mao a cicatriz quente no rosto.) De novo aquele sonho... "
				+ "doze anos e a Torre continua chamando aquilo de acidente."
			),
		},
		{
			"speaker": "Lorian",
			"portrait": "lorian",
			"text": (
				"Outro pesadelo, Kaelen? Voce apertou o cabo da arma dormindo. "
				+ "Elara e Kora ja estao no patio — e Aldric recebeu emissarios "
				+ "de Solaria e Noctis esta manha. O clima esta tenso."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Solaria e Noctis disputando as minas de Geada Rubra outra vez... "
				+ "Como respondo a Lorian antes de irmos ao patio?"
			),
			"choices": [
				{
					"id": "pro_wake_truth",
					"label": "Eu vi uma mascara nas chamas do Reator, Lorian.",
					"req_trait": "cicatriz_reator",
					"affinity": {"char": "lorian", "val": 12},
					"xp": 25,
					"set_flag": "lorian_knows_scar",
				},
				{
					"id": "pro_wake_calm",
					"label": "Fico bem. E voce — ainda sonha com aquela coroa?",
					"req_trait": "coracao_compassivo",
					"affinity": {"char": "lorian", "val": 15},
					"xp": 25,
				},
				{
					"id": "pro_wake_duty",
					"label": "Vamos focar na patrulha. A neve esta estranha hoje.",
					"affinity": {"char": "lorian", "val": 6},
					"xp": 15,
				},
			],
		},
	]


static func prologue_companions_talk(npc_id: String) -> Array[Dictionary]:
	if npc_id == "lorian_pro":
		return [
			{
				"speaker": "Lorian",
				"portrait": "lorian",
				"text": (
					"Cresci nos claustros da Torre sem lembrar de nada antes "
					+ "dos oito anos. Elara diz que fui um orfao resgatado, "
					+ "mas todo Nucleo perto de mim parece... sussurrar meu nome."
				),
			},
			{
				"speaker": "Lorian",
				"portrait": "lorian",
				"text": (
					"Quando chegarmos a Porto Brasa com o comboio, prometo que "
					+ "nao vou deixar os Sabios decidirem tudo sobre nos dois."
				),
			},
		]
	if npc_id == "elara_pro":
		return [
			{
				"speaker": "Elara",
				"portrait": "elara",
				"text": (
					"Deixe-me checar o estabilizador no seu braco, Kaelen. "
					+ "Os reatores das cidades dependem dos veios do Norte, mas "
					+ "algo na mina de Geada Rubra esta invertendo a polaridade."
				),
			},
			{
				"speaker": "Elara",
				"portrait": "elara",
				"text": (
					"Jurei proteger Lorian e honrar os Sete Sabios... mas confesso "
					+ "que ate eu estou com medo desta expedicao. Prometa voltar inteiro."
				),
				"choices": [
					{
						"id": "pro_elara_tech",
						"label": "Os picos lembram uma ressonancia biologica, nao mineral.",
						"req_trait": "mente_analitica",
						"affinity": {"char": "elara", "val": 14},
						"xp": 30,
					},
					{
						"id": "pro_elara_vow",
						"label": "Cuide de Lorian no comboio. Eu resolvo a mina.",
						"affinity": {"char": "elara", "val": 10},
						"xp": 20,
					},
				],
			},
		]
	if npc_id == "emissaries_pro":
		return [
			{
				"speaker": "Emissaria de Solaria",
				"portrait": "lyra",
				"text": (
					"A Chanceler Lyra exige que a Torre limite a extracao de "
					+ "Nucleo no Norte! A ganancia do Imperio de Noctis esta "
					+ "despertando o que dormia sob o gelo!"
				),
			},
			{
				"speaker": "Legado de Noctis",
				"portrait": "varek",
				"text": (
					"Discurso facil para quem vive nas florestas quentes de "
					+ "Solaria! O Alto-Comandante Varek nao deixara o povo de "
					+ "Noctis congelar por causa de supersticoes sobre dragoes!"
				),
			},
			{
				"speaker": "Sabio Aldric",
				"portrait": "aldric",
				"text": (
					"Basta! A Torre dos Sabios preserva o equilibrio de "
					+ "Vaelareth ha mil anos. Kaelen verificara a anomalia em "
					+ "Geada Rubra e trara fatos — nao panico."
				),
			},
		]
	return [
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Ei, novato da cicatriz! Antes de encarar aquela cratera ao "
				+ "norte, lembra do basico: combo [J], dash [K] pra cruzar "
				+ "golpes e suas Skills Ativas [U / I] quando tiver Forca."
			),
		},
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Abra seu Grimorio com [TAB] sempre que subir de nivel: gastar "
				+ "Pontos de Habilidade (SP) e combinar Tracos faz a diferenca "
				+ "entre voltar num brinde em Porto Brasa ou virar cinza!"
			),
			"choices": [
				{
					"id": "pro_kora_steel",
					"label": "Nao sou novato, Kora. Mostre os automatons de treino.",
					"req_trait": "sangue_ferro",
					"affinity": {"char": "kora", "val": 14},
					"xp": 30,
				},
				{
					"id": "pro_kora_thanks",
					"label": "Anotado. Vou testar minhas Skills na cratera agora.",
					"affinity": {"char": "kora", "val": 10},
					"xp": 20,
				},
			],
		},
	]


static func prologue_crater_discovery() -> Array[Dictionary]:
	return [
		{
			"speaker": "Memorial do Reator Norte",
			"portrait": "kaelen",
			"text": (
				"Sob o gelo vitrificado, Kaelen encontra o relicario de sua "
				+ "mae... e uma fivela de aco vinho com o emblema de uma "
				+ "mascara partida. A explosao foi criminosa."
			),
		},
		{
			"speaker": "Sabio Aldric",
			"portrait": "aldric",
			"text": (
				"(Aproximando-se com expressao grave.) Voce neutralizou a "
				+ "fenda da cratera... Agora siga para a vila de Geada Rubra. "
				+ "Lorian, Elara e Kora escoltarao o comboio ate Porto Brasa."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Esta fivela estava na cratera, Aldric. Alguem matou minha "
				+ "familia de proposito — e o rastro leva direto a mina de "
				+ "Geada Rubra. Nao vou parar ate saber o nome dele."
			),
		},
	]


static func act1_doran_quest(completed: bool, ready_turnin: bool) -> Array[Dictionary]:
	if completed:
		return [
			{
				"speaker": "Capataz Doran",
				"portrait": "aldric",
				"text": (
					"Os mineiros do turno leste voltaram as familias gracas a "
					+ "voce, Kaelen. Se a Torre nao nos protege, ao menos um "
					+ "batedor do Norte lembra de onde veio."
				),
			},
		]
	if ready_turnin:
		return [
			{
				"speaker": "Capataz Doran",
				"portrait": "aldric",
				"text": (
					"Voce limpou os espectros da galeria! Escute: antes de "
					+ "desaparecer, Sir Caldris me entregou mapas secretos de "
					+ "radiacao. Aldric mandou queima-los, mas guardei uma copia."
				),
			},
			{
				"speaker": "Kaelen",
				"portrait": "kaelen",
				"text": (
					"Aldric mandou esconder o risco dos mineiros?! Guarde seu "
					+ "povo longe do tunel norte, Doran. Vou encarar o Muro Runico."
				),
			},
		]
	return [
		{
			"speaker": "Capataz Doran",
			"portrait": "aldric",
			"text": (
				"Batedor Kaelen! Tres dos meus homens ficaram presos na ala "
				+ "leste quando o gelo comecou a cantar. Os espectros estao "
				+ "agressivos e a Torre so nos mandou manter a cota de minerio!"
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Vou derrubar os espectros que cercam a vila e liberar a "
				+ "galeria para voces recuarem em seguranca."
			),
		},
	]


static func act2_noctis_deserters(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Operario das Dunas",
				"portrait": "varek",
				"text": (
					"A areia esfriou um pouco desde sua passagem, batedor. "
					+ "Nunca esqueceremos como voce nos tratou sob o sol de Noctis."
				),
			},
		]
	return [
		{
			"speaker": "Operario Desertor de Noctis",
			"portrait": "varek",
			"text": (
				"Por favor, nao chame o Alto-Comandante Varek! Nossos pulmoes "
				+ "estao queimando com o po de Nucleo das torres. So queremos "
				+ "alcacar um navio civil em Porto Brasa!"
			),
			"choices": [
				{
					"id": "q03_shelter",
					"label": "Passem pelo portal comigo ate Porto Brasa (Empatia).",
					"req_trait": "coracao_compassivo",
					"affinity": {"char": "lyra", "val": 12},
					"xp": 60,
				},
				{
					"id": "q03_negotiate",
					"label": "Vou exigir de Varek turnos seguros sem entregar voces.",
					"affinity": {"char": "varek", "val": 10},
					"xp": 50,
				},
				{
					"id": "q03_strict",
					"label": "As cidades de Noctis congelam sem esta torre. Voltem.",
					"req_trait": "sangue_ferro",
					"affinity": {"char": "varek", "val": 16},
					"xp": 50,
				},
			],
		},
	]


static func act2_solaria_conspiracy(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Chanceler Lyra de Solaria",
				"portrait": "lyra",
				"text": (
					"Prendi os agentes do Senador Malrik gracas as provas que "
					+ "voce trouxe. Solaria nao pode pregar virtude enquanto "
					+ "lucra nas sombras com o Eclipse."
				),
			},
		]
	return [
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": (
				"Kaelen! Encontrei caixas com o selo do Senado de Solaria "
				+ "vazando seiva draconica para contrabandistas de manto vinho. "
				+ "Nem a Republica esta limpa!"
			),
		},
		{
			"speaker": "Chanceler Lyra de Solaria",
			"portrait": "lyra",
			"text": (
				"Impossivel... Malrik estava financiando a Ordem do Eclipse?! "
				+ "Kaelen, purifique o santuario e traga os registros de carga. "
				+ "Preciso cortar essa podridao antes que a guerra comece."
			),
			"choices": [
				{
					"id": "q05_expose",
					"label": "A verdade salva mais vidas que a propaganda, Lyra.",
					"affinity": {"char": "lyra", "val": 14},
					"xp": 45,
				},
				{
					"id": "q05_analyze",
					"label": "Os frascos usam a mesma frequencia dos reatores de Noctis.",
					"req_trait": "mente_analitica",
					"affinity": {"char": "elara", "val": 14},
					"xp": 55,
				},
			],
		},
	]


static func act2_kora_draven_intro() -> Array[Dictionary]:
	return [
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Pare ai, Draven! Cinco anos escondido depois de vender nossa "
				+ "tripulacao no Mar das Cinzas... e agora contrabandeando "
				+ "cativos para a Ordem do Eclipse em Porto Brasa?!"
			),
		},
		{
			"speaker": "Lamina-Negra Draven",
			"portrait": "vaelor",
			"text": (
				"Sempre sentimental, Kora. Vaelor paga melhor que qualquer "
				+ "nacao — e esse seu batedor da Torre vai virar isca de vulcao!"
			),
		},
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Fique de olho no flanco, Kaelen! Hoje eu quito minha divida "
				+ "de sangue de uma vez por todas!"
			),
		},
	]


static func act2_subsolo_lorian_reveal() -> Array[Dictionary]:
	return [
		{
			"speaker": "Lorian",
			"portrait": "lorian",
			"text": (
				"Kaelen... olhe os tanques de vidro numerados de 01 a 04... "
				+ "O rosto dentro dos registros holograficos e o MEU rosto. "
				+ "Eu nao nasci. Eu fui cultivado como receptaculo de Valkharon?!"
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Caldris escreveu que voce desenvolveu alma e consciencia "
				+ "proprias — por isso ele o escondeu da Torre e confiou voce "
				+ "a Elara. Um tanque de vidro nao define quem voce e, Lorian!"
			),
			"choices": [
				{
					"id": "q07_brother",
					"label": "Voce e meu irmao de armas, Lorian. Ninguem vai te levar.",
					"affinity": {"char": "lorian", "val": 20},
					"xp": 60,
				},
				{
					"id": "q07_abyss",
					"label": "Eu tambem carrego a Voz no sangue. Vamos quebrar esse destino.",
					"req_trait": "pacto_abissal",
					"affinity": {"char": "lorian", "val": 22},
					"xp": 75,
				},
			],
		},
	]
