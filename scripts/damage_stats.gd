extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const BalanceLogScript := preload("res://scripts/balance_log.gd")
const PixieMath := preload("res://scripts/pixie_math.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const SpiritualSkillsScript := preload("res://scripts/spiritual_skills.gd")
const PetCatalogScript := preload("res://scripts/pet_catalog.gd")

const SLOT_Q := "q"
const SLOT_E := "e"
const SLOT_R := "r"
const SLOT_P := "p"
const SLOT_F := "f"
const SLOT_OTHER := "diger"
const SLOT_ORDER := ["q", "e", "r", "p", "f"]

const SLOT := {
	"s:talon_dash": "e", "s:talon_spin": "q", "s:talon_ayna": "r", "s:talon_pasif": "p",
	"dot:ari_zehri": "q", "s:oakley_sarmasik": "e", "s:oakley_agac": "r", "s:oakley_cicek": "p",
	"s:matthew_tilki_hucumu": "q", "s:matthew_simsek_hucumu": "q", "s:matthew_elektrik_topu": "e", "s:matthew_kubbe": "r",
	"s:matthew_yildirim_izi": "p",
	"s:buyucu_sekme": "e", "s:buyucu_arcane_patlama": "e", "s:buyucu_kasirga": "e", "s:buyucu_buz_nova": "r", "s:buyucu_meteor": "r",
	"s:buyucu_degisim": "q", "s:buyucu_pasif": "p",
	"s:assasin_dash2": "e", "s:assasin_gorunmez": "q", "s:assasin_dash": "r", "s:assasin_pasif": "p",
	"s:sovalye_kiskirtma": "q", "s:sovalye_yansitma": "e", "s:sovalye_misilleme": "r",
	"s:sovalye_bariyer": "e", "s:sovalye_kubbe": "r", "s:sovalye_pasif": "p",
	"s:elara_sivisma": "e", "s:elara_gercek_hasar": "q", "s:elara_cift_tetik": "r",
	"s:korsan_sicrayis": "q", "s:korsan_patlat": "q", "s:korsan_bomba": "e", "s:korsan_gemi": "r", "s:korsan_pasif": "p",
	"s:melek_can": "q", "s:melek_kalkan": "e", "s:melek_korku": "r", "s:melek_pasif": "p",
	"s:necro_savasci": "q", "s:necro_okcu": "e", "s:necro_ordu": "r", "s:necro_ruh": "p",
	"s:shaman_totem": "q", "s:shaman_kaya": "q", "s:shaman_totem_alan": "q", "s:shaman_kalkan_totemi": "e", "s:shaman_kalkan_alan": "e", "s:shaman_golem_alan": "r",
	"s:vampir_kan_emme": "q", "s:vampir_yarasa_temas": "e", "s:vampir_yarasa_r": "r", "s:vampir_r_patlama": "r", "s:vampir_pasif": "p",
	"s:hadime_lanet": "q", "s:hadime_lanet_patlama": "q", "s:hadime_kuyu": "e", "s:hadime_kabus": "r",
	"s:cadi_duman": "q", "s:cadi_supurge_temas": "e", "s:cadi_supurge": "e", "s:cadi_patlama": "r", "s:cadi_don": "r", "s:cadi_korku": "r",
	"s:cadi_iksir": "r", "s:cadi_kalkan": "r",
	"s:pembe_cam": "e", "s:pembe_diken": "q", "s:pembe_isin": "r", "s:pembe_zirh": "p", "s:pembe_cam_patlama": "e", "s:pembe_silah": "q", "s:pembe_kalp": "q", "s:pembe_kale": "q",
	"s:demirci_ors": "q", "s:demirci_sert_deri": "q", "s:demirci_sarsici": "q", "s:demirci_buldozer": "e", "s:demirci_yikim": "e", "s:demirci_tav": "r", "s:demirci_sertlesmis": "r",
	"s:demirci_kizil_tav": "r", "s:demirci_pasif": "p",
	"s:arashi_yumruk": "q", "s:arashi_alkis": "q", "s:arashi_tekme": "q", "s:arashi_donen": "q", "s:arashi_carpma": "q", "s:arashi_takla": "e", "s:arashi_hortum": "r", "s:arashi_pasif": "p",
	"s:pixie_q": "q", "s:pixie_e": "e", "s:pixie_rq": "r", "s:pixie_re": "r", "s:pixie_rr": "r",
	"s:ninja_zehir": "q", "s:ninja_golge": "e", "s:ninja_shuriken": "r", "s:ninja_pasif": "p",
	"s:ruhani_tank": "f", "s:ruhani_can": "f", "s:ruhani_kalkan_bagi": "f",
	"s:ruhani_para": "f", "s:ruhani_adc": "f", "s:ruhani_taktik": "f", "s:ruhani_savas_sevki": "f", "s:ruhani_toplayici": "f", "s:ruhani_hucum": "f", "s:ruhani_zaman": "f",
	"dot:shaman_pasif": "p", "s:hadime_pasif": "p",
}

const NAMES := {
	"s:talon_dash": "Atılış", "s:talon_spin": "Dönen silahlar", "s:talon_ayna": "Ayna formu", "s:talon_pasif": "Güç yükleri",
	"dot:ari_zehri": "Arı zehri", "s:oakley_sarmasik": "Sarmaşık",
	"s:matthew_tilki_hucumu": "Tilki hücumu", "s:matthew_simsek_hucumu": "Şimşek", "s:matthew_elektrik_topu": "Elektrik topu",
	"s:matthew_kubbe": "Plazma patlaması", "s:matthew_kopek": "Köpek", "s:matthew_yildirim_izi": "Yıldırım izi",
	"s:kelebek_ruhu": "Savaş Kuşu lazeri", "s:evcil_peri": "Metanet Kuşu", "s:evcil_hayalet": "Hayalet örtüsü", "s:evcil_ayi": "Ayı", "s:evcil_dovuscu": "Dövüşçü Kedi",
	"s:buyucu_sekme": "Sekme", "s:buyucu_arcane_patlama": "Arcane patlama", "s:buyucu_kasirga": "Hortum", "s:buyucu_buz_nova": "Don Nova",
	"s:buyucu_meteor": "Meteor", "s:buyucu_degisim": "Set değişimi",
	"s:assasin_dash2": "Şahin hamlesi", "s:assasin_gorunmez": "Gölge adımı", "s:assasin_dash": "Gölge düğümü", "s:assasin_pasif": "Gölge ikizi",
	"s:sovalye_kiskirtma": "Kışkırtma", "s:sovalye_yansitma": "Yansıtma", "s:sovalye_misilleme": "Misilleme",
	"s:sovalye_bariyer": "Koruma bariyeri", "s:sovalye_kubbe": "Koruma baloncuğu", "s:sovalye_pasif": "Dirençli duruş", "s:oakley_agac": "Hayat ağacı", "s:oakley_cicek": "Çiçek",
	"s:elara_sivisma": "Sıvışma", "s:elara_gercek_hasar": "Gerçek hasar", "s:elara_cift_tetik": "Çift tetik",
	"s:korsan_sicrayis": "Barut sıçrayışı", "s:korsan_bomba": "Bomba", "s:korsan_gemi": "Hayalet Gemi",
	"s:melek_can": "Can basma", "s:melek_kalkan": "Kalkan yenileme", "s:melek_korku": "Kutsal korku", "s:melek_pasif": "Pasif",
	"s:necro_savasci": "Savaşçılar", "s:necro_okcu": "Okçular", "s:necro_ordu": "Ölüler ordusu",
	"s:shaman_totem": "Totem atışı", "s:shaman_kaya": "Yuvarlanan taş", "s:shaman_totem_alan": "Totem alanı", "s:shaman_kalkan_totemi": "Kalkan totemi", "s:shaman_kalkan_alan": "Totem alanı", "s:shaman_golem_alan": "Golem alanı",
	"s:vampir_kan_emme": "Kan emme", "s:vampir_yarasa_temas": "Yarasa teması", "s:vampir_yarasa_r": "Yarasalar", "s:vampir_r_patlama": "Patlama", "s:vampir_pasif": "Can emme",
	"s:hadime_lanet": "Lanet", "s:hadime_lanet_patlama": "Lanet patlaması", "s:hadime_kuyu": "Lanet çukuru", "s:hadime_kabus": "Karabasan",
	"s:cadi_duman": "Zehirli duman", "s:cadi_supurge_temas": "Süpürge teması", "s:cadi_supurge": "Süpürge", "s:cadi_patlama": "İksir patlaması",
	"s:cadi_don": "Don iksiri", "s:cadi_korku": "Korku iksiri", "s:cadi_iksir": "İksir", "s:cadi_kalkan": "Kalkan iksiri",
	"s:pembe_cam": "Pembe cam duvar", "s:pembe_diken": "Diken salvosu", "s:pembe_isin": "Kristal ışın", "s:pembe_zirh": "Pembe zırh", "s:pembe_cam_patlama": "Cam patlaması", "s:pembe_silah": "Cam silahlar", "s:pembe_kalp": "Kristal kalp", "s:pembe_kale": "Uçan kale",
	"s:demirci_ors": "Örs patlaması", "s:demirci_sert_deri": "Kalın deri", "s:demirci_sarsici": "Sarsıcı patlama", "s:demirci_buldozer": "Buldozer", "s:demirci_yikim": "Yıkım topu",
	"s:demirci_tav": "Tavlanmış çelik", "s:demirci_sertlesmis": "Sertleşmiş çelik", "s:demirci_kizil_tav": "Kızıl tav", "s:demirci_pasif": "Sağlam bünye",
	"s:arashi_yumruk": "Rüzgar yumruğu", "s:arashi_alkis": "Rüzgar tokadı", "s:arashi_tekme": "Uçan tekme", "s:arashi_donen": "Dönen tekme", "s:arashi_carpma": "Yere çarpma", "s:arashi_takla": "Rüzgar taklası", "s:arashi_hortum": "Kasırga", "s:arashi_pasif": "Rüzgar örtüsü",
	"s:pixie_q": "Peri ışıltısı", "s:pixie_e": "Kanat rüzgarı", "s:pixie_rq": "Güç dileği", "s:pixie_re": "Şifa dileği", "s:pixie_rr": "Dönüşüm dileği", "s:dost_pixie": "Pixie'nin desteği",
	"s:ninja_zehir": "Zehirli duman", "s:ninja_golge": "Gölge kesiği", "s:ninja_shuriken": "Shuriken halkası", "s:ninja_pasif": "Boş durmayan el",
	"s:ruhani_tank": "Tank", "s:ruhani_can": "Can", "s:ruhani_kalkan_bagi": "Kalkan bağı",
	"s:ruhani_para": "Para", "s:ruhani_adc": "Güçlenme", "s:ruhani_taktik": "Taktiksel", "s:ruhani_savas_sevki": "Savaş şevki", "s:ruhani_toplayici": "Toplayıcı", "s:ruhani_hucum": "Hücum Çağrısı", "s:ruhani_zaman": "Zaman Kırılması",
	"dot:shaman_pasif": "Totem aurası yanması", "s:hadime_pasif": "Ruh göçü", "s:evcil_slime": "Minik Cadı büyüsü",
}


static func is_weapon(src: String) -> bool:
	return src.begins_with("w:")


static func slot_of(src: String) -> String:
	return str(SLOT.get(src, SLOT_OTHER))


static func weapon_name(key: String) -> String:
	if key == "efsun":
		return "Silah özellikleri"
	return str(WeaponCatalogScript.NAMES.get(key, key.capitalize()))


static func source_name(src: String) -> String:
	if NAMES.has(src):
		return str(NAMES[src])
	if src.begins_with("s:evo_"):
		return "Evrim"
	if src.begins_with("dot:"):
		return {"dot:yanma": "Yanma", "dot:zehir": "Zehir", "dot:kanama": "Kanama"}.get(src, "Süregelen hasar")
	if src.begins_with("s:evcil") or src == "s:kelebek_ruhu":
		return "Evcil hayvan"
	if src.begins_with("s:esya_"):
		var ik: String = src.trim_prefix("s:esya_")
		return Items.item_name(ik) if Items.DEFS.has(ik) else "Eşya"
	if src == "diger":
		return "Etiketsiz"
	return src.trim_prefix("s:").replace("_", " ").capitalize()


const ABILITY_LEAD_MIN_DAMAGE := 2000.0

static func ability_damage_leads(dealt: Dictionary = {}) -> bool:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	var weapon: float = 0.0
	var ability: float = 0.0
	for src in dealt:
		var s: String = str(src)
		var dmg: float = float((dealt[src] as Array)[0])
		if is_weapon(s):
			weapon += dmg
		elif s.begins_with("s:evo_") or ["q", "e", "r", "p"].has(slot_of(s)):
			ability += dmg
	return ability + weapon >= ABILITY_LEAD_MIN_DAMAGE and ability > weapon


static func weapon_rows(dealt: Dictionary = {}) -> Array:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	var total: float = total_damage(dealt)
	var rows: Array = []
	for src in dealt.keys():
		var s: String = str(src)
		if not is_weapon(s):
			continue
		var r: Array = dealt[src]
		rows.append({"key": s.trim_prefix("w:"), "name": weapon_name(s.trim_prefix("w:")), "dmg": float(r[0]), "hits": int(r[1]),
				"crit": int(r[2]), "share": float(r[0]) / maxf(total, 1.0), "tier": weapon_tier(s.trim_prefix("w:"))})
	rows.sort_custom(func(a, b): return float(a["dmg"]) > float(b["dmg"]))
	return rows


static func weapon_tier(key: String) -> int:
	for e in GameManager.owned_weapons:
		if e is Dictionary and str((e as Dictionary).get("key", "")) == key:
			var ench: Dictionary = (e as Dictionary).get("enchant", {})
			if ench.is_empty():
				return 1
			if bool(ench.get("final", false)):
				return 5
			return mini(4, 1 + (ench.get("ups", []) as Array).size())
	return 0


static func weapon_damage(key: String) -> Dictionary:
	var dealt: Dictionary = BalanceLogScript.dealt_snapshot()
	var r: Array = dealt.get("w:" + key, [0.0, 0, 0])
	return {"dmg": float(r[0]), "hits": int(r[1]), "crit": int(r[2]), "share": float(r[0]) / maxf(total_damage(dealt), 1.0)}


static func total_damage(dealt: Dictionary = {}) -> float:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	var t: float = 0.0
	for src in dealt:
		t += float((dealt[src] as Array)[0])
	return t


static func slot_totals(slot: String, dealt: Dictionary = {}, gain: Dictionary = {}) -> Dictionary:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	if gain.is_empty():
		gain = BalanceLogScript.gain_snapshot()
	var out: Dictionary = {"dmg": 0.0, "hits": 0, "crit": 0, "heal": 0.0, "shield": 0.0}
	var parts: Dictionary = {}
	for src in dealt.keys():
		var s: String = str(src)
		if is_weapon(s) or slot_of(s) != slot:
			continue
		var r: Array = dealt[src]
		out["dmg"] += float(r[0])
		out["hits"] += int(r[1])
		out["crit"] += int(r[2])
		var nm: String = source_name(s)
		var part: Dictionary = parts.get(nm, {"name": nm, "dmg": 0.0, "heal": 0.0, "shield": 0.0})
		part["dmg"] += float(r[0])
		parts[nm] = part
	for src in gain.keys():
		var s2: String = str(src)
		if slot_of(s2) != slot:
			continue
		var g: Array = gain[src]
		out["heal"] += float(g[0])
		out["shield"] += float(g[1])
		var nm2: String = source_name(s2)
		var part2: Dictionary = parts.get(nm2, {"name": nm2, "dmg": 0.0, "heal": 0.0, "shield": 0.0})
		part2["heal"] += float(g[0])
		part2["shield"] += float(g[1])
		parts[nm2] = part2
	var list: Array = parts.values()
	list.sort_custom(func(a, b): return float(a["dmg"]) + float(a["heal"]) + float(a["shield"]) > float(b["dmg"]) + float(b["heal"]) + float(b["shield"]))
	out["parts"] = list
	var prev: Dictionary = BalanceLogScript.prevented_snapshot()
	out["prevented"] = 0.0
	for src3 in prev.keys():
		if slot_of(str(src3)) == slot:
			out["prevented"] += float(prev[src3])
	var util_out: Dictionary = {}
	var util: Dictionary = BalanceLogScript.util_snapshot()
	for src4 in util.keys():
		if slot_of(str(src4)) != slot:
			continue
		var row: Dictionary = util[src4]
		for m in row.keys():
			util_out[m] = float(util_out.get(m, 0.0)) + float(row[m])
	out["util"] = util_out
	return out


const UTIL_LABELS := {
	"ally": "Dostlardan üstlenilen hasar",
	"during_w": "Etki sürerken silah hasarı",
	"during": "Etki sürerken verilen hasar",
	"root": "Sabitlenen yaratık", "slow": "Yavaşlatılan yaratık", "fear": "Korkutulan yaratık", "freeze": "Dondurulan yaratık",
	"stun": "Sersemletilen yaratık", "mad": "Çıldırtılan yaratık",
	"surge": "Güçlendirilmiş atış", "bombs": "Patlatılan bomba", "gold": "Kazanılan altın", "souls": "Toplanan ruh",
	"summon": "Çağrılan", "reborn": "Diriltilen iskelet", "passenger": "Süpürgeye binen arkadaş", "flower": "Alınan çiçek",
	"riposte": "Karşı darbe", "volley": "Üçlü atış", "order": "Verilen emir", "charge_hit": "Hücumla vurulan yaratık",
	"uses": "Kullanım", "discount": "Dükkan indirimiyle tasarruf (altın)", "profit": "Toplam kâr (altın)",
	"ap": "Kazanılan kalıcı güç", "execute": "İnfaz edilen düşman",
	"orbs": "Çekilen XP kristali", "xp_pulled": "Çekilen XP",
	"taunt": "Üstüne çekilen yaratık", "hide": "Çalıya saklanma", "pounce": "Yetenek hedefine atlama",
	"eaten": "Yenen yaratık", "chest": "Getirilen sandık", "found": "Toplanan eşya", "given": "Sepetten verilen eşya",
	"push": "İtilen yaratık", "honey": "Verilen bal", "mark": "İşaretlenen yaratık", "glide": "Kanatlanma",
}
const UTIL_DAMAGE := ["during_w", "during"]
const UTIL_GOLD := ["gold", "discount", "profit"]


static func util_lines(util: Dictionary, ink: Dictionary) -> PackedStringArray:
	var c_dmg: String = str(ink.get("damage", "#a82a1e"))
	var c_sh: String = str(ink.get("shield", "#2a58a8"))
	var c_gold: String = str(ink.get("value", "#9a6a10"))
	var out: PackedStringArray = []
	var metrics: Array = UTIL_LABELS.keys()
	for m in util.keys():
		if not metrics.has(m):
			metrics.append(m)
	for m in metrics:
		if float(util.get(m, 0.0)) > 0.0:
			var col: String = c_dmg if UTIL_DAMAGE.has(m) else (c_gold if UTIL_GOLD.has(m) else c_sh)
			out.append("• %s: [color=%s][b]%s[/b][/color]" % [Loc.t(str(UTIL_LABELS.get(m, m))), col, fmt(float(util[m]))])
	return out


static func skill_rows(char_id: int, dealt: Dictionary = {}, gain: Dictionary = {}) -> Array:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	if gain.is_empty():
		gain = BalanceLogScript.gain_snapshot()
	var total: float = total_damage(dealt)
	var def: Dictionary = Characters.get_def(char_id)
	var names := {"q": str(def.get("skill_name", "")), "e": str(def.get("skill2_name", "")), "r": str(def.get("skill3_name", "")),
			"p": str(def.get("passive_name", "Pasif")), "f": "Ruhani yetenek"}
	var icons := {"q": str(def.get("skill_icon", "")), "e": str(def.get("skill2_icon", "")), "r": str(def.get("skill3_icon", "")),
			"p": str(def.get("passive_icon", "")), "f": str(SpiritualSkillsScript.get_def(GameManager.selected_spiritual).get("icon", ""))}
	names["f"] = str(SpiritualSkillsScript.get_def(GameManager.selected_spiritual).get("name", "Ruhani yetenek"))
	var labels := {"q": "Q", "e": "E", "r": "R", "p": "P", "f": "F", "diger": "+"}
	var rows: Array = []
	for slot in SLOT_ORDER + [SLOT_OTHER]:
		var t: Dictionary = slot_totals(slot, dealt, gain)
		if float(t["dmg"]) <= 0.0 and float(t["heal"]) <= 0.0 and float(t["shield"]) <= 0.0:
			continue
		rows.append({"slot": slot, "label": labels[slot], "icon": icons.get(slot, ""), "name": names.get(slot, "Diğer: evcil, eşya, süregelen"), "dmg": float(t["dmg"]),
				"heal": float(t["heal"]), "shield": float(t["shield"]),
				"crit_pct": (100.0 * float(t["crit"]) / float(maxi(int(t["hits"]), 1))) if int(t["hits"]) > 0 else 0.0,
				"share": float(t["dmg"]) / maxf(total, 1.0)})
	return rows


static func fmt(v: float) -> String:
	var n: int = int(round(v))
	if n >= 10_000_000:
		return Loc.t("%.1f Mn") % (n / 1_000_000.0)
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


const ICON_SLOT := {"PassiveIcon": "p", "SkillIcon": "q", "Skill2Icon": "e", "Skill3Icon": "r", "SpiritIcon": "f"}


static func tooltip_bbcode(slot: String, ink: Dictionary) -> String:
	var t: Dictionary = slot_totals(slot)
	var c_dmg: String = str(ink.get("damage", "#a82a1e"))
	var c_hp: String = str(ink.get("health", "#2f7a1f"))
	var c_sh: String = str(ink.get("shield", "#2a58a8"))
	var c_dim: String = str(ink.get("cooldown", "#5e3f24"))
	var lines: PackedStringArray = []
	if float(t["dmg"]) > 0.0:
		var crit: String = ""
		if int(t["hits"]) > 0:
			crit = Loc.t("  [color=%s](%d isabet, kritik %%%d)[/color]") % [c_dim, int(t["hits"]), int(round(100.0 * float(t["crit"]) / float(int(t["hits"]))))]
		lines.append(Loc.t("• Hasar: [color=%s][b]%s[/b][/color]%s") % [c_dmg, fmt(float(t["dmg"])), crit])
	if float(t["heal"]) > 0.0:
		lines.append(Loc.t("• Can: [color=%s][b]%s[/b][/color]") % [c_hp, fmt(float(t["heal"]))])
	if float(t["shield"]) > 0.0:
		lines.append(Loc.t("• Kalkan: [color=%s][b]%s[/b][/color]") % [c_sh, fmt(float(t["shield"]))])
	if float(t.get("prevented", 0.0)) > 0.0:
		lines.append(Loc.t("• Engellenen hasar: [color=%s][b]%s[/b][/color]") % [c_sh, fmt(float(t["prevented"]))])
	var util_rows: Dictionary = (t.get("util", {}) as Dictionary).duplicate()
	if slot == SLOT_P:
		util_rows.erase("souls")
	lines.append_array(util_lines(util_rows, ink))
	var live: PackedStringArray = live_lines(slot, ink)
	if lines.is_empty():
		if not live.is_empty():
			return "\n".join(live)
		return Loc.t("[color=%s]Bu oyunda henüz bir etkisi olmadı.[/color]") % c_dim
	var parts: Array = t["parts"]
	if parts.size() > 1:
		for p in parts:
			var bits: PackedStringArray = []
			if float(p["dmg"]) > 0.0:
				bits.append(Loc.t("%s hasar") % fmt(float(p["dmg"])))
			if float(p["heal"]) > 0.0:
				bits.append(Loc.t("%s can") % fmt(float(p["heal"])))
			if float(p["shield"]) > 0.0:
				bits.append(Loc.t("%s kalkan") % fmt(float(p["shield"])))
			if not bits.is_empty():
				lines.append("[color=%s]   %s: %s[/color]" % [c_dim, Loc.t(str(p["name"])), ", ".join(bits)])
	lines.append_array(live)
	return "\n".join(lines)


static func live_lines(slot: String, ink: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if slot == SLOT_F:
		return spirit_live_lines(ink)
	if slot == "r" and int(Characters.get_def(GameManager.selected_char_id).get("skill3", -1)) == PixieMath.R_SKILL_ID:
		return pixie_form_lines(ink)
	if slot != SLOT_P:
		return out
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var p: Node = tree.get_first_node_in_group("player") if tree != null else null
	if p == null:
		return out
	var c_val: String = str(ink.get("value", "#9a6a10"))
	var lbl := func(label: String, value: String) -> String:
		return Loc.t("• Şu an: [color=%s][b]%s[/b][/color] %s") % [c_val, Loc.pct(value), Loc.t(label)]
	if GameManager.selected_char_id == 11 and p.has_method("get_necro_souls"):
		out.append(lbl.call("ruh", str(int(p.call("get_necro_souls")))))
	match int(Characters.get_def(GameManager.selected_char_id).get("skill", -1)):
		11:
			out.append(lbl.call("silah hızı", "+%%%d" % int(round(100.0 * minf(float(p.get("level")) * 0.01, 0.3)))))
		43:
			var mv: int = int(p.get("_matthew_move_percent"))
			out.append(lbl.call(Loc.t("hareket hızı (+%%%s silah hızı)") % str(snappedf(mv * 0.5, 0.5)), "+%%%d" % mv))
		36:
			out.append(lbl.call("güç yükü", str(int(p.get("_talon_passive_stacks")))))
		18:
			out.append(lbl.call("güç (altından)", "+%d" % int(p.get("_korsan_gold_ap_applied"))))
		63:
			out.append(lbl.call("güç (peri neşesinden)", "+%d" % int(round(float(p.call("get_pixie_joy_power"))))))
		51:
			out.append(lbl.call("şans", "+%d" % int(round(float(p.get("_cadi_passive_luck"))))))
	return out


static func pixie_form_lines(ink: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var p: Node = tree.get_first_node_in_group("player") if tree != null else null
	if p == null or not p.has_method("get_pixie_form_power"):
		return out
	var power: float = float(p.get("damage_bonus")) - float(p.call("get_pixie_form_power")) - float(p.call("get_pixie_joy_power"))
	out.append(Loc.t("• Şu an: [color=%s][b]%s[/b][/color] %s") % [str(ink.get("value", "#9a6a10")), Loc.pct("+%%%d" % int(round(PixieMath.form_stats(power) * 100.0))), Loc.t("final formunun artışı")])
	return out


static func spirit_live_lines(ink: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var c_val: String = str(ink.get("value", "#9a6a10"))
	var fmt_line := "• Şu an: [color=%s][b]%s[/b][/color] %s"
	match str(GameManager.selected_spiritual):
		SpiritualSkillsScript.PARA:
			out.append(Loc.t(fmt_line) % [c_val, Loc.pct("%%%d" % int(round(GameManager.shop_discount_fraction() * 100.0))), Loc.t("dükkan indirimi")])
		SpiritualSkillsScript.SAVAS_SEVKI:
			var tree: SceneTree = Engine.get_main_loop() as SceneTree
			var p: Node = tree.get_first_node_in_group("player") if tree != null else null
			if p != null:
				out.append(Loc.t(fmt_line) % [c_val, "%d/%d" % [int(p.get("_savas_sevki_stacks")), SpiritualSkillsScript.savas_sevki_threshold(int(p.get("_savas_sevki_conversions")))], Loc.t("savaş şevki")])
		SpiritualSkillsScript.TOPLAYICI:
			var tree2: SceneTree = Engine.get_main_loop() as SceneTree
			var p2: Node = tree2.get_first_node_in_group("player") if tree2 != null else null
			if p2 != null and p2.has_method("get_toplayici_time_left"):
				out.append(Loc.t(fmt_line) % [c_val, Loc.t("%d sn") % int(ceil(float(p2.call("get_toplayici_time_left")))), Loc.t("sonraki çekiş")])
	return out


const PET_SOURCES := {
	"kopek": ["s:matthew_kopek"],
	"kelebek": ["s:kelebek_ruhu"],
	"peri": ["s:evcil_peri"],
	"slime": ["s:evcil_slime"],
	"hayalet": ["s:evcil_hayalet"],
	"ayi": ["s:evcil_ayi"],
	"dovuscu": ["s:evcil_dovuscu"],
	"araknea": ["s:evcil_araknea"],
	"cin": ["s:evcil_cin"],
	"paskalya": ["s:evcil_paskalya"],
	"damla": ["s:evcil_damla"],
	"balon": ["s:evcil_balon"],
	"fok": ["s:evcil_fok"],
	"kaplumbaga": ["s:evcil_kaplumbaga"],
	"ari": ["s:evcil_ari"],
	"penguen": ["s:evcil_penguen"],
	"baykus": ["s:evcil_baykus"],
}


static func pet_totals(key: String, dealt: Dictionary = {}, gain: Dictionary = {}, prevented: Dictionary = {}) -> Dictionary:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	if gain.is_empty():
		gain = BalanceLogScript.gain_snapshot()
	if prevented.is_empty():
		prevented = BalanceLogScript.prevented_snapshot()
	var out: Dictionary = {"dmg": 0.0, "hits": 0, "crit": 0, "heal": 0.0, "shield": 0.0, "prevented": 0.0, "util": {}}
	var util_all: Dictionary = BalanceLogScript.util_snapshot()
	for src in PET_SOURCES.get(key, []):
		var urow: Dictionary = util_all.get(src, {})
		for m in urow.keys():
			(out["util"] as Dictionary)[m] = float((out["util"] as Dictionary).get(m, 0.0)) + float(urow[m])
		var r: Array = dealt.get(src, [0.0, 0, 0])
		out["dmg"] += float(r[0])
		out["hits"] += int(r[1])
		out["crit"] += int(r[2])
		var g: Array = gain.get(src, [0.0, 0.0])
		out["heal"] += float(g[0])
		out["shield"] += float(g[1])
		out["prevented"] += float(prevented.get(src, 0.0))
	return out


static func pet_tooltip_bbcode(key: String, ink: Dictionary) -> String:
	var t: Dictionary = pet_totals(key)
	var c_dmg: String = str(ink.get("damage", "#a82a1e"))
	var c_hp: String = str(ink.get("health", "#2f7a1f"))
	var c_sh: String = str(ink.get("shield", "#2a58a8"))
	var c_dim: String = str(ink.get("cooldown", "#5e3f24"))
	var lines: PackedStringArray = []
	if float(t["dmg"]) > 0.0:
		var extra: String = ""
		if int(t["hits"]) > 0:
			extra = Loc.t("  [color=%s](%d isabet)[/color]") % [c_dim, int(t["hits"])]
		lines.append(Loc.t("• Hasar: [color=%s][b]%s[/b][/color]%s") % [c_dmg, fmt(float(t["dmg"])), extra])
	if float(t["prevented"]) > 0.0:
		lines.append(Loc.t("• Engellenen hasar: [color=%s][b]%s[/b][/color]") % [c_sh, fmt(float(t["prevented"]))])
	if float(t["heal"]) > 0.0:
		lines.append(Loc.t("• İyileştirme: [color=%s][b]%s[/b][/color]") % [c_hp, fmt(float(t["heal"]))])
	if float(t["shield"]) > 0.0:
		lines.append(Loc.t("• Kalkan: [color=%s][b]%s[/b][/color]") % [c_sh, fmt(float(t["shield"]))])
	lines.append_array(util_lines(t.get("util", {}), ink))
	var live: PackedStringArray = pet_live_lines(key, ink)
	if lines.is_empty():
		if not live.is_empty() and PetCatalogScript.is_simple(key):
			return "\n".join(live)
		if not live.is_empty():
			return "\n".join(live) + "\n" + Loc.t("[color=%s]Bu oyunda henüz bir şey yapmadı.[/color]") % c_dim
		return Loc.t("[color=%s]Bu oyunda henüz bir şey yapmadı.[/color]") % c_dim
	lines.append_array(live)
	return "\n".join(lines)


static func pet_live_lines(key: String, ink: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var c_val: String = str(ink.get("value", "#9a6a10"))
	var fmt_line := "• Şu an: [color=%s][b]%s[/b][/color] %s"
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var p: Node = tree.get_first_node_in_group("player") if tree != null else null
	match key:
		"kelebek":
			out.append(Loc.t(fmt_line) % [c_val, Loc.pct("+%%%d" % int(round(PetCatalogScript.KELEBEK_ATTACK_SPEED * 100.0))), Loc.t("silah hızı")])
		"slime":
			out.append(Loc.t(fmt_line) % [c_val, Loc.pct("-%%%d" % int(round(PetCatalogScript.SLIME_ULT_CDR * 100.0))), Loc.t("ulti bekleme süresi")])
			if p != null and p.has_method("slime_buff_active") and p.call("slime_buff_active") == true:
				out.append(Loc.t("• Büyü açık, kalan: [color=%s][b]%s[/b][/color]") % [c_val, Loc.t("%.1f sn") % float(p.get("_slime_buff_timer"))])
		"hayalet":
			out.append(Loc.t(fmt_line) % [c_val, Loc.pct("+%%%d" % int(round(PetCatalogScript.HAYALET_DODGE * 100.0))), Loc.t("sıvışma")])
			if p != null and p.get("_ghost_cover_timer") != null and float(p.get("_ghost_cover_timer")) > 0.0:
				out.append(Loc.t("• Örtü açık, kalan: [color=%s][b]%s[/b][/color]") % [c_val, Loc.t("%.1f sn") % float(p.get("_ghost_cover_timer"))])
	if PetCatalogScript.is_simple(key):
		for line: Array in PetCatalogScript.stat_lines(key):
			out.append(Loc.t(fmt_line) % [c_val, str(line[0]), Loc.t(str(line[1]))])
	var sp: Node = p.get_node_or_null("BasitEvcil") if p != null else null
	var act: Object = sp.get("act") if sp != null and str(sp.get("kind")) == key else null
	if act != null:
		match key:
			"cin":
				out.append(Loc.t("• Sonraki sandık: [color=%s][b]%s[/b][/color]") % [c_val, Loc.t("%d sn") % int(ceilf(maxf(0.0, float(act.get("timer")))))])
			"paskalya":
				out.append(Loc.t("• Sepette: [color=%s][b]%d[/b][/color]") % [c_val, (act.get("basket") as Array).size()])
	return out
