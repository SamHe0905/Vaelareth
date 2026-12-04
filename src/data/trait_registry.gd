class_name TraitRegistry
extends RefCounted

const TRAITS: Array[Dictionary] = [
	# --- 6 ORIGIN TRAITS (Selectable at New Game / Prologue) ---
	{
		"id": "cicatriz_reator",
		"name": "Sobrevivente do Norte",
		"tag": "Sobrevivente do Norte",
		"category": "origin",
		"req_flag": "",
		"positive": "+20% Dano vs Chefes/Eclipse; +30% Forca abaixo de 45% HP.",
		"negative": "-10% HP Maximo pelas sequelas de radiacao Core.",
		"narrative": "Destrava dialogos sobre o Reator Norte com Aldric, Lorian e Vaelor.",
		"mods": {
			"max_hp_pct": -0.10,
			"boss_dmg_pct": 0.20,
			"low_hp_energy_pct": 0.30,
		},
	},
	{
		"id": "mente_analitica",
		"name": "Analista de Nucleos",
		"tag": "Mente Analitica",
		"category": "origin",
		"req_flag": "",
		"positive": "-20% custo de Forca em Skills; +25% XP de Lore e Missoes.",
		"negative": "-10% Dano fisico nos ataques basicos de combo.",
		"narrative": "Destrava opcoes tecnicas com Vesper, Caldris e terminais antigos.",
		"mods": {
			"energy_cost_pct": -0.20,
			"xp_pct": 0.25,
			"atk_pct": -0.10,
		},
	},
	{
		"id": "sangue_ferro",
		"name": "Vanguarda Implacavel",
		"tag": "Vanguarda de Ferro",
		"category": "origin",
		"req_flag": "",
		"positive": "+20% Dano de ataque basico e +20% impacto de recuo.",
		"negative": "+25% tempo de recarga no Dash.",
		"narrative": "Destrava respostas firmes e marciais com Varek, Kora e corsarios.",
		"mods": {
			"atk_pct": 0.20,
			"dash_cd_pct": 0.25,
		},
	},
	{
		"id": "passo_vento",
		"name": "Batedor das Brumas",
		"tag": "Batedor Agil",
		"category": "origin",
		"req_flag": "",
		"positive": "+16% Velocidade de movimento e +15% velocidade de Dash.",
		"negative": "-12% HP Maximo por usar equipamento leve.",
		"narrative": "Destrava leituras de terreno e emboscadas taticas em dialogos.",
		"mods": {
			"speed_pct": 0.16,
			"dash_spd_pct": 0.15,
			"max_hp_pct": -0.12,
		},
	},
	{
		"id": "pacto_abissal",
		"name": "Ressonancia Instavel",
		"tag": "Eco Abissal",
		"category": "origin",
		"req_flag": "",
		"positive": "+30% Dano de Skills Ativas e do 3o Despertar.",
		"negative": "Sofre +18% de dano de todas as fontes inimigas.",
		"narrative": "A Voz ressoa mais forte diante de Kravok, Solvyrn e Lorian.",
		"mods": {
			"skill_dmg_pct": 0.30,
			"bm3_dmg_pct": 0.30,
			"dmg_taken_pct": 0.18,
		},
	},
	{
		"id": "coracao_compassivo",
		"name": "Guardiao dos Vivos",
		"tag": "Empatia",
		"category": "origin",
		"req_flag": "",
		"positive": "+18% HP Max, +25% cura recebida e +20% Afinidade com aliados.",
		"negative": "-12% Fragmentos Core saqueados de inimigos.",
		"narrative": "Destrava resolucoes diplomaticas com Elara, Lyra, Vesper e civis.",
		"mods": {
			"max_hp_pct": 0.18,
			"heal_pct": 0.25,
			"affinity_pct": 0.20,
			"core_pct": -0.12,
		},
	},
	# --- 6 STORY / BOND TRAITS (Earned through Campaign & Character Arcs) ---
	{
		"id": "olho_prisma_vesper",
		"name": "Prisma de Vesper",
		"tag": "Lente de Vesper",
		"category": "story",
		"req_flag": "vesper_bonded",
		"positive": "Skills e projeteis restauram +3 HP por acerto (Sifao de Lente).",
		"negative": "Enquanto Forca < 20, golpes basicos causam -8% dano.",
		"narrative": "Reacao emocional unica na Forja de Ferro e no Ritual de Limiar.",
		"mods": {
			"on_hit_skill_heal": 3.0,
			"low_energy_atk_penalty": -0.08,
		},
	},
	{
		"id": "juramento_cais",
		"name": "Ancora de Porto Brasa",
		"tag": "Promessa do Cais",
		"category": "story",
		"req_flag": "porto_dock_scene",
		"positive": "Com 4+ HIT COMBO, sofre -18% dano e ataca 10% mais rapido.",
		"negative": "Perder o combo ao sofrer dano drena 12 de Energia de Forca.",
		"narrative": "Fortalece a memoria de Lorian no Ato V ao lado de Elara e Kora.",
		"mods": {
			"combo_guard_pct": -0.18,
			"combo_atk_spd_pct": 0.10,
			"hurt_energy_loss": 12.0,
		},
	},
	{
		"id": "disciplina_noctis",
		"name": "Doutrina de Aco Negro",
		"tag": "Rigor de Noctis",
		"category": "story",
		"req_flag": "q03_done",
		"positive": "+28% Dano total enquanto seu HP estiver igual ou acima de 75%.",
		"negative": "Elixires e curas restauram -20% menos vida.",
		"narrative": "Impõe respeito entre oficiais imperiais e na conversa com Varek.",
		"mods": {
			"high_hp_dmg_pct": 0.28,
			"heal_pct": -0.20,
		},
	},
	{
		"id": "harmonia_solaria",
		"name": "Arauto da Aurora",
		"tag": "Voz de Solaria",
		"category": "story",
		"req_flag": "q05_done",
		"positive": "Regenera 1 HP a cada 2.5s fora de perigo critico; +2.0s de BM3.",
		"negative": "-10% de dano explosivo em golpes criticos.",
		"narrative": "Destrava argumentos eticos no Conselho da Tregua e com Lyra.",
		"mods": {
			"passive_regen_sec": 2.5,
			"bm3_dur_flat": 2.0,
			"crit_dmg_pct": -0.10,
		},
	},
	{
		"id": "penitencia_cinza",
		"name": "Portador da Chama Cinza",
		"tag": "Chama de Solvyrn",
		"category": "story",
		"req_flag": "solvyrn_met",
		"positive": "+20% Dano de Skills/BM3 e perfura armadura de chefes.",
		"negative": "Ficar parado em combate drena 1.8 Forca por segundo.",
		"narrative": "Altera o peso do julgamento de Solvyrn em Limiar das Cinzas.",
		"mods": {
			"skill_dmg_pct": 0.20,
			"bm3_dmg_pct": 0.20,
			"idle_energy_drain": 1.8,
		},
	},
	{
		"id": "memoria_cristal",
		"name": "Herdeiro de Caldris",
		"tag": "Ciencia de Caldris",
		"category": "story",
		"req_flag": "caldris_met",
		"positive": "-22% recarga das Skills Ativas e -15% custo na Forja de Nucleo.",
		"negative": "-0.08s de i-frames apos sofrer dano (Fragilidade Cristalina).",
		"narrative": "Permite decifrar protocolos finais da Concordia e da Fenda.",
		"mods": {
			"skill_cd_pct": -0.22,
			"forge_cost_pct": -0.15,
			"iframe_flat": -0.08,
		},
	},
]


static func get_all_traits() -> Array[Dictionary]:
	return TRAITS


static func get_origin_traits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: Dictionary in TRAITS:
		if str(t.get("category", "")) == "origin":
			out.append(t)
	return out


static func get_trait(trait_id: String) -> Dictionary:
	for t: Dictionary in TRAITS:
		if str(t.get("id", "")) == trait_id:
			return t
	return {}


static func get_trait_tag(trait_id: String) -> String:
	var info: Dictionary = get_trait(trait_id)
	return str(info.get("tag", trait_id))


static func compute_modifiers(
	equipped_traits: Array[String], unlocked_passives: Array[String], level: int
) -> Dictionary:
	var res: Dictionary = {
		"level_hp_flat": maxi(0, level - 1) * 5,
		"level_atk_flat": maxi(0, level - 1) * 2,
		"max_hp_flat": 0,
		"max_hp_pct": 0.0,
		"atk_pct": 0.0,
		"skill_dmg_pct": 0.0,
		"bm3_dmg_pct": 0.0,
		"bm3_dur_flat": 0.0,
		"boss_dmg_pct": 0.0,
		"speed_pct": 0.0,
		"dash_spd_pct": 0.0,
		"dash_cd_pct": 0.0,
		"dash_iframe_flat": 0.0,
		"energy_cost_pct": 0.0,
		"energy_gain_pct": 0.0,
		"low_hp_energy_pct": 0.0,
		"dmg_taken_pct": 0.0,
		"heal_pct": 0.0,
		"xp_pct": 0.0,
		"core_pct": 0.0,
		"affinity_pct": 0.0,
		"skill_cd_pct": 0.0,
		"forge_cost_pct": 0.0,
		"iframe_flat": 0.0,
		"on_hit_skill_heal": 0.0,
		"high_hp_dmg_pct": 0.0,
		"combo_guard_pct": 0.0,
		"combo_atk_spd_pct": 0.0,
		"hurt_energy_loss": 0.0,
		"passive_regen_sec": 0.0,
		"idle_energy_drain": 0.0,
		"low_energy_atk_penalty": 0.0,
		"crit_dmg_pct": 0.0,
	}

	for tid: String in equipped_traits:
		var info: Dictionary = get_trait(tid)
		var raw_mods: Variant = info.get("mods", {})
		if raw_mods is Dictionary:
			var mods: Dictionary = raw_mods as Dictionary
			for k: Variant in mods.keys():
				var ks: String = str(k)
				if ks == "passive_regen_sec":
					res[ks] = float(mods[k])
				elif res.has(ks):
					res[ks] = float(res[ks]) + float(mods[k])

	if unlocked_passives.has("fluxo_runico"):
		res["energy_gain_pct"] = float(res["energy_gain_pct"]) + 0.25
	if unlocked_passives.has("passo_fantasma"):
		res["dash_cd_pct"] = float(res["dash_cd_pct"]) - 0.20
		res["dash_iframe_flat"] = float(res["dash_iframe_flat"]) + 0.06
	if unlocked_passives.has("vitalidade_forja"):
		res["max_hp_flat"] = int(res["max_hp_flat"]) + 25
		res["heal_pct"] = float(res["heal_pct"]) + 0.30
	if unlocked_passives.has("colheita_nucleo"):
		res["xp_pct"] = float(res["xp_pct"]) + 0.25
		res["core_pct"] = float(res["core_pct"]) + 0.25
	if unlocked_passives.has("quebra_limites"):
		res["boss_dmg_pct"] = float(res["boss_dmg_pct"]) + 0.22
	return res
