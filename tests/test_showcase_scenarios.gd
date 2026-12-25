extends Node

## Evcil / ruhani önizleme senaryoları: her anahtarın kendi senaryosu var, adımlar yöneticinin bildiği işler, yerler sahnenin içinde.
## Görsel denetim: tools/antrenman/senaryo_paralel.ps1

const ScenariosScript := preload("res://scripts/showcase_scenarios.gd")
const ScenesScript := preload("res://scripts/showcase_scenes.gd")
const DirectorScript := preload("res://scripts/showcase_director.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SpiritualSkillsScript := preload("res://scripts/spiritual_skills.gd")
const EnemyKinds := ["iskelet1", "slime1", "ork1", "lich1"]
const AREA := Rect2(-142.0, -82.0, 360.0, 145.0)
const FIELDS := ["anlat", "silah", "guc", "kritik", "kukla", "yaratik", "yaratik_can", "yaratik_hasar", "muttefik", "can", "kalkan", "m_can", "m_kalkan",
	"taban", "yer", "sevk", "sure", "adimlar"]
const ACTIONS := ["bas", "can", "kalkan", "kalkan_ver", "git", "dolas", "evcil", "evcil_can", "ulti", "yetenek", "xp", "altin", "sandik", "cali", "topla", "sepet", "bag"]


func _all() -> Array:
	var out: Array = []
	for key: String in ScenariosScript.PET:
		out.append(["pet", key, ScenariosScript.get_for("pet", key)])
	for key: String in ScenariosScript.SPIRIT:
		out.append(["spirit", key, ScenariosScript.get_for("spirit", key)])
	return out


func test_every_playable_pet_and_spirit_has_its_own_story() -> void:
	for key: String in PetCatalog.KEYS:
		if PetCatalog.SHELVED.has(key):
			continue
		assert(ScenariosScript.PET.has(key), "senaryosu olmayan evcil: " + key)
	for key: String in ScenariosScript.PET:
		assert(PetCatalog.is_valid(key), "bilinmeyen evcil: " + key)
	for key: String in SpiritualSkillsScript.ORDER:
		assert(ScenariosScript.SPIRIT.has(key), "senaryosu olmayan ruhani: " + key)
	assert(ScenariosScript.SPIRIT.size() == SpiritualSkillsScript.ORDER.size())
	assert(ScenariosScript.get_for("pet", "yok").is_empty() and ScenariosScript.get_for("weapon", "adc").is_empty())


func test_story_rows_are_valid_and_stay_on_the_stage() -> void:
	for row: Array in _all():
		var name: String = "%s:%s" % [row[0], row[1]]
		var s: Dictionary = row[2]
		for f: String in s:
			assert(FIELDS.has(f), "%s bilinmeyen alan %s" % [name, f])
		assert(str(s.get("anlat", "")).length() > 20, name + " anlatımı yok")
		assert(float(s.get("sure", 0.0)) >= 3.0, name + " süre")
		for v: Vector2 in s.get("kukla", []):
			assert(AREA.has_point(v), name + " kukla sahne dışında")
		for e: Array in s.get("yaratik", []):
			assert(EnemyKinds.has(str(e[0])) and AREA.has_point(e[1]), "%s yaratık %s" % [name, e])
		var last: float = 0.0
		for st: Array in s.get("adimlar", []):
			assert(ACTIONS.has(str(st[1])), "%s bilinmeyen adım %s" % [name, st[1]])
			assert(float(st[0]) >= last and float(st[0]) < float(s["sure"]), "%s adım sırası / süresi %s" % [name, st])
			last = float(st[0])
			if st.size() > 2 and st[2] is Vector2 and str(st[1]) != "bas":
				assert(AREA.has_point(st[2]), "%s adım yeri %s" % [name, st])
		assert(float(s.get("yaratik_hasar", 1.0)) > 0.0)


func test_active_spirits_press_their_key_and_stage_matches() -> void:
	for key: String in ["can", "adc", "tank", "taktik", "toplayici", "hucum", "zaman"]:
		var pressed: bool = false
		for st: Array in ScenariosScript.SPIRIT[key]["adimlar"]:
			pressed = pressed or str(st[1]) == "bas"
		assert(pressed, key + " tuşa basmıyor")
	for row: Array in _all():
		var plan: Dictionary = ScenesScript.stage_for(1, str(row[0]), [], 0, str(row[1]))
		var s: Dictionary = row[2]
		assert(bool(plan["kukla"]) == s.has("kukla"), "%s kukla planı" % row[1])
		assert((plan["foes"] as Dictionary).is_empty() == not s.has("yaratik"), "%s yaratık planı" % row[1])
		assert((int(plan["ally"]) > 0) == s.has("muttefik"), "%s müttefik planı" % row[1])


func test_bond_part_mirrors_loss_and_helps_the_weaker() -> void:
	assert(is_equal_approx(DirectorScript._bond_part(-10.0, false), -10.0 * SpiritualSkillsScript.KALKAN_BAGI_MIRROR_RATIO))
	assert(is_equal_approx(DirectorScript._bond_part(-10.0, true), -10.0 * SpiritualSkillsScript.KALKAN_BAGI_MIRROR_RATIO))
	assert(is_equal_approx(DirectorScript._bond_part(10.0, true), 10.0 * SpiritualSkillsScript.KALKAN_BAGI_WEAKER_GAIN_RATIO))
	assert(DirectorScript._bond_part(0.4, true) == 0.0, "yenilenme kırıntısı bağı titretmez")


func test_restage_hides_old_foes_and_reports_only_real_kills() -> void:
	var g := GDScript.new()
	g.source_code = "extends Node2D\nvar is_dead := false\nvar max_health := 10.0\nvar health := 10.0\nfunc dismiss_without_reward() -> void:\n\tis_dead = true\n"
	g.reload()
	var f: Node2D = (load("res://scripts/showcase_foes.gd") as GDScript).new()
	add_child(f)
	f.set_physics_process(false)
	var a: Node2D = g.new()
	var b: Node2D = g.new()
	for n: Node2D in [a, b]:
		f.add_child(n)
		f._live.append({"node": n, "kind": "iskelet1", "hp": 10.0})
	var fell: Array = []
	f.connect("fell", func(p: Vector2) -> void: fell.append(p))
	a.is_dead = true
	f.call("_watch_staged")
	assert(fell.size() == 1 and f.live().size() == 1, "ölen yaratık bir kez bildirilir")
	f.call("restage", [], Vector2.ZERO, 1.0)
	assert(b.is_dead and not b.visible and f.live().is_empty(), "eski yaratık görünmeden gider")
	f.call("_watch_staged")
	assert(fell.size() == 1, "sahne yenileme öldürme sayılmaz")
	f.queue_free()
