class_name SkillRegistry
extends RefCounted

const SKILLS: Array[Dictionary] = [
	# --- 9 ACTIVE SKILLS (Equippable in Slot 1 [U/1] & Slot 2 [I/2]) ---
	{
		"id": "corte_astral",
		"name": "Corte da Lamina Astral",
		"short": "CORTE",
		"type": "active",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 22.0,
		"cooldown": 3.5,
		"damage_mult": 1.60,
		"req_flag": "",
		"synergy": "Marca Runica (+15% dano recebido 4s)",
		"desc": (
			"Avanco cortante que atravessa inimigos (1.6x ATQ) e grava "
			+ "Marca Runica, ampliando todo dano recebido por 4s."
		),
	},
	{
		"id": "quebra_bigorna",
		"name": "Impacto de Midreth",
		"short": "IMPACTO",
		"type": "active",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 28.0,
		"cooldown": 5.0,
		"damage_mult": 1.85,
		"req_flag": "",
		"synergy": "Quebra Guarda + Lentidao Pesada",
		"desc": (
			"Golpe sismico radial (1.85x ATQ) que arremessa inimigos "
			+ "proximos, rompe posturas e aplica lentidao severa por 1.8s."
		),
	},
	{
		"id": "rajada_prisma",
		"name": "Salva de Prismas Core",
		"short": "PRISMA",
		"type": "active",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 24.0,
		"cooldown": 3.8,
		"damage_mult": 0.85,
		"req_flag": "",
		"synergy": "5 Projeteis durante o 3o Despertar",
		"desc": (
			"Dispara leque de 3 projeteis astrais (5 no BM3) que "
			+ "pressionam alvos a distancia e alimentam o combo."
		),
	},
	{
		"id": "pulso_geada",
		"name": "Pulso de Geada Rubra",
		"short": "GEADA",
		"type": "active",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 25.0,
		"cooldown": 4.5,
		"damage_mult": 1.40,
		"req_flag": "rune_word_learned",
		"synergy": "Congelamento (-35% Vel. por 3.5s)",
		"desc": (
			"Libera anel criogenico da Voz (1.4x ATQ) que congela o solo "
			+ "ao redor e desacelera inimigos por 3.5s."
		),
	},
	{
		"id": "passo_eclipse",
		"name": "Passo Sombrio",
		"short": "PASSO",
		"type": "active",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 20.0,
		"cooldown": 4.5,
		"damage_mult": 2.00,
		"req_flag": "act1_done",
		"synergy": "0.40s I-Frames + Golpe Critico",
		"desc": (
			"Salto fantasma ate o inimigo proximo com invulnerabilidade "
			+ "curta e estocada critica (2.0x ATQ)."
		),
	},
	{
		"id": "egide_aurora",
		"name": "Egide da Aurora",
		"short": "EGIDE",
		"type": "active",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 30.0,
		"cooldown": 8.0,
		"damage_mult": 0.90,
		"req_flag": "act1_done",
		"synergy": "Cura 22% HP + Escudo (-45% Dano 5s)",
		"desc": (
			"Restaura 22% do HP Maximo, ergue escudo runico por 5s "
			+ "(-45% dano sofrido) e repele ameacas adjacentes."
		),
	},
	{
		"id": "lanca_ressonancia",
		"name": "Lanca de Caldris",
		"short": "LANCA",
		"type": "active",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 32.0,
		"cooldown": 5.5,
		"damage_mult": 2.25,
		"req_flag": "caldris_notes",
		"synergy": "Detona Marca Runica + Recupera Forca",
		"desc": (
			"Dispara lanca hiperveloz (2.25x ATQ) que detona Marcas "
			+ "Runicas para dano extra e devolve +14 Forca contra chefes."
		),
	},
	{
		"id": "chama_cinza",
		"name": "Espiral Asas-de-Cinza",
		"short": "CINZA",
		"type": "active",
		"tier": 3,
		"sp_cost": 3,
		"energy_cost": 36.0,
		"cooldown": 7.0,
		"damage_mult": 2.50,
		"req_flag": "solvyrn_met",
		"synergy": "Chama de Solvyrn (Perfura Armadura)",
		"desc": (
			"Invoca espiral flamejante de Solvyrn (2.5x ATQ) em grande "
			+ "area que ignora mitigacao e aplica Marca Runica."
		),
	},
	{
		"id": "ruptura_morthalvaer",
		"name": "Ruptura MOR-THAL-VAER",
		"short": "RUPTURA",
		"type": "active",
		"tier": 3,
		"sp_cost": 3,
		"energy_cost": 44.0,
		"cooldown": 9.5,
		"damage_mult": 3.00,
		"req_flag": "canion_done",
		"synergy": "Limpa Projeteis + Estende BM3 (+2s)",
		"desc": (
			"Grito supremo da Palavra da Mortalidade (3.0x ATQ): "
			+ "pulveriza projeteis inimigos e estende o 3o Despertar."
		),
	},
	# --- 9 PASSIVE SKILLS (Cumulative Build Synergies) ---
	{
		"id": "fluxo_runico",
		"name": "Fluxo Runico",
		"short": "FLUXO",
		"type": "passive",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "",
		"synergy": "Combo -> Skills",
		"desc": (
			"+25% ganho de Energia de Forca em golpes basicos; o 3o "
			+ "golpe do combo reduz recargas de Skills em 0.5s."
		),
	},
	{
		"id": "passo_fantasma",
		"name": "Passo Fantasma",
		"short": "FANTASMA",
		"type": "passive",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "",
		"synergy": "Esquiva -> Forca",
		"desc": (
			"-20% recarga do Dash, +0.06s de invulnerabilidade e "
			+ "+10 Forca ao esquivar perto de inimigos."
		),
	},
	{
		"id": "vitalidade_forja",
		"name": "Vitalidade Temperada",
		"short": "VITAL",
		"type": "passive",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "",
		"synergy": "Sobrevivencia + Elixires",
		"desc": (
			"+25 HP Maximo permanente e +30% de cura recebida por "
			+ "Elixires, Egide da Aurora e regeneracao."
		),
	},
	{
		"id": "colheita_nucleo",
		"name": "Ressonancia Coletora",
		"short": "COLHEITA",
		"type": "passive",
		"tier": 1,
		"sp_cost": 1,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "",
		"synergy": "Exploracao + Economia",
		"desc": (
			"+25% XP e +25% Fragmentos Core obtidos em combates, "
			+ "exploracao e caixas de suprimento."
		),
	},
	{
		"id": "sinergia_elemental",
		"name": "Sinergia de Combate",
		"short": "SINERGIA",
		"type": "passive",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "act1_done",
		"synergy": "Skill -> Combo Encantado",
		"desc": (
			"Usar qualquer Skill Ativa imbui sua arma (Lamina "
			+ "Encantada), dando +35% dano no proximo golpe do combo."
		),
	},
	{
		"id": "furia_encadeada",
		"name": "Impeto Implacavel",
		"short": "IMPETO",
		"type": "passive",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "act1_done",
		"synergy": "Combo 5+ -> Critico + Vel.",
		"desc": (
			"A partir de 5 HIT COMBO, recebe +20% de chance critica "
			+ "(1.6x dano) e +10% velocidade de movimento."
		),
	},
	{
		"id": "sangue_draconico",
		"name": "Pulso do Despertar",
		"short": "PULSO",
		"type": "passive",
		"tier": 2,
		"sp_cost": 2,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "forja_done",
		"synergy": "BM3 -> Reset de Skills",
		"desc": (
			"Ativar o 3o Despertar zera as recargas das Skills Ativas "
			+ "e reduz em 50% o custo de Forca delas durante o BM3."
		),
	},
	{
		"id": "quebra_limites",
		"name": "Executor Primordial",
		"short": "EXECUTOR",
		"type": "passive",
		"tier": 3,
		"sp_cost": 2,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "solvyrn_met",
		"synergy": "Cacador de Chefes & Elites",
		"desc": (
			"Causa +22% de dano contra Chefes, Elites de Cacada e "
			+ "inimigos com menos de 40% de HP."
		),
	},
	{
		"id": "ultimo_batedor",
		"name": "Vontade Inquebravel",
		"short": "VONTADE",
		"type": "passive",
		"tier": 3,
		"sp_cost": 3,
		"energy_cost": 0.0,
		"cooldown": 0.0,
		"damage_mult": 0.0,
		"req_flag": "canion_done",
		"synergy": "Segunda Chance + Onda de Choque",
		"desc": (
			"Uma vez por regiao, resiste a dano fatal ficando com 30% "
			+ "HP, 1.5s invulneravel, onda de choque e +50 Forca."
		),
	},
]

const STARTER_SKILL_BY_STYLE: Dictionary = {
	"espadachim_arcano": "corte_astral",
	"guerreiro_midreth": "quebra_bigorna",
	"arcanista_forca": "rajada_prisma",
}


static func get_all_skills() -> Array[Dictionary]:
	return SKILLS


static func get_skill(skill_id: String) -> Dictionary:
	for s: Dictionary in SKILLS:
		if str(s.get("id", "")) == skill_id:
			return s
	return {}


static func get_active_skills() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in SKILLS:
		if str(s.get("type", "")) == "active":
			out.append(s)
	return out


static func get_passive_skills() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in SKILLS:
		if str(s.get("type", "")) == "passive":
			out.append(s)
	return out


static func is_unlockable(skill_id: String, flags: Dictionary) -> bool:
	var info: Dictionary = get_skill(skill_id)
	if info.is_empty():
		return false
	var req: String = str(info.get("req_flag", ""))
	if req.is_empty():
		return true
	if req == "rune_word_learned":
		return bool(flags.get(req, false)) or GameManager.rune_word_learned
	return bool(flags.get(req, false))


static func get_starter_skill_for_style(style_id: String) -> String:
	return str(STARTER_SKILL_BY_STYLE.get(style_id, "corte_astral"))
