extends Node

const DebugMenuScript: GDScript = preload("res://scripts/debug_menu.gd")
const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const MainScript: GDScript = preload("res://scripts/main.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")

var _made: Array[Node] = []


class FakeHud extends CanvasLayer:
	var level: int = 0

	func update_level(v: int) -> void:
		level = v


func _cleanup() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	GameManager.debug_mode_unlocked = false
	GameManager.debug_immortal = false
	GameManager.debug_free_skills = false
	GameManager.debug_no_drops = false
	GameManager.debug_enemy_spawns_enabled = true
	Enemy._drop_spawn_queue.clear()
	GameManager.fast_early_tiers = false
	GameManager.reset()
	Engine.time_scale = 1.0


func _begin() -> void:
	MetaProgressScript.set_path_override("user://test_debug_menu_meta.cfg")
	_cleanup()
	get_tree().current_scene = self


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _spawner() -> Node:
	var sp: Node = SpawnerScript.new()
	sp.name = "EnemySpawner"
	_add(sp)
	sp.set_process(false)
	return sp


func _player(char_id: int = 1) -> Node:
	GameManager.selected_char_id = char_id
	GameManager.selected_character = int(Characters.get_def(char_id).get("skill", 1))
	var p: Node = PlayerScene.instantiate()
	_add(p)
	p.set_process(false)
	p.set_physics_process(false)
	return p


func test_pages_build_on_first_open_and_fit_the_width() -> void:
	_begin()
	_spawner()
	_player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	assert(menu.get_child_count() == 0, "açılmadan hiçbir şey kurulmaz")
	menu.call("open")
	for i in range(DebugMenuScript.TABS.size()):
		menu.call("_show_page", i)
		await get_tree().process_frame
		await get_tree().process_frame
		var page: ScrollContainer = (menu.get("_pages") as Array)[i]
		assert(page.visible)
		assert(page.get_child(0).get_combined_minimum_size().x <= DebugMenuScript.PANEL_W - 42.0,
				"%s sayfası taşmıyor: %f" % [DebugMenuScript.TABS[i], page.get_child(0).get_combined_minimum_size().x])
	assert((menu.get("_weapon_buttons") as Dictionary).size() == (load("res://scripts/weapon_catalog.gd") as GDScript).get("KEYS").size() and (menu.get("_item_buttons") as Dictionary).size() == Items.DEFS.size())
	_cleanup()


func test_every_creature_has_a_button() -> void:
	_begin()
	var sp: Node = _spawner()
	_player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	menu.call("open")
	var buttons: Dictionary = menu.get("_creature_buttons")
	for id: String in sp.get_debug_creature_ids():
		if id != "kardes_ok1" and id != "kardes_buyu1":
			assert(buttons.has(id), "düğmesi yok: " + id)
	_cleanup()


func test_add_levels_auto_picks_cards_without_screens() -> void:
	_begin()
	var main: Node = MainScript.new()
	_made.append(main)
	var p: Node = _player()
	main.player = p
	main.hud = _add(FakeHud.new())
	GameManager.team_leveled_up.connect(main._on_team_leveled_up)
	var hp_before: float = p.max_health
	assert(main.debug_add_levels(10, true) == 10, "10 level")
	assert(GameManager.team_level == 11 and p.level == 11)
	assert(main._pending_level_ups == 0 and main._level_up_screen_levels.is_empty() and not main._level_up_screen_launch_pending, "ekran açılmaz")
	assert(p.max_health > hp_before, "level kazancı işledi")
	assert(p.upgrade_log.size() + p.skill_evolutions.size() == 10, "her level bir kart: %d + %d" % [p.upgrade_log.size(), p.skill_evolutions.size()])
	assert(not main._debug_auto_cards)
	GameManager.team_leveled_up.disconnect(main._on_team_leveled_up)
	_cleanup()


func test_only_host_levels_the_team() -> void:
	_begin()
	var main: Node = MainScript.new()
	_made.append(main)
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = false
	assert(main.debug_add_levels(5, true) == 0 and GameManager.team_level == 1)
	NetworkManager.is_multiplayer_active = false
	_cleanup()


func test_tier_jump_lands_on_the_target_and_never_goes_back() -> void:
	for fast: bool in [false, true]:
		_begin()
		GameManager.selected_map = "ana"
		GameManager.fast_early_tiers = fast
		var sp: Node = _spawner()
		_player()
		for target: int in [2, 4, 7, 10]:
			assert(sp.debug_jump_to_tier(target), "kademe %d (hızlı=%s): %s" % [target, str(fast), sp.debug_last_error])
			assert(sp.debug_current_tier() == target)
			assert(not sp.debug_jump_to_tier(target) and not sp.debug_jump_to_tier(target - 1), "geri gidilmez")
		for tier in sp._active_boss_tiers().keys():
			assert(sp._boss_tiers_spawned.has(tier) == (int(tier) < 10), "atlanan kademenin bossu sonradan doğmaz, hedefinki doğar: %s" % str(tier))
		_cleanup()


func test_tier_jump_releases_a_tier_held_by_its_boss() -> void:
	_begin()
	GameManager.selected_map = "ana"
	var sp: Node = _spawner()
	_player()
	assert(sp.debug_jump_to_tier(5))
	var boss_tier: int = 5
	sp._boss_tiers_spawned[boss_tier] = true
	assert(not sp._spawn_boss_group(["minotaur1"], boss_tier).is_empty())
	GameManager.game_time += 1000.0
	assert(sp.debug_current_tier() == 5 and sp.is_tier_held_by_boss(), "boss kademeyi tutuyor")
	assert(sp.debug_jump_to_tier(6) and sp.debug_current_tier() == 6, "atlama bossu kaldırıp geçer")
	_cleanup()


func test_free_skills_clear_cooldowns_and_refill_mana() -> void:
	_begin()
	var p: Node = _player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	for slot: String in ["skill", "skill2", "skill3"]:
		p.set(slot + "_state", "cooldown")
		p.set(slot + "_timer", 90.0)
	p.spirit_state = "cooldown"
	p.spirit_timer = 60.0
	p.item_shield_max = 100.0
	p.item_shield_hp = 10.0
	menu.call("_process", 0.016)
	assert(p.skill_state == "cooldown" and p.item_shield_hp == 10.0, "anahtar kapalıyken dokunmaz")
	GameManager.debug_free_skills = true
	menu.call("_process", 0.016)
	assert(p.skill_state == "ready" and p.skill2_state == "ready" and p.skill3_state == "ready")
	assert(p.spirit_timer <= 0.01 and p.item_shield_hp == 100.0)
	_cleanup()


func test_no_drops_switch_stops_creature_drops() -> void:
	_begin()
	var sp: Node = _spawner()
	var p: Node = _player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	for off: bool in [true, false]:
		menu.call("_set_no_drops", off)
		Enemy._drop_spawn_queue.clear()
		assert(sp.debug_spawn_creature("minotaur1", 5, 1, p.global_position) == 1, sp.debug_last_error)
		assert(sp.debug_kill_all() == 1)
		assert(Enemy._drop_spawn_queue.is_empty() == off, "kapalı=%s, sırada %d" % [str(off), Enemy._drop_spawn_queue.size()])
	_cleanup()


func test_weapon_button_gives_drops_and_replaces_the_last() -> void:
	_begin()
	_spawner()
	var p: Node = _player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	menu.call("open")
	while p.owned_weapon_nodes.size() > 0:
		p.remove_owned_weapon(0)
	GameManager.owned_weapons.clear()
	var keys: Callable = func() -> Array: return GameManager.owned_weapons.map(func(e: Dictionary) -> String: return str(e["key"]))
	for k: String in ["dagger", "yay", "topuz"]:
		menu.call("_toggle_weapon", k)
	assert(keys.call() == ["dagger", "yay", "topuz"] and p.owned_weapon_nodes.size() == 3)
	menu.call("_toggle_weapon", "mizrak")
	assert(keys.call() == ["dagger", "yay", "mizrak"] and p.owned_weapon_nodes.size() == 3, "doluyken son silahın yerine geçer")
	menu.call("_toggle_weapon", "yay")
	assert(keys.call() == ["dagger", "mizrak"] and p.owned_weapon_nodes.size() == 2, "tekrar tık bırakır")
	menu.call("_toggle_weapon", "dagger")
	menu.call("_toggle_weapon", "mizrak")
	assert(keys.call() == ["mizrak"], "son silah bırakılamaz")
	_cleanup()


func test_client_cannot_press_host_only_buttons() -> void:
	_begin()
	_spawner()
	_player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	menu.call("open")
	var hosts: Array = menu.get("_host_buttons")
	assert(hosts.size() > 50 and hosts.all(func(b: Button) -> bool: return not b.disabled))
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = false
	menu.call("_refresh")
	assert(hosts.all(func(b: Button) -> bool: return b.disabled))
	menu.call("_set_speed", 4.0)
	assert(Engine.time_scale == 1.0, "oyun hızı çok oyunculuda değişmez")
	NetworkManager.is_multiplayer_active = false
	menu.call("_set_speed", 2.0)
	assert(Engine.time_scale == 2.0)
	menu.free()
	assert(Engine.time_scale == 1.0, "menü gidince hız normale döner")
	_cleanup()


func test_f9_needs_unlocked_debug() -> void:
	_begin()
	_spawner()
	_player()
	var menu: Control = DebugMenuScript.new()
	_add(menu)
	var ev := InputEventAction.new()
	ev.action = "debug_menu"
	ev.pressed = true
	menu.call("_input", ev)
	assert(not menu.visible, "debug kapalıyken F9 açmaz")
	GameManager.debug_mode_unlocked = true
	menu.call("_input", ev)
	assert(menu.visible)
	menu.call("_input", ev)
	assert(not menu.visible)
	_cleanup()
