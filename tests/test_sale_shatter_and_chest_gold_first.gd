extends Node

## Altın kazancı: sandık, satış, görev ve hediye altını sayaca anında ve tek sesle eklenir; arayüze uçan para ve eşya parçalanması yok
## (kullanıcı 2026-12-23, görsel karmaşa azalsın). Sandıkta önce altın saçılıp havada solar (chest_gold_burst.gd), sonra eşya çıkar.

const FxScript: GDScript = preload("res://scripts/gold_reward_fx.gd")
const ChestMenuScript: GDScript = preload("res://scripts/chest_menu.gd")
const InventoryPanelScene: PackedScene = preload("res://scenes/inventory_panel.tscn")
const ChestOpenAnimScript: GDScript = preload("res://scripts/chest_open_anim.gd")

var _saved_gold: int = 0
var _nodes: Array[Node] = []


class FakePlayer extends Node2D:
	func get_max_item_slots() -> int:
		return 3

	func sell_owned_item(index: int) -> int:
		var key: String = str((GameManager.owned_items[index] as Dictionary).get("key", ""))
		GameManager.owned_items.remove_at(index)
		var refund: int = Items.sell_refund(key)
		GameManager.gold += refund
		return refund


func _begin() -> void:
	_saved_gold = GameManager.gold


func _end() -> void:
	FxScript.set(&"_inst", null)
	GameManager.gold = _saved_gold
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _fx() -> Node:
	var fx: Node = FxScript.new()
	add_child(fx)
	_nodes.append(fx)
	return fx


# ------------------------------------------------------------------ zamanlama (sandık: önce altın, sonra eşya)

func test_chest_card_comes_out_after_the_gold_amount() -> void:
	assert(ChestMenuScript.chest_card_delay(0, false) == 0.0, "altın yoksa kart hemen")
	assert(is_equal_approx(ChestMenuScript.chest_card_delay(100, true), ChestMenuScript.CHEST_GOLD_SKIPPED_DELAY), "animasyon atlandıysa kısa bekleme")
	assert(is_equal_approx(ChestMenuScript.chest_card_delay(100000, false), ChestMenuScript.CHEST_GOLD_CARD_DELAY), "bekleme altın miktarından bağımsız")
	assert(ChestMenuScript.CHEST_GOLD_CARD_DELAY <= 1.0, "kart en geç ~1 sn")


## Kullanıcı 2026-12-23: sandık / arkadaş altını arayüze uçmasın, sayaç anında artsın (görsel karmaşa azalsın).
func test_direct_gold_reaches_the_counter_at_once_without_coins() -> void:
	_begin()
	GameManager.gold = 100
	var fx: Node = _fx()
	FxScript.set(&"_inst", fx)
	FxScript.give_direct(get_tree(), 120)
	assert(GameManager.gold == 220, "altın eklenir: %d" % GameManager.gold)
	fx._process(0.016)
	assert(FxScript.display_gold() == 220, "sayaç bir karede tam değeri gösterir: %d" % FxScript.display_gold())
	assert(int(fx._pending) == 0, "yolda altın yok")
	assert(fx._voice.playing, "altın sesi çalar")
	_end()


func test_friend_gift_and_chest_use_the_direct_path() -> void:
	var nm: String = FileAccess.get_file_as_string("res://scripts/network_manager.gd")
	var g: int = nm.find("func receive_gold_gift(")
	assert(nm.substr(g, 700).contains("GoldRewardFx.give_direct("), "arkadaş hediyesi doğrudan eklenir")
	var cm: String = FileAccess.get_file_as_string("res://scripts/chest_menu.gd")
	assert(cm.contains("GoldRewardFx.give_direct(get_tree(), _chest_gold)") and not cm.contains("give_from_screen"), "sandık altını doğrudan eklenir")
	var fx_src: String = FileAccess.get_file_as_string("res://scripts/gold_reward_fx.gd")
	assert(not fx_src.contains("gold_coin_frames") and not fx_src.contains("_coins") and not fx_src.contains("shatter"), "uçan para da eşya parçalanması da kalmadı")


## Görev altını, tamamlandı penceresi açılana kadar sayaçta görünmez; bırakılınca bir anda eklenir.
func test_mission_gold_waits_for_the_window_then_lands_at_once() -> void:
	_begin()
	GameManager.gold = 100
	var fx: Node = _fx()
	FxScript.set(&"_inst", fx)
	FxScript.hold(get_tree(), 60, &"mission")
	assert(GameManager.gold == 160 and FxScript.display_gold() == 100, "altın eklendi, sayaç pencereyi bekler")
	assert(FxScript.held_amount(&"mission") == 60, "pencere miktarı okuyabilir")
	FxScript.release(&"mission")
	assert(FxScript.display_gold() == 160 and FxScript.held_amount(&"mission") == 0, "bırakılınca sayaç anında artar")
	FxScript.hold(get_tree(), 40, &"mission")
	fx._process(FxScript.HOLD_TIMEOUT + 0.1)
	assert(FxScript.display_gold() == 200, "pencere hiç açılmazsa süre dolunca eklenir")
	_end()


# ------------------------------------------------------------------ kart sesi: kart ekrana inip oturunca (kapak patlayınca değil)

## Kökteki ödül çınlaması oynatıcılarını sayar (Reward.wav / elitte Magic Seal) ve temizler.
func _take_chimes(stream_path: String) -> int:
	var n: int = 0
	for c in get_tree().root.get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).stream != null and (c as AudioStreamPlayer).stream.resource_path == stream_path:
			n += 1
			c.free()
	return n


func test_reward_chime_plays_at_burst_by_default_but_not_when_the_owner_defers_it() -> void:
	var reward: String = ChestOpenAnimScript.SFX_REWARD.resource_path
	_take_chimes(reward)
	var a: Control = ChestOpenAnimScript.new()
	a.setup(false, 2)
	add_child(a)
	_nodes.append(a)
	a._on_burst()
	assert(_take_chimes(reward) == 1, "varsayılan: ödül çınlaması kapak patlayınca çalar (enchant_screen.gd eski davranış)")
	var b: Control = ChestOpenAnimScript.new()
	b.setup(false, 2)
	b.chime_on_burst = false
	add_child(b)
	_nodes.append(b)
	b._on_burst()
	assert(_take_chimes(reward) == 0, "chime_on_burst=false: patlamada çınlama YOK (kart inince çalacak)")
	assert(b._burst_sent, "burst sinyali yine de gider")
	_take_chimes(ChestOpenAnimScript.SFX_COINS.resource_path) ## patlama para sesi de kökte kalmasın


func test_play_reward_chime_picks_the_elite_or_tier_sound() -> void:
	var reward: String = ChestOpenAnimScript.SFX_REWARD.resource_path
	var elite: String = ChestOpenAnimScript.SFX_ELITE.resource_path
	_take_chimes(reward)
	_take_chimes(elite)
	ChestOpenAnimScript.play_reward_chime(get_tree(), 3, false)
	assert(_take_chimes(reward) == 1 and _take_chimes(elite) == 0, "normal sandık: Reward çınlaması")
	ChestOpenAnimScript.play_reward_chime(get_tree(), 3, true)
	assert(_take_chimes(elite) == 1 and _take_chimes(reward) == 0, "elit sandık: mühür sesi")
	ChestOpenAnimScript.play_reward_chime(get_tree(), 9, false) ## nadirlik 4'e kısılır, hata vermez
	assert(_take_chimes(reward) == 1, "büyük nadirlik değeri de çalar")


func test_chest_menu_defers_the_chime_to_the_card_landing() -> void:
	## Davranışı gerçek menüyle sınayan ekran testi scratchpad'de (perf_chest.gd); burada kablolama: menü patlamadaki çınlamayı kapatır,
	## kart inişinde kendisi çalar.
	var src: String = FileAccess.get_file_as_string("res://scripts/chest_menu.gd")
	assert(src.contains("anim.chime_on_burst = false"), "menü patlamadaki çınlamayı kapatmalı")
	assert(src.contains("ChestOpenAnim.play_reward_chime(get_tree(), tier, _is_elite)"), "menü kart inince çınlamayı çalmalı")


# ------------------------------------------------------------------ envanter satışı

func test_inventory_sale_removes_the_item_pays_once_and_updates_the_counter() -> void:
	_begin()
	var keys: Array = Items.DEFS.keys()
	var key: String = ""
	for k in keys:
		if Items.sell_refund(str(k)) > 0 and Items.icon(str(k)) != null:
			key = str(k)
			break
	assert(key != "", "satılabilir ikonlu bir eşya bulunmalı")
	var saved_items: Array = GameManager.owned_items.duplicate(true)
	GameManager.owned_items = [{"key": key, "spent": 0}]
	GameManager.gold = 100
	var fx: Node = _fx()
	FxScript.set(&"_inst", fx) ## gerçek oyundaki tekil FX düğümünün yerine
	var player := FakePlayer.new()
	add_child(player)
	_nodes.append(player)
	var panel: Control = InventoryPanelScene.instantiate()
	panel.player = player
	add_child(panel)
	_nodes.append(panel)
	panel._refresh_items_grid()
	assert(panel._item_slot_icons.has(0), "eşya yuvasının ikonu kaydedilir")
	var refund: int = Items.sell_refund(key)
	panel._do_sell_item(0)
	assert(GameManager.owned_items.is_empty(), "eşya envanterden çıkar")
	assert(GameManager.gold == 100 + refund, "altın TEK kez eklenir: %d" % GameManager.gold)
	assert(fx.get_child_count() == 1, "yalnız ses oynatıcı var, görsel parça yok: %d" % fx.get_child_count())
	assert(FxScript.display_gold() == 100 + refund, "HUD sayacı anında artar")
	GameManager.owned_items = saved_items
	_end()
