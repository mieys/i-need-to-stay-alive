extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const S: GDScript = preload("res://scripts/spiritual_skills.gd")


class MainStub extends "res://scripts/main.gd":
	func _enter_tree() -> void:
		pass

	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _exit_tree() -> void:
		pass


var _main: MainStub = null
var _player: Node = null
var _old_scene: Node = null
var _old_spirit: String = ""
var _old_tiers: Array = []


func _setup() -> void:
	_old_scene = get_tree().current_scene
	_old_spirit = GameManager.selected_spiritual
	_old_tiers = GameManager.pending_chest_tiers.duplicate()
	GameManager.selected_spiritual = S.PARA
	GameManager.pending_chest_tiers = []
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	_main = MainStub.new()
	get_tree().root.add_child(_main)
	get_tree().current_scene = _main
	_player = PlayerScene.instantiate()
	_main.add_child(_player)
	_main.player = _player


func _teardown() -> void:
	get_tree().paused = false
	get_tree().current_scene = _old_scene
	_main.free()
	GameManager.selected_spiritual = _old_spirit
	GameManager.pending_chest_tiers = _old_tiers


func _close_market() -> void:
	var screen: Node = _main._active_market_screen
	screen.emit_signal("closed")


func test_spirit_opens_shop_without_touching_button_charge() -> void:
	_setup()
	_main._shop_charge_left = 77.0
	GameManager.pending_chest_tiers = [1]
	_player._try_spirit_skill()
	assert(_main._active_market_screen != null, "ruhani yetenek dükkanı açar")
	assert(_player.spirit_state == "cooldown" and _player.spirit_timer == 120.0, "120sn bekleme")
	assert(_main._shop_charge_left == 77.0 and not _main.is_shop_stop_active() and not _main._shop_market_after_chests,
		"dükkan düğmesinin sayacına ve akışına dokunmaz")
	assert(not _main.can_open_shop(), "açıkken düğme ikinci dükkan açmaz")
	_close_market()
	assert(_main._active_market_screen == null and not _main.is_local_limbo() and not get_tree().paused, "kapanınca oyun sürer")
	assert(GameManager.pending_chest_tiers.size() == 1 and not _main._local_chest_menu_open, "biriken sandıklar açılmaz")
	assert(_main._shop_charge_left == 77.0, "kapanınca da sayaç aynı: %s" % _main._shop_charge_left)
	_player._try_spirit_skill()
	assert(_main._active_market_screen == null, "beklemedeyken açmaz")
	_teardown()


func test_ready_button_stays_ready_after_spirit_shop() -> void:
	_setup()
	_main._shop_charge_left = 0.0
	_player.try_spirit_click()
	assert(_main._active_market_screen != null, "simgeye tıklama dükkanı açar")
	_close_market()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_main.shop_ready() and _main.can_open_shop(), "düğme hakkı duruyor")
	_teardown()


func test_refused_shop_does_not_start_cooldown() -> void:
	_setup()
	_main._shop_stop_active = true
	_main._local_limbo = true
	_player._try_spirit_skill()
	assert(_main._active_market_screen == null and _player.spirit_state == "ready", "açılamazsa bekleme başlamaz")
	_teardown()


func test_charge_keeps_ticking_during_spirit_shop_if_world_runs() -> void:
	_setup()
	_main._shop_charge_left = 100.0
	_main._local_limbo = true
	_main._spirit_shop_active = true
	get_tree().paused = false
	_main._process_shop_charge(1.0)
	assert(_main._shop_charge_left == 99.0, "dünya akıyorsa sayaç işler")
	get_tree().paused = true
	_main._process_shop_charge(1.0)
	assert(_main._shop_charge_left == 99.0, "dünya durunca sayaç da durur")
	_teardown()


func test_para_cooldown_ticks_and_gold_continues() -> void:
	_setup()
	GameManager.gold = 0
	_player.spirit_state = "cooldown"
	_player.spirit_timer = 10.0
	for i in range(10):
		_player._process_spirit(1.0)
	assert(_player.spirit_state == "ready", "bekleme dolar")
	assert(GameManager.gold == S.PARA_GOLD, "pasif altın sürer: %d" % GameManager.gold)
	_teardown()
