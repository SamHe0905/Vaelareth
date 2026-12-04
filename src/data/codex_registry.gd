class_name CodexRegistry
extends RefCounted

const CHARACTERS: Array[Dictionary] = [
	{
		"id": "kaelen",
		"name": "Kaelen",
		"portrait": "kaelen",
		"role": "Batedor da Torre / Portador do 3o Despertar",
		"origin": "Setor 3 do Reator Norte (Geada Rubra).",
		"flaw": "Culpa de sobrevivente e impulsividade diante de segredos institucionais.",
		"conflict": "Escolher entre vinganca contra Vaelor ou proteger os vivos de Vaelareth.",
		"arc_early": "Busca a verdade sobre a noite que levou sua familia ha doze anos.",
		"arc_mid": "Descobre a mentira da Torre e se torna ponte entre nacoes rivais.",
		"arc_late": "Sustenta a Palavra da Mortalidade sem repetir a hipocrisia dos Sabios.",
	},
	{
		"id": "lorian",
		"name": "Lorian",
		"portrait": "lorian",
		"role": "Pupilo da Torre / O Rei de Duas Faces",
		"origin": "Claustros internos da Torre (sem memorias antes dos 8 anos).",
		"flaw": "Medo profundo de nao possuir identidade propria nem livre-arbitrio.",
		"conflict": "Sente a Voz de Valkharon pulsar em seu sangue perto de Nucleos.",
		"arc_early": "Amigo leal de Kaelen no Posto Norte e no cais de Porto Brasa.",
		"arc_mid": "Descobre os tanques clonais no Subsolo e e sequestrado por Vaelor.",
		"arc_late": "Luta contra a coroa abissal ancorado pela promessa de Porto Brasa.",
	},
	{
		"id": "elara",
		"name": "Elara",
		"portrait": "elara",
		"role": "Guardia do Juramento / Ex-Acolita",
		"origin": "Mosteiro dos Sete Sabios, criada ao lado de Lorian.",
		"flaw": "Rigidez moral e tendencia a carregar sozinha a responsabilidade pelos outros.",
		"conflict": "A fe nos Sabios desaba ao descobrir o Pacto do Chifre Quebrado.",
		"arc_early": "Estabiliza os bracos runicos e defende o juramento da Torre.",
		"arc_mid": "Encara a corrupcao de Solaria e a hipocrisia de Aldric.",
		"arc_late": "Troca a obediencia cega por lealdade inabalavel aos amigos.",
	},
	{
		"id": "kora",
		"name": "Kora",
		"portrait": "kora",
		"role": "Veterana das Laminas Gemeas",
		"origin": "Ilha vulcanica de Porto Brasa, ex-capita corsaria.",
		"flaw": "Esconde remorso pela perda de sua antiga tripulacao atras de sarcasmo.",
		"conflict": "Evita lacos permanentes ate rever seu ex-capitao servindo ao Eclipse.",
		"arc_early": "Treina Kaelen na Vigilia Norte e escolta o comboio ate Porto Brasa.",
		"arc_mid": "Acerta contas com Draven e assume o papel de irma mais velha do grupo.",
		"arc_late": "Comanda a linha de frente mortal na Fenda do Vestigio.",
	},
	{
		"id": "vesper",
		"name": "Vesper",
		"portrait": "vesper",
		"role": "Prodigio de Engenharia Core",
		"origin": "Orfa genial das forjas de Noctis recrutada pela Torre.",
		"flaw": "Arrogancia intelectual que a fez subestimar a armadilha de Vaelor.",
		"conflict": "Carrega o Selo Rubi no cortex, transformando sua mente em arma.",
		"arc_early": "Salva Kaelen de uma sobrecarga nas Dunas queimando sua Core Lens.",
		"arc_mid": "E forcada a trair o grupo na Forja de Ferro sob comando de Vaelor.",
		"arc_late": "Se liberta em Limiar das Cinzas, sabota o escudo de Vaelor na Fenda.",
	},
	{
		"id": "aldric",
		"name": "Sabio Aldric",
		"portrait": "aldric",
		"role": "Patriarca da Torre dos Sabios",
		"origin": "Guardião secular do Olho Core forjado do chifre de Solvyrn.",
		"flaw": "Sacrifica a verdade e vidas individuais em nome de estabilidade fria.",
		"conflict": "Sabe que revelar o Pacto do Chifre pode destruir a propria Torre.",
		"arc_early": "Envia Kaelen a Geada Rubra ocultando a relacao com o Reator Norte.",
		"arc_mid": "Tenta manter a hegemonia da Torre no Conselho de Porto Brasa.",
		"arc_late": "Confrontado pela verdade no Conselho da Tregua, encara seu legado.",
	},
	{
		"id": "lyra",
		"name": "Chanceler Lyra",
		"portrait": "lyra",
		"role": "Lider da Republica de Solaria",
		"origin": "Senado de Solaria, defensora da regulacao dos reatores.",
		"flaw": "Idealismo politico que demora a enxergar corrupcao no proprio Senado.",
		"conflict": "Equilibrar preservacao ecologica sem deixar Solaria vulneravel a Noctis.",
		"arc_early": "Defende a Selva do Lamento contra o avanco militar de Varek.",
		"arc_mid": "Enfrenta senadores corruptos que vendem seiva de Nucleo ao Eclipse.",
		"arc_late": "Luta para poupar Solvyrn e selar o Tratado da Aurora.",
	},
	{
		"id": "varek",
		"name": "Alto-Cmdt. Varek",
		"portrait": "varek",
		"role": "Lider do Imperio de Noctis",
		"origin": "Fronteiras aridas de Noctis, sobrevivente do Inverno de Cinzas.",
		"flaw": "Pragmatismo implacavel que trata desertores e dragoes sem misericordia.",
		"conflict": "Sem extracao agressiva de Nucleo, as cidades de Noctis morrem de frio.",
		"arc_early": "Supervisiona as torres das Dunas e testa a fibra de Kaelen.",
		"arc_mid": "Oferece forca militar brutal contra o despertar draconico.",
		"arc_late": "Exige o fim da era dos dragoes, mas respeita quem prova coragem.",
	},
	{
		"id": "caldris",
		"name": "Sir Caldris",
		"portrait": "caldris",
		"role": "Arquiteto Perdido do 3o Despertar",
		"origin": "Antigo pesquisador-chefe da Torre que fugiu com arquivos proibidos.",
		"flaw": "Obsessao cientifica que cristalizou metade de seu proprio corpo.",
		"conflict": "Tenta criar uma cura energetica antes que o cristal alcance seu coracao.",
		"arc_early": "Deixa registros cifrados em Geada Rubra e no Bastiao Quebrado.",
		"arc_mid": "Seus cadernos revelam a existencia de Solvyrn e da Forja de Ferro.",
		"arc_late": "Guia Kaelen a MOR-THAL-VAER e, se salvo nas Raizes, apoia o Ato V.",
	},
	{
		"id": "vaelor",
		"name": "Vaelor",
		"portrait": "vaelor",
		"role": "O Mascara-Carmesim / Executor do Eclipse",
		"origin": "Ex-Inquisidor da Torre marcado pela fissura primordial.",
		"flaw": "Niilismo fanatico que confunde destruicao total com purificacao.",
		"conflict": "Provocou o Reator Norte para provar que a Voz sobrevive nos mortais.",
		"arc_early": "Figura sombria nas memorias queimadas de Kaelen.",
		"arc_mid": "Ativa o Selo Rubi em Vesper e sequestra Lorian na Forja de Ferro.",
		"arc_late": "Enfrenta sua propria criacao — Kaelen — na Fenda do Vestigio.",
	},
	{
		"id": "solvyrn",
		"name": "Solvyrn",
		"portrait": "solvyrn",
		"role": "O Asas-de-Cinza / Dragao Penitente",
		"origin": "Irmao rebelde de Valkharon que ajudou Theron ha mil anos.",
		"flaw": "Carrega mil anos de luto e desconfianca silenciosa no pico nevado.",
		"conflict": "Foi traido pelos mortais que salvou no Pacto do Chifre Quebrado.",
		"arc_early": "Lenda apagada dos livros oficiais da Torre dos Sabios.",
		"arc_mid": "Desperta o 3o Despertar pleno em Kaelen no Trono das Brumas.",
		"arc_late": "Seu destino no Conselho define o futuro de dragoes e mortais.",
	},
	{
		"id": "valkharon",
		"name": "Valkharon",
		"portrait": "valkharon",
		"role": "O Devorador de Nucleos / Dragao Primordial",
		"origin": "Alma imortal aprisionada pela Concordia de Ferro ha um milenio.",
		"flaw": "Furia cosmica incapaz de distinguir inocentes dos seus carcereiros.",
		"conflict": "Reivindica a Voz roubada em cada reator de Vaelareth.",
		"arc_early": "Eco distante despertado pelas fissuras de Geada Rubra.",
		"arc_mid": "Manipula a Ordem do Eclipse para preparar o receptaculo Lorian.",
		"arc_late": "Rompe o Altar da Eternidade ate encarar a Palavra da Mortalidade.",
	},
]

const LORE_ENTRIES: Array[Dictionary] = [
	{
		"id": "codex_01",
		"title": "Nota #42: A Mentira do Nucleo",
		"region": "geada_rubra",
		"speaker": "Registro de Sir Caldris",
		"portrait": "caldris",
		"lines": [
			"Nota #42: Os arquivos da Torre mentem. A Tecnologia de Nucleo "
			+ "nao nasce do solo — ela e engenharia reversa da Voz dos dragoes.",
			"Ate o reator-matriz da Torre foi forjado com um chifre quebrado. "
			+ "No Reator Norte, alguem sob mascara carmesim partiu o nucleo de proposito.",
		],
	},
	{
		"id": "codex_02",
		"title": "Diario da Vigilia Norte",
		"region": "vigilia_norte",
		"speaker": "Arquivo do Posto Norte",
		"portrait": "aldric",
		"lines": [
			"Relatorio #09 — Setor 3 do Reator Norte: Nove casas reduzidas a "
			+ "vidro negro. Apenas um garoto sobreviveu com queimadura runica no rosto.",
			"Ordem da Torre dos Sabios: arquivar como 'falha mineral' e "
			+ "recrutar o sobrevivente Kaelen sob observacao discreta.",
		],
	},
	{
		"id": "codex_03",
		"title": "Cronica da Concordia de Ferro",
		"region": "vigilia_norte",
		"speaker": "Estela da Era Honoravel",
		"portrait": "caldris",
		"lines": [
			"Ha mil anos, a casta tecnocratica Concordia de Ferro construiu "
			+ "trens astrais e forjas capazes de dobrar montanhas.",
			"Sua ruina comecou quando tentaram acoplar a alma de Valkharon a "
			+ "um Reator Absoluto, desencadeando a Purga de Cinzas.",
		],
	},
	{
		"id": "codex_04",
		"title": "Anotacoes dos Mineiros de Geada",
		"region": "geada_rubra",
		"speaker": "Diario do Capataz Doran",
		"portrait": "kaelen",
		"lines": [
			"A neve ao redor do veio norte derreteu num circulo perfeito. "
			+ "Os picareteiros juram ouvir uma lingua antiga vibrando nas paredes.",
			"Pedimos ajuda a Solaria e Noctis, mas ambos so querem os "
			+ "cristais de Nucleo enquanto a vila congela.",
		],
	},
	{
		"id": "codex_05",
		"title": "Relatorio de Extracao — Noctis",
		"region": "dunas_clamor",
		"speaker": "Comando Imperial de Noctis",
		"portrait": "varek",
		"lines": [
			"Sem as tres torres das Dunas do Clamor, as fornalhas termicas "
			+ "da capital imperial apagam em quarenta dias.",
			"Alto-Comandante Varek ordenou turno dobrado mesmo diante dos "
			+ "automatons corrompidos: sobreviver custa aco e suor.",
		],
	},
	{
		"id": "codex_06",
		"title": "Caderno de Campo de Vesper",
		"region": "dunas_clamor",
		"speaker": "Anotacoes de Vesper",
		"portrait": "vesper",
		"lines": [
			"Minha Core Lens detectou harmonicos identicos no braco de Kaelen "
			+ "e nos tumulos draconicos. Ele nao usa um condutor — ele E o condutor.",
			"Nota pessoal: minhas enxaquecas voltaram desde a expedicao ao "
			+ "leste. Preciso recalibrar o prisma antes que alguem note.",
		],
	},
	{
		"id": "codex_07",
		"title": "Carta do Senado de Solaria",
		"region": "selva_lamento",
		"speaker": "Despacho Selado de Solaria",
		"portrait": "lyra",
		"lines": [
			"A Chanceler Lyra proibiu drenagem profunda na Selva do Lamento, "
			+ "mas o consorcio do Senador Malrik desvia seiva a meia-noite.",
			"Os compradores usam mantos cor de vinho e pagam em barras "
			+ "fundidas com marcas da antiga Forja de Ferro.",
		],
	},
	{
		"id": "codex_08",
		"title": "Hino das Raizes Bioluminescentes",
		"region": "selva_lamento",
		"speaker": "Inscricao Draconica Antiga",
		"portrait": "solvyrn",
		"lines": [
			"Antes das torres de pedra, as raizes do Lamento cantavam em "
			+ "unissono com os ventos do Trono das Brumas.",
			"Quando o primeiro reator mordeu o solo, a seiva azul chorou "
			+ "esporos de dor por trezentos invernos.",
		],
	},
	{
		"id": "codex_09",
		"title": "Cronicas do Cais de Porto Brasa",
		"region": "porto_brasa",
		"speaker": "Livro de Bordo de Kora",
		"portrait": "kora",
		"lines": [
			"Porto Brasa e o unico porto onde navios de Solaria e encouracados "
			+ "de Noctis ancoram sem disparar — porque o vulcao nao perdoa tolos.",
			"Aqui perdi minha antiga tripulacao para a traicao de Draven. "
			+ "Desta vez, nao vou virar as costas para quem luta comigo.",
		],
	},
	{
		"id": "codex_10",
		"title": "Oracao Quebrada de Elara",
		"region": "porto_brasa",
		"speaker": "Diario de Elara",
		"portrait": "elara",
		"lines": [
			"Desde crianca jurei proteger Lorian dentro da Torre. Os Sabios "
			+ "me disseram que ele era um orfao abencoado pela estrela.",
			"Mas quando Kaelen olha para Lorian, vejo a mesma sombra que "
			+ "eu tento negar ha dez anos: a Torre tem medo do que Lorian e.",
		],
	},
	{
		"id": "codex_11",
		"title": "Horario do Ultimo Trem",
		"region": "bastiao_quebrado",
		"speaker": "Terminal da Concordia",
		"portrait": "caldris",
		"lines": [
			"Linha 01 — Bastiao Quebrado -> Forja de Ferro: SUSPENSA HA 1000 ANOS.",
			"Ultima carga registrada: 'Sete cilindros de estase biologica e "
			+ "fragmento de chifre draconico para o projeto dos Sete Sabios'.",
		],
	},
	{
		"id": "codex_12",
		"title": "Protocolo Receptaculo #04",
		"region": "subsolo_bastiao",
		"speaker": "Terminal Proibido de Caldris",
		"portrait": "lorian",
		"lines": [
			"Tanques 01 a 03 falharam ao entrar em ressonancia. Tanque 04 "
			+ "('Lorian') desenvolveu consciencia plena e empatia humana.",
			"Recusei-me a entrega-lo ao conselho da Torre e o escondi no "
			+ "claustro sob cuidados de Elara. Que os deuses me perdoem.",
		],
	},
	{
		"id": "codex_13",
		"title": "Diario de Cristalizacao",
		"region": "subsolo_bastiao",
		"speaker": "Sir Caldris",
		"portrait": "caldris",
		"lines": [
			"Meu antebraco esquerdo endureceu em quartzo azul hoje. "
			+ "Manipular Nucleo puro sem a Voz consome a carne mortal.",
			"Se Kaelen encontrar este laboratorio, saiba: so a seiva das "
			+ "Raizes Submersas pode deter o processo.",
		],
	},
	{
		"id": "codex_14",
		"title": "Doutrina da Ordem do Eclipse",
		"region": "forja_ferro",
		"speaker": "Manifesto de Vaelor",
		"portrait": "vaelor",
		"lines": [
			"As nacoes bebem sangue draconico em canos de metal e chamam "
			+ "isso de progresso. A Torre e o maior parasita de todos.",
			"Quando Valkharon despertar no Receptaculo, o fogo devolvera o "
			+ "mundo ao silencio verdadeiro — sem hipocrisia, sem mestres.",
		],
	},
	{
		"id": "codex_15",
		"title": "Selo Rubi: Engenharia Mental",
		"region": "forja_ferro",
		"speaker": "Notas da Inquisicao",
		"portrait": "vesper",
		"lines": [
			"Sujeito Vesper capturada durante sondagem solitaria ha seis meses. "
			+ "Selo Rubi gravado em camada subconsciente; memoria apagada.",
			"Gatilho verbal: 'ECLIPSE: DESPERTAR SELO RUBI'. A culpa dela ao "
			+ "retomar consciencia tornara sua mente ainda mais facil de quebrar.",
		],
	},
	{
		"id": "codex_16",
		"title": "Estela I: A Rebeliao de Solvyrn",
		"region": "trono_brumas",
		"speaker": "Eco de Theron",
		"portrait": "solvyrn",
		"lines": [
			"Solvyrn desceu das nuvens e partiu as asas do proprio irmao "
			+ "Valkharon para impedir que a Purga de Cinzas extinguisse os mortais.",
			"Sem ele, os Sete Sabios teriam virado po antes do amanhecer.",
		],
	},
	{
		"id": "codex_17",
		"title": "Estela II: A Traicao do Chifre",
		"region": "trono_brumas",
		"speaker": "Eco de Theron",
		"portrait": "aldric",
		"lines": [
			"Apos a vitoria, tememos que Solvyrn um dia se voltasse contra "
			+ "nos. Enquanto dormia ferido, arrancamos seu chifre esquerdo.",
			"Dele forjamos o reator da Torre e o Olho Core dos patriarcas. "
			+ "Solvyrn acordou, olhou nos meus olhos... e partiu sem nos matar.",
		],
	},
	{
		"id": "codex_18",
		"title": "Estela III: O Legado do 3o Despertar",
		"region": "trono_brumas",
		"speaker": "Eco de Theron",
		"portrait": "kaelen",
		"lines": [
			"O Primeiro Despertar domina a lamina; o Segundo domina a Forca; "
			+ "o Terceiro harmoniza a Voz sem escravizar o dragao.",
			"Se um portador digno subir este pico, que pague a divida de "
			+ "sangue que os Sete Sabios covardemente esconderam.",
		],
	},
	{
		"id": "codex_19",
		"title": "Lexico da Palavra da Mortalidade",
		"region": "canion_nevoas",
		"speaker": "Santuario do Canion",
		"portrait": "caldris",
		"lines": [
			"MOR — Ruptura do Imortal. THAL — Finitude do Tempo. VAER — "
			+ "Queda dos Deuses. Nenhum dragao pode pronunciar sua propria morte.",
			"Apenas um mortal que conheceu a perda e a compaixao pode "
			+ "entoar MOR-THAL-VAER sem se desfazer em cinzas.",
		],
	},
	{
		"id": "codex_20",
		"title": "O Reator Vivo das Raizes",
		"region": "raizes_submersas",
		"speaker": "Registro de Sir Caldris",
		"portrait": "caldris",
		"lines": [
			"Aqui embaixo a seiva nao e roubada — ela flui em simbiose com "
			+ "o solo mineral. Esta e a prova de que Vaelareth pode sobreviver sem crueldade.",
			"Com este extrato, meu coracao aguentara ate o fim da guerra "
			+ "e ensinarei Solaria, Noctis e a Torre a reconstruirem sem sangue.",
		],
	},
	{
		"id": "codex_21",
		"title": "Confissao do Inquisidor",
		"region": "limiar_cinzas",
		"speaker": "Pergaminho de Limiar",
		"portrait": "vaelor",
		"lines": [
			"Antes da mascara carmesim, Vaelor era o melhor amigo de Aldric "
			+ "na Torre. Ao descobrir o Pacto do Chifre, sua fe apodreceu.",
			"No Reator Norte, ele viu Kaelen sobreviver a explosao — e desde "
			+ "entao esperou o dia em que o garoto viria julga-lo.",
		],
	},
	{
		"id": "codex_22",
		"title": "Atas do Conselho da Tregua",
		"region": "limiar_cinzas",
		"speaker": "Cronista da Tregua",
		"portrait": "lyra",
		"lines": [
			"Pela primeira vez em dois seculos, bandeiras de Solaria, Noctis "
			+ "e da Torre tremulam lado a lado diante das cinzas.",
			"Ninguem sabe se a paz durara apos Valkharon, mas o peso da "
			+ "escolha recai agora sobre o batedor de Geada Rubra.",
		],
	},
	{
		"id": "codex_23",
		"title": "Salao das Sete Coroas Partidas",
		"region": "cidadela_eclipse",
		"speaker": "Inscricao do Eclipse",
		"portrait": "valkharon",
		"lines": [
			"Sete coroas para zombar dos Sete Sabios. Cada uma guarda o eco "
			+ "de uma mentira contada aos povos de Vaelareth.",
			"Quem atravessa esta cidadela nao luta mais por bandeiras — "
			+ "luta para provar que os mortais merecem o amanha.",
		],
	},
	{
		"id": "codex_24",
		"title": "Ultima Carta de Lorian",
		"region": "fenda_vestigio",
		"speaker": "Carta Dobrada na Fenda",
		"portrait": "lorian",
		"lines": [
			"Kaelen, Elara, Kora: se eu nao conseguir segurar a coroa no "
			+ "Altar, nao hesitem. Eu nao nasci como voces, mas vivi como irmao de voces.",
			"Lembrem-se das lanternas de Porto Brasa. Isso ninguem pode "
			+ "roubar de mim — nem mesmo um dragao primordial.",
		],
	},
]


static func get_character(char_id: String) -> Dictionary:
	for c: Dictionary in CHARACTERS:
		if str(c.get("id", "")) == char_id:
			return c
	return {}


static func get_lore_entry(codex_id: String) -> Dictionary:
	for e: Dictionary in LORE_ENTRIES:
		if str(e.get("id", "")) == codex_id:
			return e
	return LORE_ENTRIES[0]


static func get_character_arc_text(char_id: String, flags: Dictionary) -> String:
	var c: Dictionary = get_character(char_id)
	if c.is_empty():
		return ""
	if bool(flags.get("solvyrn_met", false)) or bool(flags.get("canion_done", false)):
		return str(c.get("arc_late", ""))
	if bool(flags.get("act1_done", false)):
		return str(c.get("arc_mid", ""))
	return str(c.get("arc_early", ""))
