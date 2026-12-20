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


func test_trade_tab() -> void:
	var names: Array = ["gold", "weapon_shards", "owned_weapons", "owned_items", "revives_remaining", "max_revives", "selected_spiritual"]
	var saved: Dictionary = {}
	for n: String in names:
		saved[n] = GameManager.get(n)
	GameManager.selected_spiritual = ""
	GameManager.max_revives = 3
	GameManager.revives_remaining = 2
	GameManager.weapon_shards = 0
	GameManager.owned_items = [{"key": "kanli_yakut"}, {"key": "ceviklik_yuzugu"}]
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
	view.call("_set_tab", "trade")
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

	press.call("SellItem0")
	assert(GameManager.owned_items.size() == 2, "ilk basış yalnız onay ister")
	press.call("SellItem1")
	assert(GameManager.owned_items.size() == 2, "başka satıra basmak onayı taşır, satmaz")
	press.call("SellItem1")
	assert(GameManager.owned_items.size() == 1 and GameManager.owned_items[0]["key"] == "kanli_yakut", "onaylanan eşya satıldı")
	assert(GameManager.gold == heart + Items.sell_refund("ceviklik_yuzugu"), "eşya iadesi")

	press.call("SellWeapon1")
	press.call("SellWeapon1")
	assert(GameManager.owned_weapons.size() == 1 and p.removed == [1], "silah satıldı, oyuncudan kalktı")
	assert(GameManager.weapon_shards == 8, "10 parçacığın 7'si geri geldi")
	assert((view.find_child("SellWeapon0", true, false) as Button).disabled, "son silah satılamaz")
	assert(Logic.sell_weapon(p, 0).is_empty() and GameManager.owned_weapons.size() == 1, "kural da son silahı korur")

	view.free()
	p.free()
	for n: String in names:
		GameManager.set(n, saved[n])
