extends Node
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

## Madde 388 -> 432: level atlama pazarı. Kart ekranı yalnız kart seçtirir ve seçince kapanır; pazar ayrı ekran
## (level_market_screen.gd) - EŞYALAR (6) + GELİŞTİRMELER (3) iki bölüm, tek KARIŞTIR, KAYDET (karıştırma ve sonraki pazarda
## kalır) + YASAKLA (en çok 3, koşu boyu çıkmaz). Fiyat/satın alma demirci + satıcı kurallarıyla aynı.

const Market := preload("res://scripts/level_market.gd")
const Logic := preload("res://scripts/weapon_shop_logic.gd")
const MetaProgressTestScript := preload("res://scripts/meta_progress.gd")
const MarketScreenScript := preload("res://scripts/level_market_screen.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")


class FakePlayer extends Node2D:
	var level: int = 12
	var luck: float = 0.0
	var max_health: float = 300.0
	var is_chat_typing: bool = false
	var bought_weapons: Array = []
	var cards: Array = []

	func get_upgrade_count(_id: String) -> int:
		return 0

	func get_max_owned_weapons() -> int:
		return 3

	func get_max_item_slots() -> int:
		return 9

	func buy_weapon_copy(key: String, _level: int) -> bool:
		bought_weapons.append(key)
		return true

	func apply_enchant_choice(card: Dictionary) -> void:
		cards.append(card)
		ShieldEnchantDefs.apply(card)
		if str(card.get("type", "")) == "wgroup":
			EnchantDefs.add_group(GameManager.owned_weapons[int(card["slot"])]["enchant"], int(card["g"]))

	func acquire_item(key: String, plan: Dictionary = {}, _paid: int = 0) -> bool:
		for idx in (plan.get("consume", []) as Array).duplicate():
			GameManager.owned_items.remove_at(int(idx))
		GameManager.owned_items.append({"key": key})
		return true


var _saved: Dictionary = {}


func _save_state() -> void:
	_saved = {"gold": GameManager.gold, "weapons": GameManager.owned_weapons.duplicate(true), "enchant": GameManager.shield_enchant,
		"ups": GameManager.shield_enchant_ups.duplicate(true), "shards": GameManager.weapon_shards,
		"items": GameManager.owned_items.duplicate(true), "free": GameManager.free_rerolls_per_card,
		"msaved": GameManager.market_saved.duplicate(true), "mbanned": GameManager.market_banned.duplicate()}
	GameManager.gold = 1480
	GameManager.weapon_shards = 17
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("uzunkilic", 1, 0)]
	EnchantDefs.ensure_trait(GameManager.owned_weapons[0])
	GameManager.shield_enchant = ""
	GameManager.shield_enchant_ups = []
	GameManager.owned_items = [{"key": "kanli_yakut"}]
	GameManager.free_rerolls_per_card = 0
	GameManager.market_saved = []
	GameManager.market_banned = []
	_saved["hints"] = [UISound.key_hints_enabled, UISound.key_hint_uses.duplicate(), UISound.key_hints_save, UISound.key_hints_manual]
	UISound.key_hints_save = false  ## tuş ipucu sayaçları kullanıcının ayar dosyasına yazılmasın
	UISound.key_hints_enabled = true
	UISound.key_hints_manual = false
	UISound.key_hint_uses = {}
	MetaProgressTestScript.unlock_all_override = true


func _restore_state() -> void:
	MetaProgressTestScript.unlock_all_override = false
	GameManager.gold = int(_saved["gold"])
	GameManager.weapon_shards = int(_saved["shards"])
	GameManager.owned_weapons = _saved["weapons"]
	GameManager.shield_enchant = str(_saved["enchant"])
	GameManager.shield_enchant_ups = _saved["ups"]
	GameManager.owned_items = _saved["items"]
	GameManager.free_rerolls_per_card = int(_saved["free"])
	GameManager.market_saved = _saved["msaved"]
	GameManager.market_banned = _saved["mbanned"]
	if _saved.has("hints"):
		UISound.key_hints_enabled = bool(_saved["hints"][0])
		UISound.key_hint_uses = _saved["hints"][1]
		UISound.key_hints_save = bool(_saved["hints"][2])
		UISound.key_hints_manual = bool(_saved["hints"][3])


func _ids(arr: Array) -> Array:
	return arr.map(func(e: Dictionary) -> String: return Market.offer_id(e))


## Kullanıcı: "geliştirmelerin de pazarda ayrı bir bölmesi olsun ... 6 eşya ve 3 geliştirme". Bölüm türleri karışmaz, çekilişte
## tekrar yok, havuz her türü kapsar; kalkan türü yalnız Standart'ta, kalkan geliştirmesi yalnız tür alınınca.
## Madde 877 (kullanıcı: "silahların ve mana kalkanlarının ayrı bir yerde satıldığı bir panel"): üç bölüm - SİLAH & KALKAN (4: 2 silah +
## 2 kalkan türü, biri yetmezse öteki doldurur), EŞYALAR (6, yalnız eşya), GELİŞTİRMELER (3).
func test_offers_split_into_three_sections() -> void:
	_save_state()
	var p := FakePlayer.new()
	add_child(p)
	var pool: Dictionary = Market.candidates(p)
	var up_pool: int = (pool["wgroup"] as Array).size() + (pool["upgrade"] as Array).size() + (pool["stier"] as Array).size()
	var w_pool: int = (pool["weapon"] as Array).size()
	var s_pool: int = (pool["shield"] as Array).size()
	assert(w_pool >= 2 and s_pool >= 2, "deneme havuzunda en az 2 silah + 2 kalkan türü: %d %d" % [w_pool, s_pool])
	assert(Market.SECTIONS == ["items", "arms", "upgrades"], "sekme sırası EŞYALAR / SİLAH & KALKAN / GELİŞTİRME (madde 1230)")
	var seen: Dictionary = {}
	for n in 200:
		var o: Dictionary = Market.open_offers(p)
		assert((o["arms"] as Array).size() == Market.ARMS_COUNT, "silah & kalkan bölümü 4: %d" % (o["arms"] as Array).size())
		assert((o["items"] as Array).size() == Market.ITEM_COUNT and Market.ITEM_COUNT == 3, "eşya bölümü 3 efsanevi: %d" % (o["items"] as Array).size())
		assert((o["upgrades"] as Array).size() == up_pool and _ids(o["upgrades"]) == _ids(Market.upgrade_offers(p)), "geliştirme bölümü rastgele değil, hepsi: %d/%d" % [(o["upgrades"] as Array).size(), up_pool])
		var ids: Array = _ids(o["arms"]) + _ids(o["items"]) + _ids(o["upgrades"])
		for id in ids:
			assert(ids.count(id) == 1, "aynı pazarda tekrar: %s" % id)
		var types: Array = (o["arms"] as Array).map(func(e: Dictionary) -> String: return str(e["type"]))
		assert(types.count("weapon") == 2 and types.count("shield") == 2, "2 silah + 2 kalkan türü: %s" % [types])
		assert(types.find("shield") > types.rfind("weapon"), "silahlar önce, kalkanlar sonra: %s" % [types])
		for e: Dictionary in o["arms"]:
			assert(Market.section_of(e) == "arms", "silah/kalkan kendi bölümünde: %s" % e)
			seen[e["type"]] = true
			if e["type"] == "weapon":
				assert(not GameManager.owns_weapon(str(e["key"])), "sahip olunan silah satılmaz")
		for e: Dictionary in o["items"]:
			assert(e["type"] == "item" and Market.section_of(e) == "items", "eşya bölümünde yalnız eşya: %s" % e)
			assert(Items.kademe(str(e["key"])) == 3, "eşya bölümünde yalnız efsanevi: %s" % e)
			seen["item3"] = true
			if Items.kademe(str(e["key"])) >= Items.KADEME_EPIK:
				assert(not Items.owns(GameManager.owned_items, str(e["key"])), "tekil eşya ikinci kez çıkmaz")
		for e: Dictionary in o["upgrades"]:
			assert(e["type"] == "wgroup", "tür alınmadan kalkan geliştirmesi çıkmaz / bölüm yalnız geliştirme: %s" % e)
			seen[e["type"]] = true
		for e: Dictionary in o["arms"] + o["items"] + o["upgrades"]:
			var d: Dictionary = Market.describe(e, p)
			assert(str(d["name"]) != "" and str(d["tag"]) != "" and d["tex"] is Texture2D, "her seçeneğin adı/türü/simgesi olmalı: %s" % e)
	for k: String in ["weapon", "shield", "item3", "wgroup"]:
		assert(seen.has(k), "200 çekilişte %s hiç çıkmadı: %s" % [k, seen.keys()])
	## kalkan türü seçilince: kalkan satılmaz, 4 yuvayı silahlar doldurur; kalkan geliştirmesi GELİŞTİRMELER'e girer
	GameManager.shield_enchant = "shield_kale"
	GameManager.shield_enchant_ups = [0, 0]
	var up_seen: bool = false
	for n in 100:
		var o2: Dictionary = Market.open_offers(p)
		assert((o2["arms"] as Array).size() == mini(Market.ARMS_COUNT, w_pool), "kalkansız bölümü silahlar doldurur: %d" % (o2["arms"] as Array).size())
		for e: Dictionary in o2["arms"]:
			assert(e["type"] == "weapon", "tür seçildikten sonra başka tür satılmaz")
		for e: Dictionary in o2["upgrades"]:
			up_seen = up_seen or e["type"] == "upgrade"
	assert(up_seen, "tür alınınca kalkan geliştirmesi GELİŞTİRMELER bölümüne girer")
	## kayıtlı kalkan yerinde kalınca kotası dolu sayılır (2 kalkanı aşmaz)
	GameManager.shield_enchant = ""
	GameManager.shield_enchant_ups = []
	var o3: Dictionary = Market.open_offers(p)
	var sh: Dictionary = (o3["arms"] as Array).filter(func(e: Dictionary) -> bool: return e["type"] == "shield")[0]
	Market.set_saved(sh, true)
	for n in 30:
		var r: Dictionary = Market.reroll(p, o3)
		var t2: Array = (r["arms"] as Array).map(func(e: Dictionary) -> String: return str(e["type"]))
		assert(t2.count("shield") == 2 and t2.count("weapon") == 2 and _ids(r["arms"]).has(Market.offer_id(sh)), "kayıtlı kalkan + 1 yeni kalkan + 2 silah: %s" % [t2])
	GameManager.market_saved = []
	p.free()
	_restore_state()


## Fiyat/parçacık/engel demirci + satıcı kuralıyla aynı, satın alma onların yolundan geçer, alınan seçenek ikinci kez alınmaz.
func test_buying_uses_the_smithy_and_merchant_rules() -> void:
	_save_state()
	var p := FakePlayer.new()
	add_child(p)
	var w: Dictionary = {"type": "weapon", "key": "mizrak"}
	assert(Market.price(w) == 0 and Market.shards(w) == 10, "silah yalnız parçacık ister")
	var gold: int = GameManager.gold
	assert(Market.buy(p, w) and bool(w["sold"]), "silah alınır")
	assert(GameManager.gold == gold and GameManager.weapon_shards == 7 and p.bought_weapons == ["mizrak"], "yalnız 10 parçacık düşer")
	assert(not Market.buy(p, w) and Market.block_reason(p, w) == "Alındı", "alınan seçenek ikinci kez alınmaz")
	var kolye: Dictionary = {"type": "item", "key": "kemik_kolye"}
	var plan: Dictionary = Items.plan_purchase("kemik_kolye", GameManager.owned_items)
	assert(Market.price(kolye) == GameManager.apply_shop_discount(int(plan["cost"])) and Market.price(kolye) < Items.cost("kemik_kolye"),
		"tarif indirimi (Kanlı Yakut sende): %d" % Market.price(kolye))
	assert(Market.full_price(kolye) == GameManager.apply_shop_discount(Items.cost("kemik_kolye")), "üstü çizili tam fiyat")
	gold = GameManager.gold
	var cost: int = Market.price(kolye)
	assert(Market.buy(p, kolye) and GameManager.gold == gold - cost, "eşya satıcının yoluyla alınır")
	assert(Items.owns(GameManager.owned_items, "kemik_kolye") and not Items.owns(GameManager.owned_items, "kanli_yakut"), "tarif parçası tüketilir")
	var kale: Dictionary = {"type": "shield", "key": "shield_kale"}
	var savas: Dictionary = {"type": "shield", "key": "shield_savas"}
	assert(Market.shards(kale) == 2, "mana kalkanı türü 2 parçacık")
	assert(Market.buy(p, kale) and GameManager.shield_enchant == "shield_kale", "mana kalkanı türü alınır")
	assert(Market.block_reason(p, savas) != "" and not Market.buy(p, savas), "ikinci tür alınamaz (demirci kuralı)")
	var up: Dictionary = {"type": "upgrade", "index": 0, "stype": "shield_kale"}
	assert(Market.price(up) == 0 and Market.shards(up) == Logic.SHARD_COST_UPGRADE)
	GameManager.gold = 0
	assert(Market.block_reason(p, up) == "" and Market.buy(p, up) and GameManager.gold == 0, "geliştirme altın istemez")
	assert(str((Items.DEFS["isik_parcacigi"] as Dictionary)["name"]) == "Işık Küresi", "eşya adı para birimi 'parçacık' ile karışmaz")
	p.free()
	_restore_state()


## Kullanıcı: "kaydetmeye basınca rerollamak veya sonraki seviyeye geçmek o eşyayı geliştirme seçeneğini v.s yok etmemeli".
## Karıştırma: kayıtlılar YERİNDE kalır, gerisi yeni (yeterli seçenek varken öncekiler geri gelmez); sonraki pazar: kayıtlılar
## bölümün başında; alınca kayıt düşer; kalıcı olarak alınamaz hâle gelen kayıt düşer, geçici engel (altın/yuva) kaydı silmez.
func test_saved_offers_survive_reroll_and_next_level() -> void:
	_save_state()
	var p := FakePlayer.new()
	add_child(p)
	for n in 20:
		GameManager.market_saved = []
		var o: Dictionary = Market.open_offers(p)
		var it: Dictionary = o["items"][2]
		var ug: Dictionary = o["upgrades"][0]
		Market.set_saved(it, true)
		Market.set_saved(ug, true)
		assert(Market.is_saved(it) and Market.is_saved(ug) and GameManager.market_saved.size() == 2, "iki kayıt")
		var before_items: Array = _ids(o["items"])
		var r: Dictionary = Market.reroll(p, o)
		assert(Market.offer_id(r["items"][2]) == Market.offer_id(it), "kayıtlı eşya karıştırmada yerinde kalır")
		assert(Market.offer_id(r["upgrades"][0]) == Market.offer_id(ug), "kayıtlı geliştirme karıştırmada yerinde kalır")
		for i in (r["items"] as Array).size():
			if i != 2:
				assert(not before_items.has(Market.offer_id(r["items"][i])), "karıştırma kayıtsız eski seçeneği geri getirdi")
		var nxt: Dictionary = Market.open_offers(p)
		assert(_ids(nxt["items"]).has(Market.offer_id(it)) and Market.offer_id(nxt["items"][0]) == Market.offer_id(it), "sonraki pazarda kayıtlı eşya başta")
		assert(Market.offer_id(nxt["upgrades"][0]) == Market.offer_id(ug), "sonraki pazarda kayıtlı geliştirme başta")
	## geçici engel: altın yok -> kayıt kalır; alınınca kayıt düşer
	GameManager.market_saved = []
	var kut: Dictionary = {"type": "item", "key": "kutsal_tilsim"}
	Market.set_saved(kut, true)
	var gold0: int = GameManager.gold
	GameManager.gold = 0
	assert(_ids(Market.open_offers(p)["items"]).has(Market.offer_id(kut)), "altın yetmese de kayıt pazarda")
	GameManager.gold = gold0
	var kopya: Dictionary = (Market.open_offers(p)["items"] as Array).filter(func(e: Dictionary) -> bool: return e["key"] == "kutsal_tilsim")[0]
	assert(Market.buy(p, kopya) and not Market.is_saved(kut), "alınca kayıt düşer")
	## kalıcı engel: silah başka yoldan alındı -> kayıt düşer; geliştirmenin kaydı yuvası değişse de silahına bağlı
	var w: Dictionary = {"type": "weapon", "key": "yay"}
	Market.set_saved(w, true)
	GameManager.owned_weapons.insert(0, EnchantDefs.new_weapon_entry("yay", 1, 0))
	EnchantDefs.ensure_trait(GameManager.owned_weapons[0])
	var o3: Dictionary = Market.open_offers(p)
	assert(not Market.is_saved(w) and not _ids(o3["arms"]).has(Market.offer_id(w)), "sahip olunan silahın kaydı düşer")
	p.free()
	_restore_state()


## Kullanıcı: "3 yasak". Yasaklanan koşu boyu hiç çekilmez, yerine ücretsiz yeni seçenek gelir, 4. yasak reddedilir, yasaklanan
## kayıtlıysa kaydı düşer; yasak kimliği silah anahtarına bağlı (yuva sırası değişse de).
func test_ban_limit_and_never_offered_again() -> void:
	_save_state()
	var p := FakePlayer.new()
	add_child(p)
	var o: Dictionary = Market.open_offers(p)
	Market.set_saved(o["arms"][0], true)
	var banned: Array = []
	for i in 3:
		var e: Dictionary = o["arms"][i]
		banned.append(Market.offer_id(e))
		assert(Market.ban(e), "yasak %d" % (i + 1))
		o["arms"] = Market.replace_at(p, o, "arms", i)
		assert((o["arms"] as Array).size() == Market.ARMS_COUNT and not banned.has(Market.offer_id(o["arms"][i])), "yerine yeni seçenek")
	assert(GameManager.market_saved.is_empty(), "yasaklanan kayıtlıysa kaydı düşer")
	assert(Market.bans_left() == 0 and not Market.ban(o["arms"][3]), "4. yasak reddedilir")
	for n in 150:
		var o2: Dictionary = Market.open_offers(p)
		for id in _ids(o2["arms"]) + _ids(o2["items"]) + _ids(o2["upgrades"]):
			assert(not banned.has(id), "yasaklı seçenek yeniden çıktı: %s" % id)
	var ug: Dictionary = {"type": "wgroup", "slot": 0, "g": 1}
	var uid: String = Market.offer_id(ug)
	assert(uid == "wgroup|uzunkilic|1", "geliştirme kimliği silah anahtarıyla: %s" % uid)
	p.free()
	_restore_state()


## Madde 396 (prototip C "Artı / Eksi"): kart sütunu 380 px ve boyu içeriği kadar. Her kart x her kademede başlık (32) +
## "▲ kazanç" + "▼ bedel" (24) yazı sütununa, satır kartın boyuna sığar. Madde 432: sütun ekranın ORTASINDA, pazar yok.
## Kullanıcı 2026-11-13: pazar açıklamasında verilen statın ikonu + statlar alt alta (" · " ile tek satır değil).
func test_desc_stats_one_per_line_with_icon() -> void:
	var sd: Dictionary = Market.describe({"type": "shield", "key": "shield_kale"})
	assert((sd["icons"] as Array).slice(0, 3) == ["shield_amount", "shield_protection", "shield_regen"], "kalkan: 3 stat 3 ikonlu satır: %s" % [sd["icons"]])
	for ln in (sd["lines"] as Array):
		assert(not str(ln).contains(" · "), "kalkan statları tek satırda birleşmemeli: %s" % ln)
	var any_item: bool = false
	for key: String in Items.DEFS:
		var d: Dictionary = Market.describe({"type": "item", "key": key})
		var lines: Array = d["lines"]
		var icons: Array = d["icons"]
		assert(icons.size() == lines.size(), "%s: ikon kaydı satır sayısı kadar" % key)
		for n in lines.size():
			var is_passive: bool = str(lines[n]).begins_with(Loc.t("Pasif:"))
			assert((str(icons[n]) == "") == is_passive, "%s: stat satırı ikonlu, pasif ikonsuz: %s / %s" % [key, lines[n], icons[n]])
			any_item = any_item or not is_passive
	assert(any_item, "eşya stat satırı denetlendi")


func test_card_lines_fit_every_card() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	add_child(screen)
	## madde 456: masaüstü varsayılanı yine kart sütunu (COMPACT_CARD_COLUMN true); kapalıysa burada elle kurulup denetlenir.
	if screen.get("_market_view") == null:
		screen.call("_build_market")
	var view: Control = screen.get("_market_view")
	assert(view.get("mode") == "cards" and view.find_child("Market", true, false) == null, "kart ekranında pazar yok")
	var kit = view.get("_k")
	var card: Button = screen.cards[0]
	var Special := preload("res://scripts/level_special_cards.gd")
	var all: Array = (load("res://scripts/level_up_screen.gd") as GDScript).get_script_constant_map()["UPGRADES"].duplicate()
	for id: String in Special.ORDER:
		all.append(Special.as_card(id))
	var widest: Dictionary = {"title": 0.0, "gain": 0.0, "cost": 0.0, "h": 0.0}
	var trade_label_seen: bool = false
	for u: Dictionary in all:
		for tier in range(1, 5):
			var data: Dictionary = screen.call("_market_card_data", u, tier, 3)
			view.fill_card(card, data)
			var face: Control = card.get_node("MarketFace")
			var gain: Control = face.find_child("Gain", true, false) as Control
			var cost: Control = face.find_child("Cost", true, false) as Control
			assert(gain != null and cost != null, "%s k%d: kazanç/bedel satırı olmalı" % [u["id"], tier])
			var tw: float = kit.tw(str(data["title"]), 32)
			var gw: float = gain.get_combined_minimum_size().x
			var cw: float = cost.get_combined_minimum_size().x
			var fh: float = face.get_combined_minimum_size().y
			widest["title"] = maxf(widest["title"], tw)
			widest["gain"] = maxf(widest["gain"], gw)
			widest["cost"] = maxf(widest["cost"], cw)
			widest["h"] = maxf(widest["h"], fh)
			var tag: String = "%s k%d" % [u["id"], tier]
			assert(tw <= view.CARD_TEXT_W, "%s: başlık sığmıyor %.0f > %.0f" % [tag, tw, view.CARD_TEXT_W])
			assert(gw <= view.CARD_TEXT_W, "%s: kazanç satırı sığmıyor %.0f > %.0f" % [tag, gw, view.CARD_TEXT_W])
			assert(cw <= view.CARD_TEXT_W, "%s: bedel satırı sığmıyor %.0f > %.0f" % [tag, cw, view.CARD_TEXT_W])
			assert(fh <= view.CARD_H, "%s: kart satırı kartın boyunu aşıyor %.0f > %.0f" % [tag, fh, view.CARD_H])
			## madde 456: bedelsiz kartta bedel satırı ("artar") gizli; simge çerçevesiz; kademe rengi satırın kenarında
			assert(cost.visible == bool(data["cost_red"]), "%s: bedel satırı yalnız bedelli kartta görünür" % tag)
			var med: PanelContainer = face.find_child("Medal", true, false) as PanelContainer
			assert(med.get_theme_stylebox("panel") is StyleBoxEmpty, "%s: simge çerçevesiz" % tag)
			var fsb: StyleBox = (face as PanelContainer).get_theme_stylebox("panel")
			var edge: Color = fsb.get("border_color")
			assert(int(fsb.get("border_width_left")) > 0 and edge.is_equal_approx(Color(HudTheme.LEVEL_TIER_EDGE[tier - 1], view.CARD_EDGE_ALPHA)),
				"%s: satır kenarı kademe renginde" % tag)
			if str(data["label"]) != "":
				trade_label_seen = true
				assert(str(data["label"]) in ((gain.get_child(1) as Label).text), "%s: takas kartında neyin arttığı yazmalı" % tag)
	print("en geniş başlık %.0f / kazanç %.0f / bedel %.0f (yazı sütunu %.0f), en uzun satır %.0f / %.0f" % [widest["title"],
		widest["gain"], widest["cost"], view.CARD_TEXT_W, widest["h"], view.CARD_H])
	assert(trade_label_seen, "takas kartları kazancın yanında neyin arttığını yazar")
	await get_tree().process_frame
	await get_tree().process_frame
	var left: Control = view.find_child("LevelCards", true, false)
	for chosen in [-1, 1]:
		view.set_chosen(chosen)
		await get_tree().process_frame
		var ms: Vector2 = left.get_combined_minimum_size()
		assert(ms.x <= view.LEFT_W, "sütun genişliği aşıyor (seçim %d): %.0f > %.0f" % [chosen, ms.x, view.LEFT_W])
		assert(is_equal_approx(left.size.x, view.LEFT_W), "sütun %.0f px olmalı: %.0f" % [view.LEFT_W, left.size.x])
		assert(left.size.y < 600.0, "sütun içeriği kadar kısa: %.0f" % left.size.y)
		var gr: Rect2 = left.get_global_rect()
		assert(absf(gr.get_center().x - 960.0) <= 1.0, "sütun ekranın ortasında: %s" % [gr])
		print("kart sütunu (seçim %d): %s, başlıklı blok %s" % [chosen, gr, (view.find_child("CardColumn", true, false) as Control).get_rect()])
	screen.free()
	p.free()
	_restore_state()


func _open_market(p: Node, offers: Dictionary = {}) -> CanvasLayer:
	var s: CanvasLayer = MarketScreenScript.new()
	s.player_ref = p
	s.level = 13
	s.offers = offers
	add_child(s)
	return s


## Madde 1230 (kullanıcı 2026-12-14: "her silah için 3'e sınırla ... sırf sayıları azaldı diye daha güçsüz olmasınlar"): her silahın
## TAM 3 geliştirmesi var (havuz statları 3 gruba bölünür), her biri grubundaki statları tavana çıkarır; 3'ü birden = eski yolun
## sonu: bütün statlar tavanda + gizli kademe (stat_tier) eski en yüksek değer (havuz birimi). Bedel 4 / 6 / 8 (madde 1231).
func test_weapon_upgrades_are_three_groups() -> void:
	_save_state()
	var WT: GDScript = EnchantDefs.WeaponTraits
	var traits: int = 0
	for tid: String in (WT.get("STAT_POOL") as Dictionary):
		var groups: Array = WT.call("upgrade_groups", tid)
		var pool: Array = WT.call("stat_pool", tid)
		assert(groups.size() == mini(3, pool.size()), "%s: 3 geliştirme: %s" % [tid, groups])
		var flat: Array = []
		for g: Array in groups:
			assert(not g.is_empty(), "%s: boş grup yok" % tid)
			flat.append_array(g)
		assert(flat.size() == pool.size(), "%s: her stat bir grupta" % tid)
		var ench: Dictionary = {"id": tid, "ups": [], "final": false, "groups": []}
		var units: int = int(WT.call("pool_units", tid))
		var spent: int = 0
		var tiers: Array = [EnchantDefs.stat_tier(ench, 1)]
		for g in groups.size():
			spent += EnchantDefs.group_cost(ench)
			assert(EnchantDefs.add_group(ench, g), "%s: grup %d" % [tid, g])
			tiers.append(EnchantDefs.stat_tier(ench, 0))
		assert(spent == (18 if groups.size() == 3 else 0) or groups.size() < 3, "%s: 3 geliştirme 4 + 6 + 8 = 18 parçacık (madde 1231): %d" % [tid, spent])
		assert(int(tiers[0]) == 1 and int(tiers[tiers.size() - 1]) == units, "%s: gizli kademe 1 -> havuz birimi (eski son): %s / %d" % [tid, tiers, units])
		for s2: Dictionary in pool:
			assert(int(EnchantDefs.stat_units(ench).get(str(s2["key"]), 0)) == int(s2["cap"]), "%s: %s tavanda" % [tid, s2["key"]])
		assert(not EnchantDefs.add_group(ench, 0), "aynı grup iki kez alınmaz")
		traits += 1
	assert(traits >= 20, "bütün silah özellikleri: %d" % traits)
	assert(Logic.COMBO_LEVEL_COSTS[2] == 8 and Logic.COMBO_LEVEL_COSTS[3] == 12, "kombo Sv2 8, Sv3 12 parçacık (madde 1231)")
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	GameManager.weapon_shards = 99
	var ench0: Dictionary = Logic.slot_enchant(0)
	assert(EnchantDefs.uses_groups(ench0), "yeni silah 3'lü geliştirmeyi kullanır")
	var o0: Dictionary = Market.open_offers(p)
	var w_rows: Array = (o0["upgrades"] as Array).filter(func(e: Dictionary) -> bool: return str(e["type"]) == "wgroup")
	assert(w_rows.size() == 3, "silahın 3 geliştirme satırı: %s" % [o0["upgrades"]])
	var d0: Dictionary = Market.describe(w_rows[0], p)
	assert(str(d0["sub"]) != "" and str(d0.get("tier_gain", "")) != "", "satırda statlar + kademe kazancı: %s" % [d0])
	var screen: CanvasLayer = _open_market(p, o0)
	var view: Control = screen.get("view")
	view.call("_set_tab", "upgrades")
	await get_tree().process_frame
	assert(not (view.find_child("MarketReroll", true, false) as Control).visible, "GELİŞTİRME sekmesinde karıştır yok")
	var col: Control = view.find_child("WeaponColumn0", true, false)
	assert(col != null and col.find_child("Group2", true, false) != null and col.find_child("Group3", true, false) == null, "sütunda 3 satır")
	var shards: int = GameManager.weapon_shards
	var cost: int = Logic.wgroup_cost(0)
	(col.find_child("Group0", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert(GameManager.weapon_shards == shards - cost and str((p.cards[p.cards.size() - 1] as Dictionary)["type"]) == "wgroup", "satıra basınca alınır")
	col = view.find_child("WeaponColumn0", true, false)
	assert((col.find_child("Group0", true, false) as Button).disabled, "alınan satır kapanır")
	assert(EnchantDefs.groups_taken(Logic.slot_enchant(0)) == [0], "grup kaydı")
	assert(((view.get("offers") as Dictionary)["upgrades"] as Array).filter(func(e: Dictionary) -> bool: return str(e["type"]) == "wgroup").size() == 2, "teklifler güncellenir")
	GameManager.weapon_shards = 0
	view.call("refresh")
	await get_tree().process_frame
	var b1: Button = view.find_child("WeaponColumn0", true, false).find_child("Group1", true, false)
	assert(Market.block_reason(p, {"type": "wgroup", "slot": 0, "g": 1}) != "", "parçacık yetmezken alınmaz")
	b1.pressed.emit()
	assert(EnchantDefs.groups_taken(Logic.slot_enchant(0)) == [0], "yetmezken basış bir şey almaz")
	assert(Market.tier_gain_lines("uzunkilic", 1, 2).size() == 2, "kademe kazancı satırları")
	view.call("_show_tab", "items")
	assert((view.find_child("MarketReroll", true, false) as Control).visible, "öteki sekmede karıştır var")
	screen.queue_free()
	await get_tree().process_frame
	p.free()
	_restore_state()


## Kullanıcı (2026-12-12): "silah alınca geliştirmeler güncellenmiyor, sonraki dükkan açılışını bekliyor". Silah alınınca yeni silahın
## geliştirmesi GELİŞTİRME bölümüne hemen girer, liste satırı da kurulur.
func test_buying_weapon_adds_its_upgrade_at_once() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	GameManager.weapon_shards = 99
	var o: Dictionary = Market.open_offers(p)
	var wi: int = -1
	for j in (o["arms"] as Array).size():
		if str((o["arms"][j] as Dictionary)["type"]) == "weapon":
			wi = j
			break
	assert(wi >= 0, "pazarda satılık silah olmalı")
	var wkey: String = str((o["arms"][wi] as Dictionary)["key"])
	var screen: CanvasLayer = _open_market(p, o)
	var view: Control = screen.get("view")
	var not_combo := func(e: Dictionary) -> bool: return str(e["type"]) != "combo"
	var before: int = ((view.get("offers") as Dictionary)["upgrades"] as Array).filter(not_combo).size()
	assert(view.call("buy", "arms", wi), "silah alınır")
	var ups: Array = (view.get("offers") as Dictionary)["upgrades"]
	assert(ups.filter(not_combo).size() == before + 3 and ups.any(func(e: Dictionary) -> bool: return Market.upgrade_ident(e) == "g|%s|0" % wkey), "yeni silahın geliştirmesi hemen listede: %s" % [ups])
	var col1: Control = view.find_child("WeaponColumn1", true, false)
	assert(col1 != null and col1.find_child("Group0", true, false) != null, "yeni silahın sütunu da kurulur")
	screen.queue_free()
	await get_tree().process_frame
	p.free()
	_restore_state()


func test_item_columns_show_passives_and_fit() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	view.call("_set_tab", "items")
	var checked: int = 0
	for key: String in Items.DEFS:
		if Items.kademe(key) != Items.KADEME_EFSANEVI or Items.is_removed(key):
			continue
		var owned: Dictionary = {}
		for c: String in Items.recipe(key):
			for s: String in ([c] if Items.recipe(c).is_empty() else Items.recipe(c)):
				owned[s] = true
		for have: Array in [[], owned.keys()]:
			GameManager.owned_items = have.map(func(k: String) -> Dictionary: return {"key": k})
			view.offers = {"arms": [], "items": [{"type": "item", "key": key}], "upgrades": []}
			view.call("refresh")
			await get_tree().process_frame
			await get_tree().process_frame
			var col: Control = view.find_child("ItemColumn0", true, false)
			var l: Label = col.find_child("Passive", true, false)
			for ln: String in str(Items.get_def(key).get("passive", "")).split("\n", false):
				var bare: String = ln.trim_suffix(".")
				var as_stat: bool = col.find_child("Hero", true, false).find_children("*", "Label", true, false).any(func(h: Label) -> bool: return h.text.replace("+", "") == bare)
				assert(l.text.contains(ln) or as_stat, "%s: pasif statların altında yazar" % key)
			assert(not l.visible or (l.max_lines_visible == -1 and l.get_line_count() == int(col.find_child("PassiveBox", true, false).get_meta("lines"))), "%s: pasif kesilmez, satır tahmini tutar" % key)
			assert(col.get_combined_minimum_size().y <= 590.0, "%s: sütun sayfaya sığar (%d parça sende): %s" % [key, have.size(), col.get_combined_minimum_size()])
			checked += 1
	assert(checked >= 40, "efsaneviler denetlendi: %d" % checked)
	screen.free()
	p.free()
	_restore_state()


## Pazar ekranı (madde 472 "B3 - Geniş Önizleme"; madde 877 sekmeler): ortalı; solda üç sekmeli satır listesi (SİLAH & KALKAN 4 /
## EŞYALAR 6 / GELİŞTİRME 3, yalnız açık sekme görünür), sağda
## önizleme; havuzdaki HER seçeneğin önizlemesi pencereye sığar; satırlarda tür / nadirlik yazısı yok (tür önizlemede, 32), önizlemenin
## kenarı nötr ahşap (kullanıcı: "dışı neden mor"), bakiye önizlemenin altında; silah simgeleri tam kat.
func test_market_layout_fits_every_offer() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	var mr: Rect2 = view.MARKET_RECT
	assert(is_equal_approx(mr.position.x, 1920.0 - mr.end.x) and mr.position.x >= 100.0, "pencere yatayda ortalı, kenardan oyun görünür: %s" % [mr])
	await get_tree().process_frame
	await get_tree().process_frame
	var items_box: Container = view.find_child("ItemColumns", true, false)
	var rows: Control = view.find_child("UpgradesPage", true, false)
	var w_box: Container = view.find_child("WeaponRows", true, false)
	var s_box: Container = view.find_child("ShieldRows", true, false)
	assert(items_box.get_child_count() == 3 and rows.find_child("WeaponColumn0", true, false) != null, "3 efsanevi sütun + silah başına geliştirme sütunu")
	assert(w_box.get_child_count() == 2 and s_box.get_child_count() == 2, "SİLAHLAR 2 + MANA KALKANLARI 2: %d %d" % [w_box.get_child_count(), s_box.get_child_count()])
	## sekmeler: açılışta SİLAH & KALKAN açık, yalnız onun sayfası görünür; sekme değişince önizleme o sekmenin ilk seçeneği
	var tabs: Control = view.find_child("MarketTabs", true, false)
	assert(tabs != null and tabs.get_child_count() == 4, "dört sekme (madde 1369)")
	var pages: Dictionary = {"arms": "ArmsPage", "items": "ItemsPage", "upgrades": "UpgradesPage", "trade": "TradePage"}
	assert(view.get("_tab") == "items", "açılışta EŞYALAR (madde 1230: ilk sekme)")
	for sec: String in pages:
		var tb: Button = view.find_child("Tab_" + sec, true, false)
		assert(tb.focus_mode == Control.FOCUS_NONE and (tb.find_child("Caption", true, false) as Label).get_theme_font_size("font_size") == 32,
			"sekme yazısı 32 (Türkçe sığar): %s" % sec)
		var ic: TextureRect = tb.find_child("Icon", true, false).get_child(0) as TextureRect
		assert(ic.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and ic.size.is_equal_approx(Vector2(48, 48)), "sekme simgesi 48 keskin: %s" % sec)
		tb.pressed.emit()
		await get_tree().process_frame
		for other: String in pages:
			assert((view.find_child(pages[other], true, false) as Control).is_visible_in_tree() == (other == sec), "yalnız açık sekmenin sayfası: %s/%s" % [sec, other])
		if sec == "arms":
			assert(view.get("_focus") == [sec, 0], "sekme değişince ilk seçeneği seçili: %s" % [view.get("_focus")])
		var cm: Vector2 = (view.find_child("MarketOuter", true, false) as Control).get_combined_minimum_size() + Vector2(2.0, 2.0) * view.PANEL_PAD
		assert(cm.y <= mr.size.y + 0.5 and cm.x <= mr.size.x + 0.5, "%s sekmesi pencereye sığar: %s" % [sec, cm])
	assert(tabs.get_global_rect().end.y <= (view.find_child("TradePage", true, false) as Control).get_global_rect().position.y, "sekmeler sayfanın üstünde (son açılan SAT & TAKVİYE)")
	view.call("_set_tab", "arms")
	await get_tree().process_frame
	for hb: String in ["WeaponsHead", "ShieldsHead"]:
		var hi: TextureRect = view.find_child(hb, true, false).get_child(0).get_child(0) as TextureRect
		assert(hi.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and hi.size.is_equal_approx(Vector2(32, 32)), "alt başlık simgesi 32 keskin: %s" % hb)
	var list: Control = view.find_child("MarketList", true, false)
	var detail: Control = view.find_child("Detail", true, false)
	assert(detail.get_global_rect().position.x >= list.get_global_rect().end.x, "önizleme listenin sağında")
	assert((list as PanelContainer).get_theme_stylebox("panel").get("bg_color").a == 1.0, "liste envanter kuyusu gibi opak")
	## nadirlik / geliştirme türü yazısı hiçbir yerde yok; tür etiketi satırda değil önizlemede (madde 472)
	var tag_words: Array = ["PARÇA", "EPİK", "EFSANEVİ", "SİLAH GELİŞTİRME", "KALKAN GELİŞTİRME", "Eşya", "Tarifli eşya"]
	for host: Node in [w_box, s_box, items_box, rows, detail]:
		for l: Node in host.find_children("*", "Label", true, false):
			assert(not tag_words.has((l as Label).text), "tür/nadirlik yazısı görünmemeli: %s" % (l as Label).text)
	for host: Node in [w_box, s_box]:
		for l: Node in host.find_children("Kind", "Label", true, false):
			assert(false, "satırda tür etiketi yok")
		for b: Node in host.get_children():
			if not (b is Button):
				continue
			var face: Control = b.get_node("Face")
			assert(face.get_combined_minimum_size().y <= view.ROW_H + 0.5, "satır ROW_H'ye sığar: %s %s" % [b.name, face.get_combined_minimum_size()])
			assert((face.find_child("Title", true, false) as Label).get_theme_font_size("font_size") == 32, "satır adı m5x7 32")
	var market: Control = view.get_node("Market")
	## madde 462: envanterin çift ahşap çerçevesi (dış RIM + OUTLINE, iç panel + RIM_LO); içerik kenardan PANEL_PAD
	var content_min: Vector2 = (view.find_child("MarketOuter", true, false) as Control).get_combined_minimum_size() + Vector2(2.0, 2.0) * view.PANEL_PAD
	assert(content_min.x <= mr.size.x + 0.5 and content_min.y <= mr.size.y + 0.5, "liste + önizleme pencereye sığar: %s / %s" % [content_min, mr.size])
	var msb: StyleBox = (market as PanelContainer).get_theme_stylebox("panel")
	assert(msb.get("bg_color") == HudTheme.RIM and msb.get("border_color") == HudTheme.OUTLINE, "dış çerçeve envanterin ahşap kenarı")
	var body_r: Rect2 = view.find_child("MarketOuter", true, false).get_global_rect()
	assert(absf(body_r.position.x - (market.get_global_rect().position.x + view.PANEL_PAD)) < 0.5, "içerik pencere kenarından PANEL_PAD içeride")
	## bakiye önizlemenin altında ("ELİNDE"); pencereye yapışık sekme yok
	assert(view.get_node_or_null("Purse") == null and detail.find_child("Purse", true, false) != null, "bakiye önizlemede")
	## pencerenin altı: karıştır solda, DEVAM sağda, pencerenin dışında
	var go: Rect2 = (view.get("go_button") as Control).get_global_rect()
	var bottom: Rect2 = view.find_child("MarketBottom", true, false).get_global_rect()
	assert(go.position.y >= mr.end.y and bottom.position.y >= mr.end.y and absf(go.end.x - mr.end.x) < 0.5 and absf(bottom.position.x - mr.position.x) < 0.5,
		"karıştır sol altta, DEVAM sağ altta: %s %s" % [bottom, go])
	var WeaponCatalogS: GDScript = load("res://scripts/weapon_catalog.gd")
	for key: String in ["buz_asasi", "uzunkilic", "gokkusagi", "yay", "crossbow"]:
		var tex: Texture2D = WeaponCatalogS.call("icon", key)
		var wi: Control = view.call("_icon", {"wtier": 5, "tex": tex}, view.DETAIL_ICON)
		## kademe 5 bile olsa kontür / parıltı katmanı yok: tek çizim (kullanıcı 2026-11-06)
		assert(wi.get_child_count() == 1, "%s pazarda kontürsüz tek çizim olmalı: %d katman" % [key, wi.get_child_count()])
		var top: TextureRect = wi.get_child(0) as TextureRect
		var used: Vector2 = (top.texture as AtlasTexture).region.size
		assert(maxf(used.x, used.y) < 34.0, "%s boş kenarı kırpılmadı: %s" % [key, used])
		var kk: float = floorf(view.WEAPON_FIT / maxf(used.x, used.y))
		assert(kk >= 2.0 and top.size.is_equal_approx((used * kk).floor()), "%s önizlemede tam kat değil: %s / %s" % [key, top.size, used])
		assert(maxf(top.size.x, top.size.y) <= view.WEAPON_FIT, "%s eşyalardan büyük çizilmemeli: %s" % [key, top.size])
		wi.free()
	var room: float = mr.size.y - 2.0 * view.PANEL_PAD
	var tallest: float = 0.0
	var tallest_id: String = ""
	var n: int = 0
	var upg_checked: int = 0
	var desc_small: int = 0
	var stat_lines: int = 0
	var StatIconS: GDScript = load("res://scripts/stat_icon.gd")
	var ups_big: int = 0
	var ups_total: int = 0
	var items_with_tree: int = 0
	var kinds: Dictionary = {"weapon": "SİLAH", "shield": "MANA KALKANI", "item": "EŞYA"}
	var name_w: float = 0.0
	var pool: Dictionary = Market.candidates(p)
	for k: String in pool:
		for e: Dictionary in pool[k]:
			var sec: String = Market.section_of(e)
			view.offers = {"arms": [e] if sec == "arms" else [], "items": [e] if sec == "items" else [], "upgrades": [e] if sec == "upgrades" else []}
			view.set("_focus", [sec, 0])
			Market.set_saved(e, true) ## kayıtlı hâl: yeşil kuyu + KAYITLI düğmesi
			view.call("_refresh_detail")
			await get_tree().process_frame
			var h: float = detail.get_combined_minimum_size().y
			var sb: StyleBox = (detail as PanelContainer).get_theme_stylebox("panel")
			assert(Color(sb.get("border_color")) == HudTheme.WIN_LINE_HI, "önizlemenin kenarı nötr ahşap (nadirlik rengi değil): %s" % Market.offer_id(e))
			var nm: Label = detail.find_child("DetailName", true, false)
			assert(nm != null or detail.find_child("StatOpts", true, false) != null, "ad ya da geliştirme satırları: %s" % Market.offer_id(e))
			if nm:
				assert(nm.get_line_count() <= 2, "önizleme adı en çok 2 satır: %s" % nm.text)
				name_w = maxf(name_w, nm.size.x)
			if sec != "upgrades":
				var kl: Label = detail.find_child("Kind", true, false)
				assert(kl != null and kl.text == kinds[str(e["type"])] and kl.get_theme_font_size("font_size") == 32,
					"önizlemede tür 32: %s" % (kl.text if kl else "yok"))
			else:
				assert(detail.find_child("Badge", true, false) != null, "geliştirmede kademe rozeti: %s" % Market.offer_id(e))
				upg_checked += 1
			if str(e["type"]) == "item": ## madde 433 ek 5: seyyar satıcıdaki gibi tarif ağacı + şuna dönüşür
				var ik: String = str(e["key"])
				var has_tree: bool = detail.find_child("RecipeTree", true, false) != null
				var has_ups: bool = detail.find_child("BuildsInto", true, false) != null
				assert(has_tree != (Items.recipe(ik) as Array).is_empty(), "%s: tarif ağacı" % ik)
				assert(has_ups != (Items.builds_into(ik) as Array).is_empty(), "%s: şuna dönüşür" % ik)
				if has_ups: ## kullanıcı: "çok ufak" - simgeler 104 (sanatın 2 katı) ya da en az 56; hepsi aynı boy
					var uchips: Array = detail.find_children("Chip_*", "Button", true, false)
					var us: float = (uchips[0] as Control).size.x
					for uc: Node in uchips:
						assert((uc as Control).size.is_equal_approx(Vector2(us, us)), "%s: ŞUNA DÖNÜŞÜR simgeleri aynı boyda" % ik)
					assert(us == 104.0 or us == 56.0, "%s: ŞUNA DÖNÜŞÜR simge boyu 104 ya da 56: %.0f" % [ik, us])
					ups_big += 1 if us == 104.0 else 0
					ups_total += 1
				items_with_tree += 1 if not (Items.recipe(ik) as Array).is_empty() else 0
				if has_tree: ## madde 433 ek 7: yalnız doğrudan alt eşyalar, okunur boyda (yuva >= 56 px)
					var tv: Control = detail.find_child("RecipeTree", true, false)
					var tile: Control = tv.get_child(0) as Control
					assert(tile.size.x >= 56.0, "%s: tarif simgesi okunur boyda olmalı: %.0f" % [ik, tile.size.x])
					assert(tv.custom_minimum_size.y <= view.RECIPE_AREA.y and tv.custom_minimum_size.x <= view.RECIPE_AREA.x,
						"%s: ağaç alanına sığar %s" % [ik, tv.custom_minimum_size])
			## madde 494: açıklama kuyusu yazıya göre sıkı, üstten hizalı; madde 518 (kullanıcı: "açıklama yazıları çok büyük"): yazı hep 32
			var dwell: Control = detail.find_child("DescWell", true, false)
			if dwell != null:
				var dls: Control = detail.find_child("DescLines", true, false)
				var fss: Array = []
				var dd: Dictionary = Market.describe(e, p)
				var dicons: Array = dd["icons"]
				assert(dicons.size() == (dd["lines"] as Array).size(), "%s: her açıklama satırının ikon kaydı var" % Market.offer_id(e))
				for dn in dls.get_child_count():
					var dl: Node = dls.get_child(dn)
					## kullanıcı 2026-11-13: verilen statın ikonu satırın başında, statlar alt alta
					var want_icon: bool = str(dicons[dn]) != ""
					assert((dl.find_child("StatIcon", false, false) != null) == want_icon, "%s: satır %d stat ikonu: %s" % [Market.offer_id(e), dn, dicons[dn]])
					if want_icon:
						assert(StatIconS.ICON_PATHS.has(str(dicons[dn])), "%s: bilinmeyen stat ikonu %s" % [Market.offer_id(e), dicons[dn]])
						var si: TextureRect = dl.find_child("StatIcon", false, false)
						assert(si != null and si.texture != null and si.size.x == view.DESC_ICON, "%s: stat ikonu çizilir" % Market.offer_id(e))
						stat_lines += 1
						dl = dl.get_child(1)
					fss.append((dl as Label).get_theme_font_size("font_size"))
				assert(not fss.is_empty() and fss.all(func(f: int) -> bool: return f == fss[0]) and fss[0] == 32,
					"%s: açıklama satırları 32 punto: %s" % [Market.offer_id(e), fss])
				desc_small += 1 if fss[0] == 32 else 0
				assert(dls.get_combined_minimum_size().y + 2.0 * view.DESC_PAD <= dwell.size.y + 0.5, "%s: açıklama kuyuya sığar" % Market.offer_id(e))
				## kullanıcı: ortalanmış hâl beğenilmedi, "üstten hizalı" - kuyu başlığın hemen altında, ilk satır kuyunun iç payından başlar
				var head_r: Rect2 = _local_rect(view, dwell.get_parent().get_child(0))
				var well_r: Rect2 = _local_rect(view, dwell)
				var line0_r: Rect2 = _local_rect(view, dls.get_child(0))
				assert(absf(well_r.position.y - head_r.end.y - float(dwell.get_parent().get_theme_constant("separation"))) <= 1.0, "%s: açıklama başlığın hemen altında: %s / %s" % [Market.offer_id(e), head_r, well_r])
				assert(absf(line0_r.position.y - (well_r.position.y + view.DESC_PAD)) <= 1.0, "%s: açıklama satırları üstten hizalı: %s / %s" % [Market.offer_id(e), line0_r, well_r])
			Market.set_saved(e, false)
			n += 1
			if h > tallest:
				tallest = h
				tallest_id = Market.offer_id(e)
	print("en uzun önizleme: %s %.0f / %.0f (%d seçenek, %d geliştirme)" % [tallest_id, tallest, room, n, upg_checked])
	print("açıklama (32) = %d; şuna dönüşür 104'lük = %d / %d" % [desc_small, ups_big, ups_total])
	assert(ups_big * 2 >= ups_total and ups_total >= 10, "ŞUNA DÖNÜŞÜR simgelerinin çoğu 104: %d / %d" % [ups_big, ups_total])
	assert(desc_small >= 20, "açıklamalar denetlendi: %d" % desc_small)
	assert(stat_lines >= 20, "stat satırları ikonlu: %d" % stat_lines)
	assert(upg_checked >= 1, "geliştirmeler de denetlendi (silah başına tek kart): %d" % upg_checked)
	assert(items_with_tree >= 5, "tarifli eşyalar denetlendi: %d" % items_with_tree)
	## havuzda olmayanlar dahil BÜTÜN silah geliştirme adları önizlemenin ad alanında (48) en çok 2 satır
	var probe := Label.new()
	probe.add_theme_font_override("font", load("res://assets/fonts/m5x7.ttf"))
	probe.add_theme_font_size_override("font_size", 48)
	probe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(probe)
	probe.size = Vector2(name_w, 400)
	var names: int = 0
	for defs: Dictionary in [load("res://scripts/weapon_traits/weapon_traits.gd").get("DEFS"), load("res://scripts/enchant_defs.gd").get("DEFS")]:
		for id in defs:
			var def: Dictionary = defs[id]
			if not def.has("upgrades"):
				continue
			for u: Dictionary in (def["upgrades"] as Array) + [def["final"]]:
				probe.text = str(u["name"])
				assert(probe.get_line_count() <= 2, "geliştirme adı önizlemede 2 satıra sığmıyor: %s" % u["name"])
				names += 1
	var pools: Dictionary = load("res://scripts/weapon_traits/weapon_traits.gd").get("STAT_POOL")
	for id in pools:
		for sd: Dictionary in pools[id]:
			probe.text = str(sd["name"])
			assert(probe.get_line_count() <= 2, "kart statı adı önizlemede 2 satıra sığmıyor: %s" % sd["name"])
			names += 1
	assert(names >= 100, "bütün geliştirme adları tarandı: %d" % names)
	probe.free()
	assert(n >= 20, "havuz her türü kapsar: %d" % n)
	assert(tallest <= room, "önizleme pazar penceresine sığmıyor: %s %.0f > %.0f" % [tallest_id, tallest, room])
	screen.free()
	p.free()
	_restore_state()


class FakePartyPanel extends Control:
	var reasons: Dictionary = {}

	func set_suppressed(reason: String, on: bool) -> void:
		if on:
			reasons[reason] = true
		else:
			reasons.erase(reason)
		visible = reasons.is_empty()


## Çok oyunculu (kullanıcı 2026-10-28: "panel sola doğru kayık"): grup paneli açıkken pazar onu gizler ve ekranın TAM ortasında
## 1:1 durur; ekran kapanınca panel geri gelir.
func test_market_stays_centered_with_party_panel() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var layer := CanvasLayer.new()
	add_child(layer)
	var pp := FakePartyPanel.new()
	pp.add_to_group(&"party_panel")
	pp.position = Vector2(1614, 120)
	pp.size = Vector2(270, 400)
	layer.add_child(pp)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	assert(not pp.visible and pp.reasons.has("level_market"), "pazar açıkken grup paneli gizli")
	assert(view.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(view.position.x, 0.0), "küçülmez, kaymaz: %s %s" % [view.scale, view.position])
	screen.free()
	assert(pp.visible and pp.reasons.is_empty(), "ekran kapanınca grup paneli geri gelir")
	layer.free()
	p.free()
	_restore_state()


## Kart ekranı: karta tıklamak seçer, beklemeden ekranı kapatır (upgrade_chosen bir kez); süre dolunca otomatik seçer.
## Madde 433 ek 6 (kullanıcı: "Kritik hasarın %5 artar" / "Gücün 10 artar ancak canın 20 azalır", renkli, başka yazı yok): her kart x
## her kademede tek cümle; stat adı kalıptan (yedek başlığa düşmez), bedelli kartta "ancak ... azalır" kırmızı; satırda yalnız cümle görünür, 2 satıra sığar.
func test_card_sentences() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	add_child(screen)
	var Special := preload("res://scripts/level_special_cards.gd")
	var HT := preload("res://scripts/hud_theme.gd")
	var phrases: Dictionary = screen.get("SENTENCE_STAT")
	var all: Array = (load("res://scripts/level_up_screen.gd") as GDScript).get_script_constant_map()["UPGRADES"].duplicate()
	for id: String in Special.ORDER:
		all.append(Special.as_card(id))
	var card: Button = screen.cards[0]
	var sen: RichTextLabel = card.find_child("RowSentence", true, false)
	## madde 456: masaüstü kart sütununda satır cümlesi + satır yazıları GİZLİ (kart yüzü çizer; eskiden _fill_row cümleyi yeniden açıyordu);
	## sütun kapalıysa (Yüzen Kapsül) cümle görünür. Cümle kalıbı ölçümü için kutu burada açılır.
	var column: bool = screen.get("_market_view") != null
	var sbox: Control = card.get_node("RowSentenceBox") as Control
	assert(sen != null and sbox.visible == not column, "cümle yalnız satır görünümünde görünür (sütun %s)" % column)
	for n: String in ["RowName", "RowSub", "RowValue", "RowVerb"]:
		assert(not (card.get_node(n) as CanvasItem).visible, "%s gizli (başka yazı yok)" % n)
	if column:
		assert(card.get_node("MarketFace") != null and (card.get_node("MarketFace") as Control).visible, "sütunda kart yüzü görünür")
		sbox.visible = true
	var widest: int = 0
	## madde 446: cümle İngilizcede de (kelime sırası kalıptan) 2 satıra sığmalı
	for lang: String in ["tr", "en"]:
		Loc.apply(lang)
		widest = maxi(widest, await _check_sentences(screen, all, phrases, sen, Special, HT))
	Loc.apply(UISound.language)
	print("en çok %d satır" % widest)
	screen.free()
	p.free()
	_restore_state()


func _check_sentences(screen: CanvasLayer, all: Array, phrases: Dictionary, sen: RichTextLabel, Special: GDScript, HT: GDScript) -> int:
	var widest: int = 0
	for u: Dictionary in all:
		var id: String = str(u["id"])
		var special: bool = bool(u.get("special", false))
		var gk: String = Special.gain_stat(id) if special else id
		assert(phrases.has(gk), "%s: kazanç statının cümle kalıbı yok (%s)" % [id, gk])
		var cs: String = Special.cost_stat(id)
		if cs != "":
			assert(phrases.has(cs), "%s: bedel statının cümle kalıbı yok (%s)" % [id, cs])
		for tier in range(1, 5):
			var t: String = screen.call("card_sentence", u, tier)
			assert(HT.GOOD.to_html(false) in t, "%s k%d: kazanç yeşil" % [id, tier])
			assert((TranslationServer.translate("ancak") in t) == (cs != "") and ((HT.BAD.to_html(false) in t) == (cs != "")), "%s k%d: bedel kısmı" % [id, tier])
			sen.text = t
			await get_tree().process_frame
			widest = maxi(widest, sen.get_line_count())
			assert(sen.get_line_count() <= 2, "%s k%d (%s): cümle 2 satıra sığmıyor: %s" % [id, tier, Loc.current(), sen.get_parsed_text()])
			if tier == 1 and id in ["crit_damage", "trade_glass", "cooldown_reduction", "dodge"]:
				print("CÜMLE %s %s: %s" % [Loc.current(), id, sen.get_parsed_text()])
	return widest


func test_card_pick_closes_card_screen() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	add_child(screen)
	## madde 456 (kullanıcı 2026-11-08): masaüstünde kart sütunu ("C Artı/Eksi", ahşap, başlıksız); Yüzen Kapsül satırları gizli
	var rows: Control = screen.get_node_or_null("Rows")
	var view: Control = screen.get("_market_view")
	assert(view != null and rows != null and not rows.visible, "kart ekranı kart sütunu, eski satırlar gizli")
	var col: Control = view.find_child("LevelCards", true, false)
	for c: Button in screen.cards:
		assert(col.is_ancestor_of(c), "kartlar sütunda")
	for lbl: Label in view.find_children("*", "Label", true, false):
		assert(lbl.text != "LEVEL KARTI" and lbl.text != "Bir kart seç", "başlık / alt yazı yok: %s" % lbl.text)
	screen.call("_on_card_hover", screen.cards[2], true)
	var hs: StyleBox = (screen.cards[2].get_node("MarketFace") as PanelContainer).get_theme_stylebox("panel")
	assert((hs.get("border_color") as Color).is_equal_approx(HudTheme.ACCENT), "üstündeki kart altın kenar")
	screen.call("_on_card_hover", screen.cards[2], false)
	var got: Array = []
	screen.upgrade_chosen.connect(func(id: String, tier: int) -> void: got.append([id, tier]))
	(screen.cards[1] as Button).pressed.emit()
	(screen.cards[0] as Button).pressed.emit()
	assert(bool(screen.get("_has_chosen")) and screen.reroll_button.disabled, "seçim kilitlenir, kart karıştırma kapanır")
	await get_tree().create_timer(1.6).timeout
	assert(got.size() == 1 and str(got[0][0]) == str(screen._card_ids[1]) and int(got[0][1]) == int(screen._card_tiers[1]),
		"seçilen kart bir kez gider: %s" % [got])
	screen.free()
	var screen2: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	add_child(screen2)
	var got2: Array = []
	screen2.upgrade_chosen.connect(func(id: String, _t: int) -> void: got2.append(id))
	screen2.call("_on_level_up_timer_tick", 0.0)
	await get_tree().create_timer(1.6).timeout
	assert(got2.size() == 1 and screen2._card_ids.has(got2[0]), "süre dolunca otomatik seçim + kapanış: %s" % [got2])
	screen2.free()
	p.free()
	_restore_state()


func test_side_panel_does_not_block_and_picks_with_keys() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	screen.set("side_panel", true)
	screen.set("screen_level", 3)
	add_child(screen)
	assert(not bool(screen.call("is_blocking")), "yan panel oyunu durdurmaz")
	assert(not screen.is_in_group("reading_ui"), "yan panel okuma klibi açmaz")
	assert(not (screen.get_node("Dim") as CanvasItem).visible and not (screen.get_node("BlurBG") as CanvasItem).visible, "karartma yok")
	var view: Control = screen.get("_market_view")
	var col: Control = view.find_child("CardColumn", true, false)
	await get_tree().process_frame
	assert(col.position.x < 100.0, "kart sütunu solda: %s" % col.position)
	for i in 3:
		var hint: Control = ((screen.cards[i] as Node).get_meta("key_ear") as Node).find_child("KeyHint", true, false) as Control
		assert(hint != null and (hint.get_child(0) as Label).text == str(i + 1), "kartta %d tuş kapağı" % (i + 1))
	## 2026-12-10: karıştır alt şeritten çıktı; "SEVİYE N" başlığının karşısında TEK düğme (ok + para + bedel).
	## 1-2-3 ve Space kapakları panelin DIŞINDA, sağ kenarına yapışık eşit kulaklarda (simetrik).
	var rb: Button = screen.reroll_button
	var title: Control = view.find_child("MarketTitle", true, false) as Control
	assert(rb.get_parent() == title.get_parent(), "karıştır SEVİYE başlığıyla aynı satırda")
	var ear: Control = rb.get_node_or_null("RerollEar") as Control
	assert(ear != null and ear.get_node_or_null("Arrow") != null, "ok düğmenin içinde")
	assert(rb.text == "" and rb.tooltip_text.begins_with("Yeniden Karıştır"), "düğme yazısı ipucunda: '%s' / '%s'" % [rb.text, rb.tooltip_text])
	var rr_ear: Control = rb.get_meta("key_ear") as Control
	var rr_hint: Control = rr_ear.find_child("KeyHint", true, false) as Control
	assert(rr_hint != null and (rr_hint.get_child(0) as Label).text == "Space", "karıştırın Space kapağı")
	var rr_box: Rect2 = rb.get_global_rect()
	var hint_box: Rect2 = rr_hint.get_global_rect()
	var title_box: Rect2 = title.get_global_rect()
	assert(rr_box.position.x > title_box.end.x and hint_box.position.x >= rr_box.end.x, "sıra: başlık | karıştır | Space: %s %s %s" % [title_box, rr_box, hint_box])
	var cost_box: Control = ear.get_node_or_null("RerollCost") as Control
	assert(cost_box != null and cost_box.get_child_count() == 1, "bedel düğmenin içinde")
	assert(rr_box.encloses(cost_box.get_global_rect()), "bedel düğmeyle birleşik: %s / %s" % [rr_box, cost_box.get_global_rect()])
	var n0: Node = cost_box.get_child(0)
	var amt_lbl: Label = (n0.get_meta("label") if n0.has_meta("label") else n0) as Label
	assert(amt_lbl != null and amt_lbl.text != "", "bedel yazısı dolu")
	if int(screen.call("_free_rerolls_left")) == 0:
		assert(amt_lbl.text == str(screen.call("_reroll_cost")), "bedel = karıştırma bedeli: %s" % amt_lbl.text)
	await get_tree().create_timer(0.6).timeout  ## kart giriş animasyonu (yükselme + ölçek) bitsin; kulaklar kartı izler
	rr_box = rb.get_global_rect()
	var lc: Control = view.find_child("LevelCards", true, false) as Control
	var lc_r: Rect2 = lc.get_global_rect()
	var ears: Array = [rr_ear]
	for i in 3:
		ears.append((screen.cards[i] as Node).get_meta("key_ear"))
	var targets: Array = [rb, screen.cards[0], screen.cards[1], screen.cards[2]]
	var e0: Rect2 = (ears[0] as Control).get_global_rect()
	for j in ears.size():
		var er: Rect2 = (ears[j] as Control).get_global_rect()
		var tr: Rect2 = (targets[j] as Control).get_global_rect()
		assert(absf(er.position.x - e0.position.x) < 1.0 and absf(er.size.y - e0.size.y) < 1.0, "kulaklar aynı hizada, eş yükseklikte: %s / %s" % [er, e0])
		if j >= 1:
			var e1: Rect2 = (ears[1] as Control).get_global_rect()
			assert(er.size.is_equal_approx(e1.size) and er.size.x < e0.size.x - 10.0, "1-2-3 kulakları eş ve Space kulağından dar: %s / %s" % [er, e0])
		assert(er.position.x < lc_r.end.x and er.position.x > lc_r.end.x - 8.0 and er.end.x > lc_r.end.x + 40.0, "kulak panelin dışına yapışık: %s / panel %s" % [er, lc_r])
		assert(absf(er.get_center().y - tr.get_center().y) < 1.5, "kulak düğmesinin dikey ortasında: %d %s / %s" % [j, er, tr])
		assert(er.encloses(((ears[j] as Node).find_child("KeyHint", true, false) as Control).get_global_rect()), "kapak kulağın içinde")
	for i in 3:
		assert(absf((screen.cards[i] as Control).get_global_rect().end.x - rr_box.end.x) < 1.5, "karıştır sağ kenarı kartlarla hizalı")
	var last_card: Rect2 = (screen.cards[2] as Control).get_global_rect()
	assert(lc.get_global_rect().end.y - last_card.end.y < 40.0, "alt karıştır şeridi kalktı, panel son kartta biter")
	var reroll_presses: Array = [0]
	screen.reroll_button.disabled = false
	screen.reroll_button.pressed.connect(func() -> void: reroll_presses[0] += 1)
	var sp := InputEventKey.new()
	sp.keycode = KEY_SPACE
	sp.pressed = true
	screen.call("_input", sp)
	assert(reroll_presses[0] == 1, "BOŞLUK yan panelde de karıştırır")
	var got: Array = []
	screen.upgrade_chosen.connect(func(id: String, _t: int) -> void: got.append(id))
	var k2 := InputEventKey.new()
	k2.keycode = KEY_2
	k2.pressed = true
	screen.call("_unhandled_input", k2)
	await get_tree().create_timer(1.6).timeout
	assert(got.size() == 1 and str(got[0]) == str(screen._card_ids[1]), "2 tuşu ikinci kartı seçer: %s" % [got])
	screen.free()
	p.free()
	_restore_state()



## Pazar ekranı: tık = al, tek KARIŞTIR (satıcı bedeli, kendi sayacı) kayıtlıyı korur, YASAKLA iki basış ister, DEVAM / süre bir
## kez kapatır.
func _move_mouse(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)


## Madde 472: KAYDET / YASAKLA önizlemede yazılı düğmeler ve SEÇİLİ seçeneğe işler; satırın üstüne gelmek yalnız satırı vurgular,
## önizlemeyi değiştirmez (fareyi SATIN AL'a götürürken aradaki satırlar seçimi bozmasın). Gerçek fare hareketi.
func test_preview_save_and_ban_buttons() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	for k in 3:
		await get_tree().process_frame
	view.call("_set_tab", "arms") ## madde 1230: liste + önizleme düzeni yalnız SİLAH & KALKAN'da
	for k in 2:
		await get_tree().process_frame
	view.call("_select", "arms", 1)
	await get_tree().process_frame
	var name0: String = (view.find_child("DetailName", true, false) as Label).text
	var slot2: Control = view.find_child("Arms2", true, false)
	_move_mouse(slot2.get_global_rect().get_center())
	for k in 3:
		await get_tree().process_frame
	assert(view.get("_hover") == ["arms", 2], "satırın üstünde: %s" % [view.get("_hover")])
	assert(view.get("_focus") == ["arms", 1] and (view.find_child("DetailName", true, false) as Label).text == name0,
		"üstüne gelmek önizlemeyi değiştirmez")
	var hsb: StyleBox = (slot2.get_node("Face") as PanelContainer).get_theme_stylebox("panel")
	assert(Color(hsb.get("border_color")).a > 0.0, "üstündeki satır vurgulu")
	_move_mouse(Vector2(4, 4))
	for k in 3:
		await get_tree().process_frame
	assert(view.get("_hover") == [], "satırın dışında vurgu kalkar")
	var o: Dictionary = view.get("offers")
	var e1: Dictionary = o["arms"][1]
	## KAYDET seçiliye işler, kayıtlıyken yeşil "KAYITLI"; tekrar basınca kayıt kalkar (bağlantı ertelenmiş: düğme önizlemeyle yeniden kurulur)
	(view.find_child("SaveButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert(Market.is_saved(e1), "KAYDET seçiliyi kaydeder")
	var sb2: Button = view.find_child("SaveButton", true, false)
	assert(((sb2.get_meta("row") as HBoxContainer).get_child(1) as Label).text == "KAYITLI", "kayıtlıyken düğme KAYITLI yazar")
	sb2.pressed.emit()
	await get_tree().process_frame
	assert(not Market.is_saved(e1), "ikinci basış kaydı kaldırır")
	## YASAKLA: ilk basış kurar ("TEKRAR BAS"), ikinci basış yasaklar, yerine yeni seçenek
	var target: String = Market.offer_id(e1)
	(view.find_child("BanButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert(str(view.get("_ban_armed")) == "arms:1" and not GameManager.market_banned.has(target), "ilk basış yalnız kurar")
	var bb: Button = view.find_child("BanButton", true, false)
	assert(((bb.get_meta("row") as HBoxContainer).get_child(1) as Label).text == "TEKRAR BAS", "kurulunca TEKRAR BAS")
	bb.pressed.emit()
	await get_tree().process_frame
	assert(GameManager.market_banned.has(target), "ikinci basış yasaklar")
	assert(Market.offer_id((view.get("offers") as Dictionary)["arms"][1]) != target, "yerine yeni seçenek")
	screen.free()
	p.free()
	_restore_state()


## Madde 494 (kullanıcı 2026-11-08): ŞUNA DÖNÜŞÜR simgesine TIKLAYINCA o eşyanın ne olduğu ayrı pencerede açılır (yetenek ipucu gibi,
## pazarın ahşap çerçevesinde): ad / fiyat / açıklama / tarif; simgenin üstüne (yer yoksa altına) oturur, ekrandan taşmaz; aynı simgeye
## tekrar tık, pencerenin dışına tık, Esc ve önizlemenin yenilenmesi kapatır; penceredeki tık kapatmaz.
func _click_at(view: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	ev.global_position = pos
	view.call("_input", ev)


func _grect_t(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func _local_rect(view: Control, c: Control) -> Rect2:
	return view.get_global_transform().affine_inverse() * _grect_t(c)


func test_builds_into_icon_opens_item_popup() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	view.call("_set_tab", "arms")
	for k in 3:
		await get_tree().process_frame
	var det: Control = view.find_child("Detail", true, false)
	var pool: Dictionary = Market.candidates(p)
	var shown: int = 0
	var tallest: float = 0.0
	var first_e: Dictionary = {}
	var checked: Dictionary = {}
	var sides: Dictionary = {}
	for k: String in pool:
		for e: Dictionary in pool[k]:
			if str(e["type"]) != "item" or (Items.builds_into(str(e["key"])) as Array).is_empty():
				continue
			if first_e.is_empty() and (Items.builds_into(str(e["key"])) as Array).size() >= 2:
				first_e = e
			view.offers = {"items": [e], "upgrades": []}
			view.set("_focus", ["items", 0])
			view.call("_refresh_detail")
			await get_tree().process_frame
			var chips: Array = det.find_children("Chip_*", "Button", true, false)
			var ups: Array = Items.builds_into(str(e["key"]))
			assert(chips.size() == ups.size(), "%s: her ŞUNA DÖNÜŞÜR simgesi tıklanabilir düğme: %d / %d" % [e["key"], chips.size(), ups.size()])
			for ci in chips.size():
				var chip: Button = chips[ci]
				var uk: String = ups[ci]
				if checked.has(uk):
					continue ## aynı hedef eşyanın penceresi bir kez denetlenir
				checked[uk] = true
				chip.pressed.emit()
				await get_tree().process_frame
				var pop: Control = view.get_node_or_null("ItemPopup")
				assert(pop != null, "%s: tıklayınca pencere açılır" % uk)
				var pr: Rect2 = Rect2(pop.position, pop.size)
				var cr: Rect2 = _local_rect(view, chip)
				assert(pr.position.x >= view.POP_SCREEN_PAD - 0.5 and pr.end.x <= 1920.0 - view.POP_SCREEN_PAD + 0.5
					and pr.position.y >= view.POP_SCREEN_PAD - 0.5 and pr.end.y <= 1080.0 - view.POP_SCREEN_PAD + 0.5,
					"%s: pencere ekrandan taşmıyor: %s" % [uk, pr])
				assert(not pr.intersects(cr), "%s: pencere simgenin üstüne binmez: %s / %s" % [uk, pr, cr])
				## üstte / altta ise yatayda, yanda ise dikeyde simgenin hizasında (ekrana sığmıyorsa kayar)
				var side: String = str((pop.get_meta("notch") as Array)[1])
				sides[side] = int(sides.get(side, 0)) + 1
				var lo: float = view.POP_SCREEN_PAD
				if side == "above" or side == "below":
					assert(absf((pr.position.x + pr.size.x * 0.5) - (cr.position.x + cr.size.x * 0.5)) < 1.0 or pr.position.x <= lo + 0.5
						or pr.end.x >= 1920.0 - lo - 0.5, "%s: pencere simgenin hizasında (ekrana sığmıyorsa kayar)" % uk)
				else:
					assert(absf((pr.position.y + pr.size.y * 0.5) - (cr.position.y + cr.size.y * 0.5)) < 1.0 or pr.position.y <= lo + 0.5
						or pr.end.y >= 1080.0 - lo - 0.5, "%s: yandaki pencere simgenin hizasında (ekrana sığmıyorsa kayar)" % uk)
				var nm: Label = pop.find_child("PopupName", true, false)
				assert(nm != null and nm.text == Items.item_name(uk), "%s: pencerede eşyanın adı: %s" % [uk, nm.text if nm else "yok"])
				assert(pop.find_child("PopupDesc", true, false) != null or (Market.describe({"type": "item", "key": uk}, p)["lines"] as Array).is_empty(),
					"%s: pencerede açıklama" % uk)
				assert(pop.find_child("PopupRecipe", true, false) == null, "%s: pencerede tarif yok (satın alırken zaten görünüyor)" % uk)
				assert(pop.mouse_filter == Control.MOUSE_FILTER_STOP, "pencereye tık altındaki pencereye geçmez")
				tallest = maxf(tallest, pop.size.y)
				shown += 1
				chip.pressed.emit() ## aynı simgeye tekrar tık kapatır
				assert(view.get_node_or_null("ItemPopup") == null, "%s: aynı simgeye tekrar tık kapatır" % uk)
				assert(chip.tooltip_text != "", "%s: kapanınca ad/fiyat ipucu geri gelir" % uk)
	print("eşya penceresi: %d eşya, en uzun %.0f px, yerleşim %s" % [shown, tallest, sides])
	assert(shown >= 20, "çok sayıda eşyanın penceresi denetlendi: %d" % shown)
	## kapanma kuralları (ilk çok hedefli eşya)
	assert(not first_e.is_empty(), "iki hedefli bir eşya olmalı")
	view.offers = {"items": [first_e], "upgrades": []}
	view.set("_focus", ["items", 0])
	view.call("_refresh_detail")
	await get_tree().process_frame
	var chips2: Array = det.find_children("Chip_*", "Button", true, false)
	var ups2: Array = Items.builds_into(str(first_e["key"]))
	(chips2[0] as Button).pressed.emit()
	await get_tree().process_frame
	assert(view.get_node_or_null("ItemPopup") != null and str(view.get("_pop_key")) == ups2[0], "ilk simge açıldı")
	## başka simgeye tık: yenisi açılır, eskisi gider (tek pencere)
	(chips2[1] as Button).pressed.emit()
	await get_tree().process_frame
	assert(view.find_children("ItemPopup", "", true, false).size() == 1 and str(view.get("_pop_key")) == ups2[1], "başka simge: tek pencere, yeni eşya")
	## penceredeki tık ve açan simgenin kendi tıkı kapatmaz; başka yere tık kapatır
	var pop2: Control = view.get_node_or_null("ItemPopup")
	_click_at(view, _grect_t(pop2).get_center())
	assert(view.get_node_or_null("ItemPopup") != null, "pencerenin içine tık kapatmaz")
	_click_at(view, _grect_t(chips2[1]).get_center())
	assert(view.get_node_or_null("ItemPopup") != null, "açan simgenin tıkı _input'ta kapatmaz (aç/kapa simgenin kendi basışında)")
	_click_at(view, Vector2(4, 4))
	assert(view.get_node_or_null("ItemPopup") == null, "dışına tık kapatır")
	## Esc kapatır
	(chips2[0] as Button).pressed.emit()
	await get_tree().process_frame
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	view.call("_input", esc)
	assert(view.get_node_or_null("ItemPopup") == null, "Esc kapatır")
	## B (kumanda) kapatır (denetim 547: yalnız ESC kapatıyordu)
	(chips2[0] as Button).pressed.emit()
	await get_tree().process_frame
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	view.call("_input", pad_b)
	assert(view.get_node_or_null("ItemPopup") == null, "B (kumanda) kapatır")
	## önizleme yenilenince (seçim / satın alma / kaydet) kapanır
	(chips2[0] as Button).pressed.emit()
	await get_tree().process_frame
	view.call("_refresh_detail")
	assert(view.get_node_or_null("ItemPopup") == null, "önizleme yenilenince kapanır")
	screen.free()
	p.free()
	_restore_state()


func test_market_screen_buy_save_ban_and_close() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = _open_market(p)
	var view: Control = screen.get("view")
	var closed: Array = []
	screen.closed.connect(func() -> void: closed.append(1))
	var o: Dictionary = view.get("offers")
	view.call("_set_tab", "arms")
	## SİLAH & KALKAN: tık = SEÇ (almaz); alma ayrıntıdaki SATIN AL düğmesiyle (madde 433 ek 3)
	var bought: bool = false
	for i in (o["arms"] as Array).size():
		var e: Dictionary = o["arms"][i]
		if Market.block_reason(p, e) == "":
			var shards: int = GameManager.weapon_shards
			var cost: int = Market.shards(e)
			(view.find_child("Arms%d" % i, true, false) as Button).pressed.emit()
			assert(GameManager.weapon_shards == shards and not bool(e.get("sold", false)), "yuvaya tıklamak satın ALMAZ")
			assert(view.get("_focus") == ["arms", i], "tıklanan yuva seçilir")
			var bb: Button = view.find_child("BuyButton", true, false)
			var verb: Label = bb.find_child("Verb", true, false) as Label if bb else null
			assert(bb != null and not bb.disabled and verb != null and verb.text == "SATIN AL", "ayrıntıda açık SATIN AL düğmesi")
			var go_b: Button = view.get("go_button")
			assert((go_b.find_child("Text", true, false) as Label).text == "DEVAM ET", "tabela yazısı")
			bb.pressed.emit()
			assert(GameManager.weapon_shards == shards - cost and bool(e["sold"]), "SATIN AL seçili seçeneği alır")
			bought = true
			break
	assert(bought, "alınabilir bir silah/kalkan olmalı")
	## alınamayan seçilince düğme kapalı
	GameManager.weapon_shards = 0
	view.call("refresh")
	for i in (o["arms"] as Array).size():
		if bool((o["arms"][i] as Dictionary).get("sold", false)):
			continue
		view.call("_select", "arms", i)
		var bb0: Button = view.find_child("BuyButton", true, false)
		assert(bb0 == null or bb0.disabled, "parçacık yetmezken SATIN AL kapalı")
		break
	GameManager.weapon_shards = 99
	view.call("refresh")
	## kaydet + tek karıştırma
	var si: int = 0
	while bool((o["arms"][si] as Dictionary).get("sold", false)):
		si += 1
	view.call("toggle_save", "arms", si)
	var saved_id: String = Market.offer_id(o["arms"][si])
	var face0: PanelContainer = view.find_child("Arms%d" % si, true, false).get_node("Face")
	var st0: StyleBox = face0.get_theme_stylebox("panel")
	assert(st0.get("bg_color") in [HudTheme.SAVED_FILL, HudTheme.SAVED_FILL_HOVER] and Color(st0.get("border_color"), 1.0).is_equal_approx(HudTheme.SAVED_EDGE),
		"kayıtlı satır yeşil: %s / %s" % [st0.get("bg_color"), st0.get("border_color")])
	assert(face0.find_child("SavedLock", true, false) != null, "kayıtlı satırda adın önünde kilit simgesi")
	for e: Dictionary in o["upgrades"]:
		if str(e["type"]) == "wgroup":
			assert(Market.describe(e, p)["tag_col"] == Market.TAG_WEAPON, "silah geliştirme kenarı turuncu: %s" % e)
	var gold2: int = GameManager.gold
	view.call("reroll")
	assert(GameManager.gold == gold2 - Market.reroll_cost(0) and int(view.get("shop_rerolls")) == 1, "karıştırma bedeli satıcınınki")
	var o2: Dictionary = view.get("offers")
	assert(_ids(o2["arms"]).has(saved_id), "kayıtlı seçenek karıştırmada kalır")
	## yasak: ilk basış kurar, ikinci basış yasaklar
	var bi: int = 0 if Market.offer_id(o2["arms"][0]) != saved_id else 1
	var target: String = Market.offer_id(o2["arms"][bi])
	view.call("press_ban", "arms", bi)
	assert(Market.bans_left() == Market.BAN_LIMIT and not GameManager.market_banned.has(target), "ilk basış yasaklamaz")
	view.call("press_ban", "arms", bi)
	assert(GameManager.market_banned.has(target) and Market.bans_left() == Market.BAN_LIMIT - 1, "ikinci basış yasaklar")
	assert(Market.offer_id((view.get("offers") as Dictionary)["arms"][bi]) != target, "yerine yeni seçenek")
	## EŞYALAR (madde 1230): 3 efsanevi sütun; FAVORİLE kaydeder, parça satırı o parçayı, SATIN AL eşyanın tamamını alır
	GameManager.gold = 99999
	GameManager.owned_items = []
	view.call("_set_tab", "items")
	view.call("refresh")
	await get_tree().process_frame
	var oi: Dictionary = view.get("offers")
	var leg: Dictionary = oi["items"][0]
	var col: Control = view.find_child("ItemColumn0", true, false)
	(col.find_child("Favorite", true, false) as Button).pressed.emit()
	assert(Market.is_saved(leg), "FAVORİLE kaydeder")
	await get_tree().process_frame
	col = view.find_child("ItemColumn0", true, false)
	assert((col.find_child("Favorite", true, false) as Button).text == "FAVORİDE", "favorideyken FAVORİDE yazar")
	var nxt: Dictionary = Market.open_offers(p)
	assert(_ids(nxt["items"]).has(Market.offer_id(leg)), "favori sonraki ziyarette de pazarda")
	var part_key: String = str((col.find_child("Part0", true, false) as Button).get_meta("key", ""))
	var gold3: int = GameManager.gold
	(col.find_child("Part0", true, false) as Button).pressed.emit()
	assert(Items.owns(GameManager.owned_items, part_key) and GameManager.gold < gold3, "parça satırı parçayı alır: %s" % part_key)
	await get_tree().process_frame
	col = view.find_child("ItemColumn0", true, false)
	var owned_row: bool = false
	for pb in col.find_children("Part*", "Button", true, false):
		if str((pb as Button).get_meta("key", "")) == part_key and (pb as Button).disabled:
			owned_row = true
	assert(owned_row, "alınan parça SENDE")
	var left: int = Market.price(leg)
	assert(left < GameManager.apply_shop_discount(Items.cost(str(leg["key"]))), "parça sendeyken kalan fiyat düşer")
	var gold4: int = GameManager.gold
	(col.find_child("BuyAll", true, false) as Button).pressed.emit()
	assert(Items.owns(GameManager.owned_items, str(leg["key"])) and GameManager.gold == gold4 - left and bool(leg.get("sold", false)), "SATIN AL eşyayı alır")
	assert(not Items.owns(GameManager.owned_items, part_key), "alınan parça tarifte tüketilir")
	assert(not Market.is_saved(leg), "alınınca favori düşer")
	## DEVAM bir kez
	(view.get("go_button") as Button).pressed.emit()
	screen.call("close")
	assert(closed.size() == 1, "DEVAM ekranı bir kez kapatır")
	screen.free()
	var screen2: CanvasLayer = _open_market(p)
	var closed2: Array = []
	screen2.closed.connect(func() -> void: closed2.append(1))
	screen2.call("_on_timer_tick", 0.0)
	assert(closed2.size() == 1, "süre dolunca pazar kapanır")
	screen2.free()
	var screen3: CanvasLayer = _open_market(p)
	var closed3: Array = []
	screen3.closed.connect(func() -> void: closed3.append(1))
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	screen3.call("_input", space)
	assert(closed3.is_empty(), "basışı bu ekranda görülmeyen BOŞLUK bırakışı kapatmaz")
	space.pressed = true
	screen3.call("_input", space)
	assert(closed3.is_empty(), "BOŞLUK basılıyken kapanmaz")
	space.pressed = false
	screen3.call("_input", space)
	assert(closed3.size() == 1, "BOŞLUK bırakılınca DEVAM ET")
	screen3.free()
	p.free()
	_restore_state()


## Madde 1121: tuş ipuçları yeni oyuncuda açık ve TEK parça. 8 tuşun (1-2-3, Space, Q-E-R-F) HER BİRİ 10 kez kullanılınca ayar
## KOMPLE kendiliğinden kapanır; öncesinde hiçbir kulak kalkmaz. Oyuncu ayarı kendisi açarsa bir daha kendiliğinden kapanmaz.
## UISound.key_hints_save kapalı (_save_state): kullanıcının ayar dosyasına yazılmaz.
func test_key_hints_learn_and_toggle() -> void:
	_save_state()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var screen: CanvasLayer = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	screen.set("side_panel", true)
	screen.set("screen_level", 3)
	add_child(screen)
	await get_tree().process_frame
	var view: Control = screen.get("_market_view")
	var ears: Array = [screen.reroll_button.get_meta("key_ear")]
	for i in 3:
		ears.append((screen.cards[i] as Node).get_meta("key_ear"))
	var all_visible := func(want: bool, why: String) -> void:
		view.call("_sync_ears")
		for e: Control in ears:
			assert(e.visible == want, "%s: %s" % [why, e.name])
	all_visible.call(true, "yeni oyuncuda bütün kulaklar açık")
	var ids: Array = UISound.KEY_HINT_IDS
	for id: String in ids:
		for k in UISound.KEY_HINT_LEARN_USES:
			UISound.note_key_hint_use(id)
		if id != ids[-1]:
			all_visible.call(true, "%s öğrenildi ama diğerleri eksik: hiçbir kulak kalkmaz" % id)
			assert(UISound.key_hints_enabled and UISound.key_hint_visible("skill"), "ayar hâlâ açık")
	all_visible.call(false, "her tuş 10'ar kez: ayar komple kapandı")
	assert(not UISound.key_hints_enabled and not UISound.key_hint_visible("skill"), "ayar kendiliğinden kapalı (Q etiketi de)")
	UISound.set_key_hints_enabled(true)
	assert(UISound.key_hints_manual, "oyuncu kendisi açtı")
	for id: String in ids:
		for k in UISound.KEY_HINT_LEARN_USES + 5:
			UISound.note_key_hint_use(id)
	all_visible.call(true, "elle açılan ayar kendiliğinden kapanmaz")
	assert(UISound.key_hints_enabled, "elle açık kalır")
	UISound.set_key_hints_enabled(false)
	all_visible.call(false, "oyuncu kapattı")
	screen.free()
	p.free()
	_restore_state()
