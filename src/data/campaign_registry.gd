class_name CampaignRegistry
extends RefCounted

const WEAPON_TIERS: Array[Dictionary] = [
	{
		"index": 0,
		"id": "osmium",
		"name": "Osmium",
		"desc": "Liga inicial da Torre dos Sabios.",
		"dmg": 0,
		"hp": 0,
		"cost": 0,
		"color": Color(0.35, 0.88, 0.98, 1.0),
	},
	{
		"index": 1,
		"id": "sigmetal",
		"name": "SIGMetal",
		"desc": "Aco temperado em Nucleo (+6 ATQ, +20 HP).",
		"dmg": 6,
		"hp": 20,
		"cost": 120,
		"color": Color(0.46, 0.72, 1.0, 1.0),
	},
	{
		"index": 2,
		"id": "mithril",
		"name": "Mithril",
		"desc": "Liga astral de ressonancia (+13 ATQ, +45 HP).",
		"dmg": 13,
		"hp": 45,
		"cost": 300,
		"color": Color(0.76, 0.94, 1.0, 1.0),
	},
	{
		"index": 3,
		"id": "archridium",
		"name": "Archridium",
		"desc": "Forja suprema da Concordia (+22 ATQ, +80 HP).",
		"dmg": 22,
		"hp": 80,
		"cost": 550,
		"color": Color(1.0, 0.78, 0.34, 1.0),
	},
]

const REGIONS: Array[Dictionary] = [
	{
		"id": "geada_rubra",
		"name": "Geada Rubra",
		"act": 1,
		"subtitle": "Ato I — Tundra Glacial e Mina Runica",
		"scene": "res://src/world/geada_rubra_level.tscn",
		"map_pos": Vector2(88.0, 62.0),
		"color": Color(0.45, 0.90, 1.0, 1.0),
		"done_flag": "act1_done",
	},
	{
		"id": "dunas_clamor",
		"name": "Dunas do Clamor",
		"act": 2,
		"subtitle": "Ato II — Deserto de Noctis e Resgate de Vesper",
		"scene": "res://src/world/act2/dunas_clamor_level.tscn",
		"map_pos": Vector2(78.0, 134.0),
		"color": Color(0.98, 0.68, 0.32, 1.0),
		"done_flag": "dunas_done",
	},
	{
		"id": "selva_lamento",
		"name": "Selva do Lamento",
		"act": 2,
		"subtitle": "Ato II — Selva Bioluminescente de Solaria",
		"scene": "res://src/world/act2/selva_lamento_level.tscn",
		"map_pos": Vector2(332.0, 126.0),
		"color": Color(0.32, 0.94, 0.66, 1.0),
		"done_flag": "selva_done",
	},
	{
		"id": "porto_brasa",
		"name": "Porto Brasa",
		"act": 2,
		"subtitle": "Ato II — Ilha Vulcanica, Cais e Escolha de Faccao",
		"scene": "res://src/world/act2/porto_brasa_level.tscn",
		"map_pos": Vector2(106.0, 206.0),
		"color": Color(1.0, 0.56, 0.30, 1.0),
		"done_flag": "faction_chosen",
	},
	{
		"id": "bastiao_quebrado",
		"name": "Bastiao Quebrado",
		"act": 2,
		"subtitle": "Ato II — Ruinas da Concordia e Cadernos de Caldris",
		"scene": "res://src/world/act2/bastiao_quebrado_level.tscn",
		"map_pos": Vector2(216.0, 138.0),
		"color": Color(0.76, 0.80, 0.90, 1.0),
		"done_flag": "caldris_notes",
	},
	{
		"id": "forja_ferro",
		"name": "Forja de Ferro",
		"act": 3,
		"subtitle": "Ato III — Cidadela Industrial e Emboscada do Eclipse",
		"scene": "res://src/world/act3/forja_ferro_level.tscn",
		"map_pos": Vector2(228.0, 74.0),
		"color": Color(0.98, 0.38, 0.30, 1.0),
		"done_flag": "forja_done",
	},
	{
		"id": "trono_brumas",
		"name": "Trono das Brumas",
		"act": 3,
		"subtitle": "Ato III — Pico de Solvyrn e Pacto do Chifre Quebrado",
		"scene": "res://src/world/act3/trono_brumas_level.tscn",
		"map_pos": Vector2(292.0, 56.0),
		"color": Color(0.95, 0.86, 0.52, 1.0),
		"done_flag": "solvyrn_met",
	},
	{
		"id": "canion_nevoas",
		"name": "Canion das Nevoas",
		"act": 4,
		"subtitle": "Ato IV — 3 Silabas da Palavra da Mortalidade",
		"scene": "res://src/world/act4/canion_nevoas_level.tscn",
		"map_pos": Vector2(246.0, 202.0),
		"color": Color(0.36, 0.90, 0.96, 1.0),
		"done_flag": "canion_done",
	},
	{
		"id": "limiar_cinzas",
		"name": "Limiar das Cinzas",
		"act": 4,
		"subtitle": "Ato IV — Julgamento de Vesper e Conselho da Tregua",
		"scene": "res://src/world/act4/limiar_cinzas_level.tscn",
		"map_pos": Vector2(344.0, 198.0),
		"color": Color(0.84, 0.44, 0.96, 1.0),
		"done_flag": "solvyrn_resolved",
	},
	{
		"id": "fenda_vestigio",
		"name": "Fenda do Vestigio",
		"act": 5,
		"subtitle": "Ato V — Marcha Final: Golem da Furia e Vaelor",
		"scene": "res://src/world/act5/fenda_vestigio_level.tscn",
		"map_pos": Vector2(404.0, 96.0),
		"color": Color(0.96, 0.24, 0.48, 1.0),
		"done_flag": "vaelor_defeated",
	},
	{
		"id": "altar_eternidade",
		"name": "Altar da Eternidade",
		"act": 5,
		"subtitle": "Ato V — Lorian e Valkharon, Devorador de Nucleos",
		"scene": "res://src/world/act5/altar_eternidade_level.tscn",
		"map_pos": Vector2(436.0, 62.0),
		"color": Color(1.0, 0.84, 0.36, 1.0),
		"done_flag": "valkharon_defeated",
	},
]

const FACTIONS: Dictionary = {
	"solaria": {
		"name": "Republica de Solaria",
		"short": "SOLARIA",
		"color": Color(0.86, 0.64, 1.0, 1.0),
		"bm3_perk": "Aura Branco-Purpura + Regeneracao de HP no 3o Despertar",
		"bm3_duration": 12.0,
		"bm3_dmg_mult": 1.0,
		"bm3_regen": 5.5,
	},
	"noctis": {
		"name": "Imperio de Noctis",
		"short": "NOCTIS",
		"color": Color(0.68, 0.28, 1.0, 1.0),
		"bm3_perk": "Aura Negro-Violeta + Dano Critico (+35%) no 3o Despertar",
		"bm3_duration": 12.0,
		"bm3_dmg_mult": 1.35,
		"bm3_regen": 0.0,
	},
	"torre": {
		"name": "Torre dos Sabios",
		"short": "TORRE",
		"color": Color(0.32, 0.94, 0.98, 1.0),
		"bm3_perk": "Aura Ciano-Dourada + Duracao Estendida (17s) no 3o Despertar",
		"bm3_duration": 17.0,
		"bm3_dmg_mult": 1.08,
		"bm3_regen": 0.0,
	},
}


static func get_region(region_id: String) -> Dictionary:
	for r: Dictionary in REGIONS:
		if str(r.get("id", "")) == region_id:
			return r
	return REGIONS[0]


static func get_region_scene(region_id: String) -> String:
	var r: Dictionary = get_region(region_id)
	var path: String = str(r.get("scene", "res://src/world/geada_rubra_level.tscn"))
	if ResourceLoader.exists(path):
		return path
	return "res://src/world/geada_rubra_level.tscn"


static func get_weapon_tier(tier_idx: int) -> Dictionary:
	var clamped: int = clampi(tier_idx, 0, WEAPON_TIERS.size() - 1)
	return WEAPON_TIERS[clamped]


static func get_next_weapon_tier(tier_idx: int) -> Dictionary:
	if tier_idx + 1 >= WEAPON_TIERS.size():
		return {}
	return WEAPON_TIERS[tier_idx + 1]


static func get_faction_info(faction_id: String) -> Dictionary:
	if FACTIONS.has(faction_id):
		return FACTIONS[faction_id] as Dictionary
	return {
		"name": "Sem Faccao",
		"short": "",
		"color": Color(1.0, 0.84, 0.28, 1.0),
		"bm3_perk": "3o Despertar Base",
		"bm3_duration": 12.0,
		"bm3_dmg_mult": 1.0,
		"bm3_regen": 0.0,
	}
