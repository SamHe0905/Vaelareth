class_name RelicRegistry
extends RefCounted

const RELICS: Array[Dictionary] = [
	{
		"id": "selo_glacial",
		"name": "Selo do Primeiro Gelo",
		"source": "Cripta Glacial (Ato I)",
		"cost": 0,
		"desc": "+18% ATQ e +15 HP maximo.",
		"mods": {"atk_pct": 0.18, "max_hp_flat": 15.0},
	},
	{
		"id": "olho_dunas",
		"name": "Olho das Dunas",
		"source": "Catacumbas de Areia (Ato II)",
		"cost": 0,
		"desc": "+30% ganho de Forca e +10% velocidade.",
		"mods": {"energy_gain_pct": 0.30, "speed_pct": 0.10},
	},
	{
		"id": "esporo_luminoso",
		"name": "Esporo Bioluminescente",
		"source": "Gruta Bioluminescente (Ato II)",
		"cost": 0,
		"desc": "+25% eficacia de cura e regeneracao leve.",
		"mods": {"heal_pct": 0.25, "passive_regen_sec": 7.0},
	},
	{
		"id": "chip_tanque04",
		"name": "Nucleo do Tanque #04",
		"source": "Subsolo do Bastiao (Ato II)",
		"cost": 0,
		"desc": "-14% dano recebido e +20 HP maximo.",
		"mods": {"dmg_taken_pct": -0.14, "max_hp_flat": 20.0},
	},
	{
		"id": "nucleo_fornalha",
		"name": "Nucleo da Fornalha Oculta",
		"source": "Fornalha Oculta (Ato III)",
		"cost": 0,
		"desc": "+25% dano contra Chefes e +12% dano de skills.",
		"mods": {"boss_dmg_pct": 0.25, "skill_dmg_pct": 0.12},
	},
	{
		"id": "seiva_ancestral",
		"name": "Frasco de Seiva Ancestral",
		"source": "Raizes Submersas (Ato IV)",
		"cost": 0,
		"desc": "+1 carga maxima no Frasco Runico e +20% cura.",
		"mods": {"flask_max_flat": 1.0, "heal_pct": 0.20},
	},
	{
		"id": "coroa_eclipse",
		"name": "Fragmento das Sete Coroas",
		"source": "Cidadela do Eclipse (Ato V)",
		"cost": 0,
		"desc": "+25% dano e +3s duracao no 3o Despertar.",
		"mods": {"bm3_dmg_pct": 0.25, "bm3_dur_flat": 3.0},
	},
	{
		"id": "amuleto_mercador",
		"name": "Amuleto do Mercador Errante",
		"source": "Mercador (Geada Rubra / Porto Brasa)",
		"cost": 160,
		"desc": "+25% XP ganho e -15% custo na Forja.",
		"mods": {"xp_pct": 0.25, "forge_cost_pct": -0.15},
	},
	{
		"id": "escudo_concordia",
		"name": "Brasao da Concordia",
		"source": "Mercador (Geada Rubra / Porto Brasa)",
		"cost": 210,
		"desc": "Janela de Parry ampliada (+0.10s) e +14 Forca no Parry.",
		"mods": {"parry_window_flat": 0.10, "parry_energy_flat": 14.0},
	},
	{
		"id": "insignia_campeao",
		"name": "Insignia da Torre (Boss Rush)",
		"source": "Arena Boss Rush",
		"cost": 0,
		"desc": "+25 HP, +15% ATQ e +10% velocidade de movimento.",
		"mods": {"max_hp_flat": 25.0, "atk_pct": 0.15, "speed_pct": 0.10},
	},
]


static func get_all_relics() -> Array[Dictionary]:
	return RELICS


static func get_relic(relic_id: String) -> Dictionary:
	for r: Dictionary in RELICS:
		if str(r.get("id", "")) == relic_id:
			return r
	return {}


static func get_shop_relics() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in RELICS:
		if int(r.get("cost", 0)) > 0:
			out.append(r)
	return out


static func apply_relic_modifiers(equipped_relics: Array[String], mods: Dictionary) -> void:
	for rid: String in equipped_relics:
		var r: Dictionary = get_relic(rid)
		var r_mods: Dictionary = r.get("mods", {}) as Dictionary
		for k: Variant in r_mods.keys():
			var key: String = str(k)
			var val: float = float(r_mods[k])
			if key == "passive_regen_sec":
				var cur: float = float(mods.get(key, 0.0))
				mods[key] = minf(cur, val) if cur > 0.0 else val
			else:
				mods[key] = float(mods.get(key, 0.0)) + val
