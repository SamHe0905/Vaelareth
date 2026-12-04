class_name DialogueActsLate
extends RefCounted


static func act3_forja_smiths(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Mestre Ferreiro Cativo",
				"portrait": "caldris",
				"text": (
					"As fornalhas rubis esfriaram e meus aprendizes fugiram "
					+ "pelo tunel sul. Use o catalisador que forjei na sua lamina!"
				),
			},
		]
	return [
		{
			"speaker": "Mestre Ferreiro Cativo",
			"portrait": "caldris",
			"text": (
				"A Ordem do Eclipse nos acorrentou aqui para fundir armaduras "
				+ "de sangue para o exercito de Vaelor. Derrube o Forjador-Chefe "
				+ "Ignivar e desligaremos a caldeira antes que ela exploda!"
			),
		},
	]


static func act3_elara_crisis(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Elara",
				"portrait": "elara",
				"text": (
					"Nao preciso mais dos dogmas da Torre para saber pelo que "
					+ "luto. Meu juramento agora e por Lorian, Kora e voce, Kaelen."
				),
			},
		]
	return [
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": (
				"Dez anos ajoelhada nos altares dos Sete Sabios... e toda "
				+ "a luz da Torre veio de mutilar um dragao que nos salvou? "
				+ "Kaelen, como voce consegue continuar lutando quando tudo e mentira?"
			),
			"choices": [
				{
					"id": "q10_people",
					"label": "As instituicoes mentem, mas quem esta ao nosso lado e real.",
					"affinity": {"char": "elara", "val": 18},
					"xp": 65,
				},
				{
					"id": "q10_scar",
					"label": "Eu perdi tudo no Reator Norte e ainda escolho salvar Lorian.",
					"req_trait": "cicatriz_reator",
					"affinity": {"char": "elara", "val": 22},
					"xp": 80,
				},
			],
		},
	]


static func act3_theron_echo() -> Array[Dictionary]:
	return [
		{
			"speaker": "Eco de Theron, o Primeiro Sabio",
			"portrait": "aldric",
			"text": (
				"As tres estelas despertaram minha memoria... Eu cortei o "
				+ "chifre de Solvyrn por medo do amanha. Se voce pretende "
				+ "empunhar o Terceiro Despertar sem repetir meu pecado, prove sua forca!"
			),
		},
	]


static func act4_raizes_caldris_cure(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Sir Caldris",
				"portrait": "caldris",
				"text": (
					"O avanco do cristal no meu peito parou! Estarei ao seu "
					+ "lado na Fenda do Vestigio, Kaelen — desta vez a ciencia "
					+ "de Nucleo servira para curar, nao para destruir."
				),
			},
		]
	return [
		{
			"speaker": "Sir Caldris",
			"portrait": "caldris",
			"text": (
				"A seiva simbiotica desta caverna e a unica substancia que "
				+ "estabiliza minha cristalizacao — mas a Hidra das Brumas "
				+ "Abissais guardava o reator vivo. Ajude-me a purifica-lo!"
			),
			"choices": [
				{
					"id": "q12_science",
					"label": "Vamos recalibrar os condutores e abater a Hidra juntos.",
					"req_trait": "mente_analitica",
					"affinity": {"char": "caldris", "val": 20},
					"xp": 80,
				},
				{
					"id": "q12_fight",
					"label": "Fique atras de mim, Caldris. Nao vou perder mais um aliado.",
					"affinity": {"char": "caldris", "val": 15},
					"xp": 60,
				},
			],
		},
	]


static func act4_vesper_purge(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"Os sussurros de Vaelor finalmente calaram. Minha nova Core "
					+ "Lens ja calculou o ponto cego do escudo dele. Vamos fazer "
					+ "aquele fanatico engolir a propria mascara!"
				),
			},
		]
	return [
		{
			"speaker": "Vesper",
			"portrait": "vesper",
			"text": (
				"Kaelen... mesmo sem o selo ativo, ainda escuto a voz de "
				+ "Vaelor zombando da minha arrogancia. Eu deixei ele me "
				+ "capturar e entregar Lorian. Por que voce arriscou sua vida por mim?"
			),
			"choices": [
				{
					"id": "q13_prism",
					"label": "Porque voce queimou sua lente para me salvar nas Dunas.",
					"req_trait": "olho_prisma_vesper",
					"affinity": {"char": "vesper", "val": 24},
					"xp": 85,
				},
				{
					"id": "q13_trust",
					"label": "Erros nao apagam quem voce e. Preciso de voce na Fenda.",
					"affinity": {"char": "vesper", "val": 16},
					"xp": 65,
				},
			],
		},
	]


static func act4_three_banners_treaty(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Chanceler Lyra de Solaria",
				"portrait": "lyra",
				"text": (
					"O Tratado das Tres Bandeiras esta assinado! Pela primeira "
					+ "vez, Solaria, Noctis e a Torre marcham sob um unico comando."
				),
			},
		]
	return [
		{
			"speaker": "Alto-Comandante Varek",
			"portrait": "varek",
			"text": (
				"Mesmo com o Conselho encerrado, minhas tropas nao confiam "
				+ "nos senadores de Solaria nem nos segredos de Aldric. "
				+ "Por que devemos abrir nossos flancos uns aos outros na Fenda?"
			),
		},
		{
			"speaker": "Sabio Aldric",
			"portrait": "aldric",
			"text": (
				"Eu abro os arquivos secretos da Torre hoje mesmo se Solaria "
				+ "e Noctis aceitarem partilhar os novos reatores de Caldris. "
				+ "Fale, Kaelen — voce e o unico em quem todos aqui confiam."
			),
			"choices": [
				{
					"id": "q15_solaria_voice",
					"label": "A Aurora exige transparencia total das tres bandeiras.",
					"req_trait": "harmonia_solaria",
					"affinity": {"char": "lyra", "val": 18},
					"xp": 90,
				},
				{
					"id": "q15_noctis_voice",
					"label": "Sem uniao de aco agora, nao sobrara nacao para governar.",
					"req_trait": "disciplina_noctis",
					"affinity": {"char": "varek", "val": 18},
					"xp": 90,
				},
				{
					"id": "q15_unity",
					"label": "Fechem a tregua por Lorian e por cada vila como Geada Rubra.",
					"affinity": {"char": "aldric", "val": 15},
					"xp": 75,
				},
			],
		},
	]


static func act5_eclipse_defector(done: bool) -> Array[Dictionary]:
	if done:
		return [
			{
				"speaker": "Acolito Deserto do Eclipse",
				"portrait": "caldris",
				"text": (
					"A rota para a Fenda esta limpa de armadilhas. Que o "
					+ "Reator Norte finalmente encontre paz atraves da sua lamina."
				),
			},
		]
	return [
		{
			"speaker": "Acolito Deserto do Eclipse",
			"portrait": "caldris",
			"text": (
				"Nao ataque! Eu era aprendiz de Vaelor na noite do Reator "
				+ "Norte... Quando ele viu um menino sobreviver a onda runica, "
				+ "ficou obcecado em moldar voce como seu ultimo adversario."
			),
		},
		{
			"speaker": "Acolito Deserto do Eclipse",
			"portrait": "caldris",
			"text": (
				"Na Fenda, Vaelor vai liberar tres fases de selo carmesim. "
				+ "Tome o codigo da barreira — eu deserto desta loucura hoje."
			),
		},
	]


static func act5_final_camp_vigil(
	vesper_saved: bool, caldris_cured: bool, q07_done: bool
) -> Array[Dictionary]:
	var lines: Array[Dictionary] = [
		{
			"speaker": "Kora",
			"portrait": "kora",
			"text": (
				"Parece ontem que eu estava te ensinando a esquivar na neve "
				+ "da Vigilia Norte, Kaelen. Agora estamos na boca da Fenda "
				+ "contra um dragao primordial. Nada mal para um batedor teimoso."
			),
		},
		{
			"speaker": "Elara",
			"portrait": "elara",
			"text": (
				"Trouxe as lanternas de Porto Brasa. Lorian ainda esta vivo "
				+ "dentro daquela coroa — se gritarmos juntos a nossa promessa "
				+ "no Altar, ele vai nos ouvir!"
			),
		},
	]
	if q07_done:
		lines.append({
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"No Subsolo do Bastiao, Lorian achou que era so uma peca "
				+ "criada em vidro. Hoje vamos provar que ele e mais humano "
				+ "que qualquer Sabio ou deus."
			),
		})
	if vesper_saved:
		lines.append({
			"speaker": "Vesper",
			"portrait": "vesper",
			"text": (
				"Minhas lentes estao calibradas e o escudo de Vaelor tem "
				+ "os minutos contados. Quando tudo acabar, voce me deve "
				+ "um jantar decente em Porto Brasa, batedor."
			),
		})
	if caldris_cured:
		lines.append({
			"speaker": "Sir Caldris",
			"portrait": "caldris",
			"text": (
				"Meus estabilizadores de seiva estao ativos na linha de "
				+ "frente. A Palavra da Mortalidade esta completa — marche "
				+ "para o Altar e escreva o novo seculo de Vaelareth!"
			),
		})
	return lines
