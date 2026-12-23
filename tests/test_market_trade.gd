extends Node

const Logic := preload("res://scripts/weapon_shop_logic.gd")
const MarketView := preload("res://scripts/level_market_view.gd")


class FakePlayer extends Node2D:
	var level: int = 12
	var luck: float = 0.0
	var max_health: float = 300.0
	var removed: Array = []

	func get_upgrade_count(_id: String) -> int:
		return 0

	func get_max_owned_weapons() -> int:
		return 3

	func get_max_item_slots() -> int:
		return 9

	func remove_owned_weapon(i: int) -> bool:
		removed.append(i)
		return true

	func sell_owned_item(i: int) -> int:
		var refund: int = Items.sell_refund(str(GameManager.owned_items[i]["key"]))
		GameManager.owned_items.remove_at(i)
		GameManager.gold += refund
		return refund


func test_buy_heart_and_shard() -> void:
	var names: Array = ["gold", "weapon_shards", "owned_weapons", "owned_items", "revives_remaining", "max_revives", "selected_spiritual"]
	var saved: Dictionary = {}
	for n: String in names:
		saved[n] = GameManager.get(n)
	GameManager.selected_spiritual = ""
	GameManager.max_revives = 3
	GameManager.revives_remaining = 2
	GameManager.weapon_shards = 0
	GameManager.owned_items = [{"key": "kanli_yakut"}]
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("uzunkilic", 1, 0), EnchantDefs.new_weapon_entry("yay", 1, 0, 10)]
	for w: Dictionary in GameManager.owned_weapons:
		EnchantDefs.ensure_trait(w)
	var heart: int = Logic.heart_gold_cost()
	var shard: int = Logic.shard_gold_cost()
	assert(Logic.HEART_GOLD == 500 and Logic.SHARD_GOLD == 1000, "kalp 500, parçacık 1000 altın")
	GameManager.gold = heart * 2 + shard
	var p := FakePlayer.new()
	add_child(p)
	var view: Control = MarketView.new()
	add_child(view)
	view.setup_market(p, 5)
	view.call("_set_tab", "bag")
	var press := func(n: String) -> void:
		(view.find_child(n, true, false) as Button).pressed.emit()

	press.call("BuyHeart")
	assert(GameManager.revives_remaining == 3 and GameManager.gold == heart + shard, "kalp alındı")
	assert((view.find_child("BuyHeart", true, false) as Button).disabled, "kalp doluyken alınamaz")
	GameManager.buy_revive_heart(heart)
	assert(GameManager.revives_remaining == 3 and GameManager.gold == heart + shard, "tavan aşılmaz, altın gitmez")
	press.call("BuyShard")
	assert(GameManager.weapon_shards == 1 and GameManager.gold == heart, "parçacık alındı")
	assert((view.find_child("BuyShard", true, false) as Button).disabled, "altın yetmezse parçacık alınamaz")
	for sec: String in ["items", "arms", "upgrades", "bag"]:
		view.call("_set_tab", sec)
		var on: bool = sec == "upgrades" or sec == "bag"
		assert((view.find_child("BuyHeart", true, false) as Button).visible == on and (view.get("_shop_reroll") as Button).visible != on,
			"kalp / parçacık düğmeleri karıştırmanın yerinde: %s" % sec)
	GameManager.owned_weapons = GameManager.owned_weapons.slice(0, 1)
	assert(Logic.sell_weapon(p, 0).is_empty() and GameManager.owned_weapons.size() == 1, "kural da son silahı korur")

	view.free()
	p.free()
	for n: String in names:
		GameManager.set(n, saved[n])


func test_bag_tab_sells_and_inspects() -> void:
	var names: Array = ["gold", "weapon_shards", "owned_weapons", "owned_items"]
	var saved: Dictionary = {}
	for n: String in names:
		saved[n] = GameManager.get(n)
	GameManager.gold = 0
	GameManager.weapon_shards = 0
	GameManager.owned_items = [{"key": "kanli_yakut"}, {"key": "ceviklik_yuzugu"}]
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("uzunkilic", 1, 0), EnchantDefs.new_weapon_entry("yay", 1, 0, 10)]
	for w: Dictionary in GameManager.owned_weapons:
		EnchantDefs.ensure_trait(w)
	var p := FakePlayer.new()
	add_child(p)
	var view: Control = MarketView.new()
	add_child(view)
	view.setup_market(p, 5)
	view.call("_set_tab", "arms")
	var ev := InputEventAction.new()
	ev.action = &"inventory"
	ev.pressed = true
	view.call("_input", ev)
	var bag: Control = view.find_child("BagPage", true, false)
	assert(view.get("_tab") == "bag" and bag.is_visible_in_tree(), "envanter tuşu sekmeyi açar")
	assert(not bag.is_in_group(&"gamepad_modal"), "dükkandaki çanta ayrı pencere sayılmaz")
	bag.call("_on_sell_item", 1)
	assert(GameManager.owned_items.size() == 2, "seçmek satmaz")
	var changed: Array = [0]
	view.market_changed.connect(func() -> void: changed[0] += 1)
	(bag.get("_ch_sell_btn") as Button).pressed.emit()
	assert(GameManager.owned_items.size() == 1 and GameManager.owned_items[0]["key"] == "kanli_yakut", "seçilen eşya satıldı")
	assert(GameManager.gold == Items.sell_refund("ceviklik_yuzugu"), "altın bir kez geldi: %d" % GameManager.gold)
	assert(changed[0] == 1, "dükkan yenilendi")
	bag.call("_ch_select", "weapon", 1)
	(bag.get("_ch_sell_btn") as Button).pressed.emit()
	assert(GameManager.owned_weapons.size() == 1 and p.removed == [1], "silah satıldı, oyuncudan kalktı")
	assert(GameManager.weapon_shards == 7, "10 parçacığın 7'si geri geldi: %d" % GameManager.weapon_shards)
	bag.call("_ch_select", "weapon", 0)
	assert((bag.get("_ch_sell_btn") as Button).disabled, "son silah satılamaz")
	GameManager.owned_items = [{"key": "ceviklik_yuzugu"}, {"key": "kanli_yakut"}]
	bag.call("_refresh")
	assert((bag.get("_item_slot_icons") as Dictionary).size() == 2, "yeni alınan eşya çantada görünür")
	view.call("_input", ev)
	assert(view.get("_tab") == "arms", "aynı tuş önceki sekmeye döner")
	view.free()
	p.free()
	for n: String in names:
		GameManager.set(n, saved[n])
