extends Node

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const MobileUI := preload("res://scripts/mobile_ui.gd")
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")
const SkullIconScript := preload("res://scripts/skull_icon.gd")
const SecurityGuardScript: GDScript = preload("res://scripts/security/security_guard.gd")
const ProtectedIntScript: GDScript = preload("res://scripts/security/protected_int.gd")

const BODY_BLOCK_SCALE := 0.36

const LIFESTEAL_EFFECTIVENESS := 0.33
const LIFESTEAL_HEAL := 1.0
const ATTACK_SPEED_CAP_PERCENT := 600.0
const ATTACK_SPEED_OVERFLOW_AP_PER_PERCENT := 0.5
const WEAPON_ATTACK_SPEED_MULT := 0.7

var game_time: float = 0.0
var is_game_over: bool = false

var victory_reached: bool = false
var run_surrendered: bool = false
var bosses_enabled: bool = false
var endless_boss_waves: bool = true


func endless_has_boss_waves() -> bool:
	return bosses_enabled or endless_boss_waves
var endless_active: bool = false
var endless_layer: int = 0
var castle_wave: int = 1
var castle_wave_ends_at: float = -1.0
var run_max_tier: int = 1
var run_kills: int = 0
var run_boss_kills: int = 0
var run_contract_applied: Dictionary = {}
var run_quest_applied: Dictionary = {}
var run_clock_origin: float = 0.0
var run_record_suppressed: bool = false
var run_shards_banked: int = 0
var run_victory_shards_given: bool = false
signal run_shards_gained(amount: int, reason: String)
var run_shards_earned: int = 0
var run_shard_marks: Dictionary = {"tier": 0, "layer": 0, "min": 0}

const KEYS_PER_VICTORY := 3
var run_keys: Dictionary = {}
var run_debug_used: bool = false
signal keys_granted(map_id: String, count: int)


func award_victory_keys(map_id: String) -> void:
	grant_victory_keys(str(MetaProgressScript.MAP_KEYS.get(map_id, "")), KEYS_PER_VICTORY)


func grant_victory_keys(map_id: String, n: int) -> void:
	if n <= 0 or not MetaProgressScript.KEY_MAPS.has(map_id) or debug_mode_unlocked or run_debug_used:
		return
	MetaProgressScript.grant_keys(map_id, n)
	run_keys[map_id] = int(run_keys.get(map_id, 0)) + n
	keys_granted.emit(map_id, n)


func run_elapsed() -> float:
	return maxf(0.0, game_time - run_clock_origin)


const EARLY_DAMAGE_START_MULT := 0.85
const EARLY_DAMAGE_RAMP_SEC := 180.0
var early_damage_softening: bool = false
var fast_early_tiers: bool = false


static func early_damage_mult_at(elapsed: float) -> float:
	return lerpf(EARLY_DAMAGE_START_MULT, 1.0, clampf(elapsed / EARLY_DAMAGE_RAMP_SEC, 0.0, 1.0))


func early_damage_mult() -> float:
	return early_damage_mult_at(run_elapsed()) if early_damage_softening else 1.0


var debug_mode_unlocked: bool = false:
	set(v):
		if v and not SecurityGuardScript.dev_allowed() and not content_unlock_mode:
			return
		_debug_via_content = v and not SecurityGuardScript.dev_allowed()
		debug_mode_unlocked = v
		MetaProgressScript.set_debug_open(v)
		if v:
			run_debug_used = true
var debug_immortal: bool = false
var debug_free_skills: bool = false
var debug_no_drops: bool = false


func _clear_debug_toggles() -> void:
	debug_immortal = false
	debug_free_skills = false
	debug_no_drops = false


var content_unlock_mode: bool = false:
	set(v):
		content_unlock_mode = v
		if not v and _debug_via_content:
			debug_mode_unlocked = false
			_clear_debug_toggles()
		MetaProgressScript.set_content_open(v)
		if v:
			run_debug_used = true


var _debug_via_content: bool = false


func debug_allowed() -> bool:
	return SecurityGuardScript.dev_allowed() or content_unlock_mode
var debug_enemy_spawns_enabled: bool = true

var test_map_forced_debug: bool = false


func enter_test_map() -> void:
	run_debug_used = true
	if SecurityGuardScript.dev_allowed() and not debug_mode_unlocked:
		debug_mode_unlocked = true
		test_map_forced_debug = debug_mode_unlocked


func leave_test_map() -> void:
	if test_map_forced_debug:
		test_map_forced_debug = false
		debug_mode_unlocked = false
		_clear_debug_toggles()


var selected_char_id: int = 1
var selected_character: int = 36

var selected_spiritual: String = ""
var selected_start_weapon: String = ""
var selected_map: String = "dort_kose"
var difficulty: int = DifficultyScript.DEFAULT:
	set(v):
		difficulty = DifficultyScript.clamp_id(v)
		SkullIconScript.hell = DifficultyScript.is_hell(difficulty)
var selected_pet: String = ""

var _gold_p = ProtectedIntScript.new("gold")
var gold: int:
	get:
		return _gold_p.get_value()
	set(v):
		_gold_p.set_value(v)

signal weapon_shards_changed(total: int)
var _wshards_p = ProtectedIntScript.new("weapon_shards")
var weapon_shards: int:
	get:
		return _wshards_p.get_value()
	set(v):
		_wshards_p.set_value(v)


func add_weapon_shards(amount: int) -> void:
	if amount == 0:
		return
	weapon_shards = maxi(0, weapon_shards + amount)
	weapon_shards_changed.emit(weapon_shards)


signal dungeon_resources_changed(res: String, total: int)
var dungeon_resources: Dictionary = {}


func get_dungeon_resource(res: String) -> int:
	return int(dungeon_resources.get(res, 0))


func add_dungeon_resource(res: String, amount: int) -> void:
	if amount == 0 or res == "":
		return
	dungeon_resources[res] = maxi(0, get_dungeon_resource(res) + amount)
	dungeon_resources_changed.emit(res, int(dungeon_resources[res]))
var spray_level: int = 0
var shield_standart_level: int = 0
var shield_enchant: String = ""
var shield_enchant_ups: Array = []
const MINI_SHOP_COOLDOWN := 180.0
var _mini_shop_cooldown_remaining: float = 0.0

const SHOP_ENABLED := false

func is_mini_shop_cooldown_ready() -> bool:
	if not SHOP_ENABLED:
		return false
	return _mini_shop_cooldown_remaining <= 0.0


func start_mini_shop_cooldown() -> void:
	_mini_shop_cooldown_remaining = MINI_SHOP_COOLDOWN

var owned_weapons: Array = []

func owns_weapon(key: String) -> bool:
	for w in owned_weapons:
		if str((w as Dictionary).get("key", "")) == key:
			return true
	return false


var owned_items: Array = []
var market_saved: Array = []
var market_banned: Array = []


var pending_chest_tiers: Array = []


func add_pending_chest(tier: int) -> void:
	pending_chest_tiers.append(tier)


func pop_pending_chest() -> int:
	if pending_chest_tiers.is_empty():
		return -1
	return pending_chest_tiers.pop_front()


func has_pending_chests() -> bool:
	return not pending_chest_tiers.is_empty() or pending_elite_chests > 0


var pending_elite_chests: int = 0


func add_pending_elite_chest() -> void:
	pending_elite_chests += 1


func pop_pending_elite_chest() -> bool:
	if pending_elite_chests <= 0:
		return false
	pending_elite_chests -= 1
	return true


var pending_chest_gold: Dictionary = {"normal": [], "elite": []}


func add_pending_chest_gold(elite: bool, amount: int) -> void:
	if amount > 0:
		(pending_chest_gold["elite" if elite else "normal"] as Array).append(amount)


func pop_pending_chest_gold(elite: bool) -> int:
	var q: Array = pending_chest_gold["elite" if elite else "normal"]
	return int(q.pop_front()) if not q.is_empty() else 0


var enchant_banish_left: int = 3
var enchant_banished: Array = []
var enchant_reaction_power: float = 0.0
var enchant_damage_percent: float = 0.0


const KEYBIND_SETTINGS_PATH := "user://keybind_settings.cfg"

const REBINDABLE_ACTIONS := [
	{"action": "move_up", "label": "Yukarı Hareket"},
	{"action": "move_down", "label": "Aşağı Hareket"},
	{"action": "move_left", "label": "Sola Hareket"},
	{"action": "move_right", "label": "Sağa Hareket"},
	{"action": "skill", "label": "Q Yeteneği"},
	{"action": "skill2", "label": "E Yeteneği"},
	{"action": "skill3", "label": "Ulti"},
	{"action": "skill4", "label": "Ruhani Yetenek"},
	{"action": "mana_shield", "label": "Mana Kalkanı"},
	{"action": "interact", "label": "Etkileşim / Eve Gir"},
	{"action": "inventory", "label": "Envanter"},
	{"action": "shop", "label": "Dükkan"},
	{"action": "hide_ui", "label": "Arayüzü Gizle"},
]

var _keybind_overrides: Dictionary = {}

var _joypad_overrides: Dictionary = {}

enum JoypadKind { BUTTON, AXIS }


func _ready() -> void:
	SecurityGuardScript.scan_install()
	preload("res://scripts/thin_frames.gd").install(get_tree())
	PhysicsInterp.setup_root(get_tree())
	MobileUI.apply(get_tree())
	_load_keybind_overrides()
	_setup_input_actions()
	var gamepad_ui: Node = load("res://scripts/gamepad_ui.gd").new()
	gamepad_ui.name = "GamepadUi"
	add_child(gamepad_ui)
	var touch_scroll: Node = load("res://scripts/touch_scroll.gd").new()
	touch_scroll.name = "TouchScroll"
	add_child(touch_scroll)
	var hitch_log: Node = load("res://scripts/hitch_log.gd").new()
	hitch_log.name = "HitchLog"
	add_child(hitch_log)


func _load_keybind_overrides() -> void:
	var config := ConfigFile.new()
	if config.load(KEYBIND_SETTINGS_PATH) != OK:
		return
	if config.has_section("keybinds"):
		for action_name in config.get_section_keys("keybinds"):
			_keybind_overrides[action_name] = int(config.get_value("keybinds", action_name))
	if config.has_section("keybinds_joypad"):
		for action_name in config.get_section_keys("keybinds_joypad"):
			_joypad_overrides[action_name] = config.get_value("keybinds_joypad", action_name)


func _erase_events_of_kind(action_name: String, want_key: bool) -> void:
	for event in InputMap.action_get_events(action_name):
		var is_key: bool = event is InputEventKey
		var is_joy: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
		if (want_key and is_key) or (not want_key and is_joy):
			InputMap.action_erase_event(action_name, event)


func _save_override(section: String, action_name: String, value) -> void:
	var config := ConfigFile.new()
	config.load(KEYBIND_SETTINGS_PATH)
	config.set_value(section, action_name, value)
	config.save(KEYBIND_SETTINGS_PATH)


func set_keybind_override(action_name: String, keycode: int) -> void:
	_keybind_overrides[action_name] = keycode
	_erase_events_of_kind(action_name, true)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)
	_save_override("keybinds", action_name, keycode)


func set_keybind_joypad_override(action_name: String, descriptor: Dictionary) -> void:
	_joypad_overrides[action_name] = descriptor
	_erase_events_of_kind(action_name, false)
	var ev: InputEvent = _make_joypad_event(descriptor)
	if ev:
		InputMap.action_add_event(action_name, ev)
	_save_override("keybinds_joypad", action_name, descriptor)


func get_keybind_keycode(action_name: String) -> int:
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey:
			return event.physical_keycode
	return KEY_NONE


func get_keybind_joypad_descriptor(action_name: String) -> Dictionary:
	for event in InputMap.action_get_events(action_name):
		if event is InputEventJoypadButton:
			return {"kind": JoypadKind.BUTTON, "button": event.button_index}
		if event is InputEventJoypadMotion:
			return {"kind": JoypadKind.AXIS, "axis": event.axis, "sign": signf(event.axis_value)}
	return {}


func _make_joypad_event(d: Dictionary) -> InputEvent:
	match int(d.get("kind", -1)):
		JoypadKind.BUTTON:
			var e := InputEventJoypadButton.new()
			e.button_index = int(d.get("button", -1)) as JoyButton
			e.device = -1
			return e
		JoypadKind.AXIS:
			var e2 := InputEventJoypadMotion.new()
			e2.axis = int(d.get("axis", -1)) as JoyAxis
			e2.axis_value = float(d.get("sign", 1.0))
			e2.device = -1
			return e2
	return null


func _setup_input_actions() -> void:
	_bind("move_left", KEY_A)
	_bind_joypad("move_left", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_X, "sign": -1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_LEFT},
	])
	_bind("move_right", KEY_D)
	_bind_joypad("move_right", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_X, "sign": 1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_RIGHT},
	])
	_bind("move_up", KEY_W)
	_bind_joypad("move_up", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_Y, "sign": -1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_UP},
	])
	_bind("move_down", KEY_S)
	_bind_joypad("move_down", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_Y, "sign": 1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_DOWN},
	])
	_bind("skill", KEY_Q)
	_bind_joypad("skill", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_Y}])
	_bind("skill2", KEY_E)
	_bind_joypad("skill2", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_X}])
	_bind("skill3", KEY_R)
	_bind_joypad("skill3", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_RIGHT_SHOULDER}])
	_bind("interact", KEY_SPACE)
	_bind_joypad("interact", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_LEFT_SHOULDER}])
	_bind("skill4", KEY_F)
	_bind_joypad("skill4", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_RIGHT_STICK}])
	_bind("mana_shield", KEY_TAB)
	_bind_joypad("mana_shield", [{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_TRIGGER_RIGHT, "sign": 1.0}])
	InputMap.action_set_deadzone("mana_shield", 0.6)
	_bind("debug_menu", KEY_F9)
	_bind("hide_ui", KEY_F3)
	_bind("chat", KEY_ENTER)
	_bind("inventory", KEY_I)
	_bind("shop", KEY_B)
	_bind_joypad("inventory", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_BACK}])
	_bind_joypad("ui_accept", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_A}])
	_bind_joypad("ui_cancel", [
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_B},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_START},
	])
	if not InputMap.has_action("pause_game"):
		InputMap.add_action("pause_game")
	var pause_key := InputEventKey.new()
	pause_key.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause_game", pause_key)
	_bind_joypad("pause_game", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_START}])
	_bind_joypad("party_stats", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_LEFT_STICK}])
	_bind_joypad("party_gift", [{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_TRIGGER_LEFT, "sign": 1.0}])
	InputMap.action_set_deadzone("party_gift", 0.6)


func _bind(action_name: String, keycode: Key) -> void:
	var effective_keycode: int = int(_keybind_overrides.get(action_name, keycode))
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey and event.physical_keycode == effective_keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = effective_keycode
	InputMap.action_add_event(action_name, ev)


func _bind_joypad(action_name: String, defaults: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var effective: Array = [_joypad_overrides[action_name]] if _joypad_overrides.has(action_name) else defaults
	for d in effective:
		var ev: InputEvent = _make_joypad_event(d)
		if ev == null:
			continue
		var already_present: bool = false
		for existing in InputMap.action_get_events(action_name):
			if existing is InputEventJoypadButton and ev is InputEventJoypadButton \
					and existing.button_index == ev.button_index:
				already_present = true
				break
			if existing is InputEventJoypadMotion and ev is InputEventJoypadMotion \
					and existing.axis == ev.axis and is_equal_approx(existing.axis_value, ev.axis_value):
				already_present = true
				break
		if not already_present:
			InputMap.action_add_event(action_name, ev)


func get_action_key_label(action_name: String) -> String:
	if MobileUI.enabled and action_name == "interact":
		return tr("ETKİLEŞİM")
	var code: int = get_keybind_keycode(action_name)
	if code == KEY_NONE:
		return "?"
	if code == KEY_SPACE:
		return tr("BOŞLUK")
	return OS.get_keycode_string(code as Key).to_upper()


func pad_hints_active() -> bool:
	var g: Node = get_node_or_null("GamepadUi")
	return g != null and bool(g.get("joypad_active"))


func get_action_hint_label(action_name: String) -> String:
	if pad_hints_active():
		var d: Dictionary = get_keybind_joypad_descriptor(action_name)
		if not d.is_empty():
			return joypad_short_label(d)
	return get_action_key_label(action_name)


static func joypad_short_label(d: Dictionary) -> String:
	if int(d.get("kind", -1)) == JoypadKind.BUTTON:
		match int(d.get("button", -1)):
			JOY_BUTTON_A: return "A"
			JOY_BUTTON_B: return "B"
			JOY_BUTTON_X: return "X"
			JOY_BUTTON_Y: return "Y"
			JOY_BUTTON_LEFT_SHOULDER: return "LB"
			JOY_BUTTON_RIGHT_SHOULDER: return "RB"
			JOY_BUTTON_LEFT_STICK: return "L3"
			JOY_BUTTON_RIGHT_STICK: return "R3"
			JOY_BUTTON_BACK: return "SELECT"
			JOY_BUTTON_START: return "START"
			JOY_BUTTON_DPAD_UP: return "D-YUK"
			JOY_BUTTON_DPAD_DOWN: return "D-AŞA"
			JOY_BUTTON_DPAD_LEFT: return "D-SOL"
			JOY_BUTTON_DPAD_RIGHT: return "D-SAĞ"
		return "B%d" % int(d.get("button", -1))
	var axis: int = int(d.get("axis", -1))
	if axis == JOY_AXIS_TRIGGER_LEFT:
		return "LT"
	if axis == JOY_AXIS_TRIGGER_RIGHT:
		return "RT"
	var side: String = "L" if axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_LEFT_Y else "R"
	var neg: bool = float(d.get("sign", 1.0)) < 0.0
	var horizontal: bool = axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_RIGHT_X
	return "%s-%s" % [side, ("SOL" if neg else "SAĞ") if horizontal else ("YUK" if neg else "AŞA")]


func shop_discount_fraction() -> float:
	var d: float = MetaUpgradesScript.bonus("discount")
	if selected_spiritual == SpiritualSkillsScript.PARA:
		d += SpiritualSkillsScript.PARA_SHOP_DISCOUNT
	return minf(d, MetaUpgradesScript.DISCOUNT_CAP)


func apply_shop_discount(cost: int) -> int:
	var d: float = shop_discount_fraction()
	if d <= 0.0 or cost <= 1:
		return cost
	return maxi(1, int(round(float(cost) * (1.0 - d))))


func spend_shop_gold(cost: int) -> void:
	gold -= cost
	var saved: float = para_discount_saved(cost)
	if saved > 0.0:
		BalanceLogScript.on_util("s:ruhani_para", "discount", saved)
		BalanceLogScript.on_util("s:ruhani_para", "profit", saved)


func para_discount_saved(paid: int) -> float:
	if selected_spiritual != SpiritualSkillsScript.PARA or paid <= 1:
		return 0.0
	var raw_sum: float = MetaUpgradesScript.bonus("discount") + SpiritualSkillsScript.PARA_SHOP_DISCOUNT
	var d: float = minf(raw_sum, MetaUpgradesScript.DISCOUNT_CAP)
	if d <= 0.0 or d >= 1.0:
		return 0.0
	var full: float = float(paid) / (1.0 - d)
	return (full - float(paid)) * SpiritualSkillsScript.PARA_SHOP_DISCOUNT / raw_sum


var merchant_zone_active: bool = false
var merchant_zone_pos: Vector2 = Vector2.ZERO
const MERCHANT_ZONE_RADIUS := 185.22

func is_position_in_merchant_zone(pos: Vector2) -> bool:
	return merchant_zone_active and merchant_zone_pos.distance_to(pos) <= MERCHANT_ZONE_RADIUS


func all_living_players_in_merchant_zone() -> bool:
	if not merchant_zone_active:
		return false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var found_any: bool = false
	var local_p: Node = tree.get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		found_any = true
		if not (local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()):
			return false
	if NetworkManager.is_multiplayer_active:
		for rp: Node in tree.get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true:
				continue
			found_any = true
			var rp_in_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_in_zone:
				return false
	return found_any


const PASSIVE_GOLD_INTERVAL := 3.85
const PASSIVE_GOLD_AMOUNT := 1
var passive_gold_total: int = 0
var _passive_gold_left: float = PASSIVE_GOLD_INTERVAL
var passive_gold_enabled: bool = true


func _process_passive_gold(delta: float) -> void:
	if not passive_gold_enabled:
		return
	_passive_gold_left -= delta
	if _passive_gold_left > 0.0:
		return
	_passive_gold_left = maxf(0.0, _passive_gold_left + PASSIVE_GOLD_INTERVAL)
	if get_tree().get_first_node_in_group("player") == null:
		return
	passive_gold_total += PASSIVE_GOLD_AMOUNT
	gold += PASSIVE_GOLD_AMOUNT


func _process(delta: float) -> void:
	if not is_game_over:
		if not all_living_players_in_merchant_zone() and not invasion_pending:
			game_time += delta
			_process_passive_gold(delta)
		if _mini_shop_cooldown_remaining > 0.0:
			_mini_shop_cooldown_remaining -= delta
	if not is_game_over:
		_process_revive_regen(delta)


var max_revives: int = 3
var free_rerolls_per_card: int = 0
var reroll_cost_mult: float = 1.0
var free_evo_rerolls_left: int = 0
var revives_remaining: int = 3

var peer_revives: Dictionary = {}

func get_peer_revives(peer_id: int) -> int:
	var local_id: int = multiplayer.get_unique_id() if multiplayer != null and multiplayer.has_multiplayer_peer() else 0
	var fallback: int = max_revives if peer_id == local_id or local_id == 0 else MetaUpgradesScript.BASE_REVIVES
	return int(peer_revives.get(peer_id, fallback))


signal revives_updated(remaining: int)

var heart_buy_pending: bool = false


func local_revives() -> int:
	if NetworkManager.is_multiplayer_active and multiplayer.has_multiplayer_peer():
		return get_peer_revives(multiplayer.get_unique_id())
	return revives_remaining


func local_revive_cap() -> int:
	return maxi(max_revives, local_revives())


func buy_revive_heart(cost: int) -> void:
	if heart_buy_pending or gold < cost or local_revives() >= local_revive_cap():
		return
	heart_buy_pending = true
	spend_shop_gold(cost)
	var granted: bool = await NetworkManager.try_buy_revive()
	heart_buy_pending = false
	if not granted:
		gold += cost
	revives_updated.emit(local_revives())

const SHIELD_REGEN_SPEED_MULT := 1.3
const REVIVE_REGEN_INTERVAL := 300.0
const REVIVE_REGEN_INTERVAL_ONE_HEART := 390.0
const REVIVE_REGEN_INTERVAL_TWO_PLUS := 480.0
const REVIVE_REGEN_SYNC_INTERVAL := 5.0
var _revive_regen_left: Dictionary = {}
var _revive_regen_sync_timer: float = 0.0
const REVIVE_REGEN_ASSIST_BONUS := 0.8
const REVIVE_REGEN_ASSIST_RANGE := 90.0
const REVIVE_REGEN_ASSIST_CHECK_INTERVAL := 0.25
var _revive_regen_assist: Dictionary = {}
var _revive_regen_rate: Dictionary = {}
var _revive_regen_rate_sent: Dictionary = {}
var _revive_assist_timer: float = 0.0
var _revive_item_rate: Dictionary = {}


func set_local_revive_item_rate(rate: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active and multiplayer.has_multiplayer_peer() else 0
	if not NetworkManager.is_multiplayer_active or NetworkManager.is_host:
		_revive_item_rate[local_id] = rate
		return
	NetworkManager.report_revive_item_rate.rpc_id(NetworkManager._host_peer_id(), rate)


static func revive_regen_rate(assist_count: int) -> float:
	return 1.0 + REVIVE_REGEN_ASSIST_BONUS * float(maxi(0, assist_count))


static func revive_regen_interval(hearts: int) -> float:
	if hearts <= 0:
		return REVIVE_REGEN_INTERVAL
	if hearts == 1:
		return REVIVE_REGEN_INTERVAL_ONE_HEART
	return REVIVE_REGEN_INTERVAL_TWO_PLUS


var _revive_peak: Dictionary = {}
var _revive_regen_hearts: Dictionary = {}


func _revive_cap_for(peer_id: int, hearts: int) -> int:
	var local_id: int = multiplayer.get_unique_id() if multiplayer != null and multiplayer.has_multiplayer_peer() else 0
	if peer_id == local_id or local_id == 0:
		return maxi(max_revives, hearts)
	var peak: int = maxi(int(_revive_peak.get(peer_id, 0)), hearts)
	_revive_peak[peer_id] = peak
	return maxi(MetaUpgradesScript.BASE_REVIVES, peak)


func _player_node_for_peer(peer_id: int) -> Node2D:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	if peer_id == my_id:
		return tree.get_first_node_in_group("player") as Node2D
	for rp: Node in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and int(rp.get("peer_id")) == peer_id:
			return rp as Node2D
	return null


func revive_assist_count(peer_id: int) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var corpse: Node2D = _player_node_for_peer(peer_id)
	if tree == null or corpse == null or not is_instance_valid(corpse):
		return 0
	if corpse.get("is_dead") != true and corpse.get("is_downed") != true:
		return 0
	var anchor: Vector2 = corpse.global_position
	if corpse.has_method("_revive_anchor_position"):
		anchor = corpse.call("_revive_anchor_position")
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var count: int = 0
	var candidates: Array = tree.get_nodes_in_group("remote_players").duplicate()
	if peer_id != my_id:
		candidates.append(tree.get_first_node_in_group("player"))
	for n in candidates:
		if n == null or not is_instance_valid(n) or n == corpse or not (n is Node2D):
			continue
		if n.get("is_dead") == true or n.get("is_downed") == true:
			continue
		if (n as Node2D).global_position.distance_to(anchor) <= REVIVE_REGEN_ASSIST_RANGE:
			count += 1
	return count


func _process_revive_regen(delta: float) -> void:
	if not NetworkManager.is_multiplayer_active:
		var hearts_sp: int = revives_remaining
		if hearts_sp >= max_revives:
			_revive_regen_left.erase(0)
			return
		var interval_sp: float = revive_regen_interval(hearts_sp)
		var left_sp: float = minf(float(_revive_regen_left.get(0, interval_sp)), interval_sp) - delta * float(_revive_item_rate.get(0, 1.0))
		if left_sp <= 0.0:
			revives_remaining = hearts_sp + 1
			if revives_remaining >= max_revives:
				_revive_regen_left.erase(0)
			else:
				_revive_regen_left[0] = revive_regen_interval(revives_remaining)
			revives_updated.emit(revives_remaining)
		else:
			_revive_regen_left[0] = left_sp
		return
	if not NetworkManager.is_host:
		for key in _revive_regen_left.keys():
			_revive_regen_left[key] = maxf(0.0, float(_revive_regen_left[key]) - delta * float(_revive_regen_rate.get(key, 1.0)))
		return
	_revive_regen_sync_timer -= delta
	var periodic_sync: bool = _revive_regen_sync_timer <= 0.0
	if periodic_sync:
		_revive_regen_sync_timer = REVIVE_REGEN_SYNC_INTERVAL
	_revive_assist_timer -= delta
	var recount_assist: bool = _revive_assist_timer <= 0.0
	if recount_assist:
		_revive_assist_timer = REVIVE_REGEN_ASSIST_CHECK_INTERVAL
	for peer_id in NetworkManager.lobby_players.keys():
		var hearts: int = get_peer_revives(peer_id)
		if hearts >= _revive_cap_for(int(peer_id), hearts):
			if _revive_regen_left.has(peer_id):
				_revive_regen_left.erase(peer_id)
				_revive_regen_assist.erase(peer_id)
				_revive_regen_rate.erase(peer_id)
				_revive_regen_rate_sent.erase(peer_id)
				_revive_regen_hearts.erase(peer_id)
				NetworkManager.sync_revive_regen.rpc(peer_id, -1.0)
			continue
		var interval: float = revive_regen_interval(hearts)
		var started: bool = not _revive_regen_left.has(peer_id)
		var hearts_changed: bool = not started and int(_revive_regen_hearts.get(peer_id, hearts)) != hearts
		_revive_regen_hearts[peer_id] = hearts
		if recount_assist or started:
			_revive_regen_assist[peer_id] = revive_assist_count(int(peer_id))
		var rate: float = revive_regen_rate(int(_revive_regen_assist.get(peer_id, 0))) * float(_revive_item_rate.get(peer_id, 1.0))
		_revive_regen_rate[peer_id] = rate
		var left: float = minf(float(_revive_regen_left.get(peer_id, interval)), interval) - delta * rate
		if left <= 0.0:
			_revive_regen_assist.erase(peer_id)
			_revive_regen_rate.erase(peer_id)
			_revive_regen_rate_sent.erase(peer_id)
			var new_hearts: int = hearts + 1
			peer_revives[peer_id] = new_hearts
			NetworkManager.sync_revive_consumed.rpc(peer_id, new_hearts)
			if new_hearts >= _revive_cap_for(int(peer_id), new_hearts):
				_revive_regen_left.erase(peer_id)
				_revive_regen_hearts.erase(peer_id)
				NetworkManager.sync_revive_regen.rpc(peer_id, -1.0)
			else:
				var next_interval: float = revive_regen_interval(new_hearts)
				_revive_regen_left[peer_id] = next_interval
				_revive_regen_hearts[peer_id] = new_hearts
				NetworkManager.sync_revive_regen.rpc(peer_id, next_interval, 1.0)
			continue
		_revive_regen_left[peer_id] = left
		var rate_changed: bool = absf(float(_revive_regen_rate_sent.get(peer_id, 1.0)) - rate) > 0.001
		if started or periodic_sync or rate_changed or hearts_changed:
			_revive_regen_rate_sent[peer_id] = rate
			NetworkManager.sync_revive_regen.rpc(peer_id, left, rate)


func apply_revive_regen_sync(peer_id: int, seconds_left: float, rate: float = 1.0) -> void:
	if seconds_left < 0.0:
		_revive_regen_left.erase(peer_id)
		_revive_regen_rate.erase(peer_id)
	else:
		_revive_regen_left[peer_id] = seconds_left
		_revive_regen_rate[peer_id] = maxf(rate, 0.0)


func get_local_revive_regen_left() -> float:
	var key: int = 0
	if NetworkManager.is_multiplayer_active:
		key = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return float(_revive_regen_left.get(key, -1.0))


func get_local_revive_regen_rate() -> float:
	var key: int = 0
	if NetworkManager.is_multiplayer_active:
		key = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return float(_revive_regen_rate.get(key, 1.0))


var team_level: int = 1
var team_xp: float = 0.0
const BASE_XP_NEEDED := 75.0
const MIN_XP_INCREMENT := 15.0
const XP_INCREMENT_GROWTH := 5.0
const MAX_XP_INCREMENT := 110.0
const RAMP_STEPS := 10
const XP_NEEDED_MULT := 0.9
const XP_LATE_FROM_LEVEL := 60
const XP_LATE_INCREMENT_GROWTH := 3.0
const EXP_GAIN_CAP := 1.0
var team_xp_needed: float = round(BASE_XP_NEEDED * XP_NEEDED_MULT)


func effective_exp_gain(raw: float) -> float:
	return clampf(raw, 0.0, EXP_GAIN_CAP)

func _xp_needed_for_level(level: int) -> float:
	var steps: int = maxi(level - 1, 0)
	var ramp_steps_done: int = mini(steps, RAMP_STEPS)
	var ramp_sum: float = ramp_steps_done * MIN_XP_INCREMENT \
			+ XP_INCREMENT_GROWTH * (ramp_steps_done * (ramp_steps_done - 1) / 2.0)
	var capped_steps: int = maxi(steps - RAMP_STEPS, 0)
	var capped_sum: float = capped_steps * MAX_XP_INCREMENT
	var late_n: int = maxi(level - XP_LATE_FROM_LEVEL, 0)
	var late_sum: float = XP_LATE_INCREMENT_GROWTH * float(late_n) * float(late_n + 1) / 2.0
	return round((BASE_XP_NEEDED + ramp_sum + capped_sum + late_sum) * XP_NEEDED_MULT)

const LEVEL_UP_GOLD_REWARD := 1

signal team_xp_changed(current: float, needed: float)
signal team_leveled_up(new_level: int)
signal enemy_died(death_pos: Vector2)
var defend_tree_active: bool = false
var defend_tree_ref: Node2D = null
var invasion_pending: bool = false
var story_active: bool = false
var story_outdoors: bool = false
var babaanne_target: Node2D = null
var babaanne_dead: bool = false
var bebek_kacirildi: bool = false

func add_team_xp(amount: float) -> void:
	if amount <= 0.0 or is_game_over:
		return
	team_xp += amount
	team_xp_changed.emit(team_xp, team_xp_needed)
	while team_xp >= team_xp_needed:
		_level_up_team()

func _level_up_team() -> void:
	team_level += 1
	team_xp -= team_xp_needed
	team_xp_needed = _xp_needed_for_level(team_level)
	gold += LEVEL_UP_GOLD_REWARD
	team_leveled_up.emit(team_level)
	team_xp_changed.emit(team_xp, team_xp_needed)

func set_team_xp_state(new_xp: float, new_needed: float, new_level: int) -> void:
	var old_level: int = team_level
	team_xp = new_xp
	team_xp_needed = new_needed
	team_level = new_level
	team_xp_changed.emit(team_xp, team_xp_needed)
	if new_level > old_level:
		for lvl in range(old_level + 1, new_level + 1):
			gold += LEVEL_UP_GOLD_REWARD
			team_leveled_up.emit(lvl)


const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const VisionOccludersScript := preload("res://scripts/vision_occluders.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
var _terrain_su_layer: TileMapLayer = null
var _terrain_ice_layer: TileMapLayer = null
var _terrain_ice_edge_layer: TileMapLayer = null
var _terrain_ev_layer: TileMapLayer = null
var _terrain_forest_layer: TileMapLayer = null
var _terrain_tree_layers: Array[TileMapLayer] = []
var _terrain_layers_searched: bool = false
var _map_world_rect: Rect2 = Rect2()
var _camera_world_rect: Rect2 = Rect2()
var _map_world_rect_searched: bool = false


func _find_terrain_layers() -> void:
	if _terrain_layers_searched:
		return
	_terrain_layers_searched = true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var harita: Node = tree.current_scene.get_node_or_null("Harita")
	if harita == null:
		return
	_terrain_su_layer = harita.get_node_or_null("Su/Su") as TileMapLayer
	_terrain_ice_layer = harita.get_node_or_null("Yer/Buz") as TileMapLayer
	_terrain_ice_edge_layer = harita.get_node_or_null("Yer/Zemin Çimen") as TileMapLayer
	_terrain_ev_layer = harita.get_node_or_null("ev/Ev") as TileMapLayer
	_terrain_forest_layer = harita.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	_terrain_tree_layers.clear()
	var tree_parent: Node = harita.get_node_or_null(TerrainCollisionScript.TREE_PARENT)
	if tree_parent != null:
		for child: Node in tree_parent.get_children():
			if child is TileMapLayer and (child as TileMapLayer).tile_set != null and String(child.name).begins_with(TerrainCollisionScript.TREE_PREFIX):
				_terrain_tree_layers.append(child as TileMapLayer)


const MapFrameScript := preload("res://scripts/map_frame.gd")
const MAP_PLAY_CELLS: Rect2i = MapFrameScript.PLAY_CELLS

func get_map_world_rect() -> Rect2:
	_compute_map_rects()
	return _map_world_rect


func get_camera_world_rect() -> Rect2:
	_compute_map_rects()
	return _camera_world_rect


func _compute_map_rects() -> void:
	if _map_world_rect_searched:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	var harita: Node = tree.current_scene.get_node_or_null("Harita")
	if harita == null:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	var total: Rect2 = Rect2()
	var total_play: Rect2 = Rect2()
	var found: bool = false
	var found_play: bool = false
	var stack: Array[Node] = [harita]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if not (n is TileMapLayer):
			continue
		var layer: TileMapLayer = n
		var used: Rect2i = layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var half: Vector2 = (Vector2(layer.tile_set.tile_size) if layer.tile_set != null else Vector2(16.0, 16.0)) * 0.5
		var r: Rect2 = _cells_world_rect(layer, used, half)
		total = r if not found else total.merge(r)
		found = true
		var used_play: Rect2i = used.intersection(MapFrameScript.play_cells_of(harita))
		if used_play.size != Vector2i.ZERO:
			var rp: Rect2 = _cells_world_rect(layer, used_play, half)
			total_play = rp if not found_play else total_play.merge(rp)
			found_play = true
	if not found:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	_camera_world_rect = total
	_map_world_rect = total_play if found_play else total
	_map_world_rect_searched = true


func _cells_world_rect(layer: TileMapLayer, cells: Rect2i, half: Vector2) -> Rect2:
	var top_left: Vector2 = layer.to_global(layer.map_to_local(cells.position) - half)
	var bottom_right: Vector2 = layer.to_global(layer.map_to_local(cells.position + cells.size - Vector2i.ONE) + half)
	return Rect2(top_left, Vector2.ZERO).expand(bottom_right)


const CORNER_AVOID_DURATION := 600.0
const CORNER_AVOID_FRACTION := 0.3

func is_spawn_blocked_by_early_corner(pos: Vector2) -> bool:
	if game_time >= CORNER_AVOID_DURATION:
		return false
	var rect: Rect2 = get_map_world_rect()
	if rect.size == Vector2.ZERO:
		return false
	var limit: float = minf(rect.size.x, rect.size.y) * CORNER_AVOID_FRACTION
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		if pos.distance_to(corner) < limit:
			return true
	return false


func get_forest_layer() -> TileMapLayer:
	_find_terrain_layers()
	return _terrain_forest_layer if is_instance_valid(_terrain_forest_layer) else null


func get_water_layer() -> TileMapLayer:
	_find_terrain_layers()
	return _terrain_su_layer if is_instance_valid(_terrain_su_layer) else null


func is_position_on_ice(world_pos: Vector2) -> bool:
	_find_terrain_layers()
	if not is_instance_valid(_terrain_ice_layer):
		return false
	var cell: Vector2i = _terrain_ice_layer.local_to_map(_terrain_ice_layer.to_local(world_pos))
	if _terrain_ice_layer.get_cell_source_id(cell) == -1:
		return false
	if is_instance_valid(_terrain_ice_edge_layer) and _terrain_ice_edge_layer.get_cell_source_id(cell) != -1:
		return false
	return true


func get_vision_tree_layers() -> Array[TileMapLayer]:
	_find_terrain_layers()
	var out: Array[TileMapLayer] = []
	if not VisionOccludersScript.TREES_BLOCK_VISION:
		return out
	for l: TileMapLayer in _terrain_tree_layers:
		if is_instance_valid(l):
			out.append(l)
	return out


func is_position_blocked_by_forest(world_pos: Vector2) -> bool:
	var forest: TileMapLayer = get_forest_layer()
	if forest == null:
		return false
	var cell: Vector2i = forest.local_to_map(forest.to_local(world_pos))
	return forest.get_cell_source_id(cell) != -1 or DungeonWorldScript.has_wall_cell(cell)


func is_position_blocked_by_walls(world_pos: Vector2) -> bool:
	var forest: TileMapLayer = get_forest_layer()
	if forest == null:
		return false
	if DungeonWorldScript.feet_rule_at(world_pos):
		var fc: Vector2i = forest.local_to_map(forest.to_local(world_pos + Vector2(0.0, DungeonWorldScript.FEET_SHIFT)))
		return forest.get_cell_source_id(fc) != -1 or DungeonWorldScript.has_wall_cell(fc) or DungeonWorldScript.is_move_blocked_cell(fc) \
				or TerrainCollisionScript.is_blocked(forest, world_pos)
	if is_position_blocked_by_forest(world_pos):
		return true
	return TerrainCollisionScript.is_blocked(forest, world_pos) or DungeonWorldScript.is_move_blocked_cell(forest.local_to_map(forest.to_local(world_pos)))


func is_position_blocked_by_terrain(world_pos: Vector2) -> bool:
	_find_terrain_layers()
	if is_instance_valid(_terrain_forest_layer) and TerrainCollisionScript.is_blocked(_terrain_forest_layer, world_pos):
		return true
	if is_instance_valid(_terrain_su_layer):
		var cell: Vector2i = _terrain_su_layer.local_to_map(_terrain_su_layer.to_local(world_pos))
		if _terrain_su_layer.get_cell_source_id(cell) != -1:
			return true
	if is_instance_valid(_terrain_ev_layer):
		var cell2: Vector2i = _terrain_ev_layer.local_to_map(_terrain_ev_layer.to_local(world_pos))
		if _terrain_ev_layer.get_cell_source_id(cell2) != -1:
			return true
	return is_position_blocked_by_forest(world_pos)


var _blocking_panels: Array = []

func register_blocking_panel(panel: Node) -> void:
	if not _blocking_panels.has(panel):
		_blocking_panels.append(panel)


func unregister_blocking_panel(panel: Node) -> void:
	_blocking_panels.erase(panel)


var _ui_cancel_consumed_frame: int = -100


func mark_ui_cancel_consumed() -> void:
	_ui_cancel_consumed_frame = Engine.get_process_frames()


func was_ui_cancel_consumed() -> bool:
	return Engine.get_process_frames() - _ui_cancel_consumed_frame <= 1


const INTERACT_HOLD_MSEC := 1000
var _interact_busy_until: int = 0


func hold_interact() -> void:
	_interact_busy_until = Time.get_ticks_msec() + INTERACT_HOLD_MSEC


func is_interact_busy() -> bool:
	if Time.get_ticks_msec() < _interact_busy_until:
		return true
	for n: Node in get_tree().get_nodes_in_group(&"interact_prompt"):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


func is_any_blocking_panel_open() -> bool:
	for i in range(_blocking_panels.size() - 1, -1, -1):
		if not is_instance_valid(_blocking_panels[i]):
			_blocking_panels.remove_at(i)
	for panel in _blocking_panels:
		if panel.visible:
			return true
	return false


func capture_run_state() -> Dictionary:
	return {
		"gold": gold, "weapon_shards": weapon_shards, "spray_level": spray_level, "shield_standart_level": shield_standart_level,
		"dungeon_resources": dungeon_resources.duplicate(),
		"shield_enchant": shield_enchant, "shield_enchant_ups": shield_enchant_ups.duplicate(true),
		"owned_weapons": owned_weapons.duplicate(true), "owned_items": owned_items.duplicate(true),
		"enchant_banish_left": enchant_banish_left, "enchant_banished": enchant_banished.duplicate(true),
		"enchant_reaction_power": enchant_reaction_power, "enchant_damage_percent": enchant_damage_percent,
		"run_kills": run_kills,
		"free_evo_rerolls_left": free_evo_rerolls_left,
	}


func restore_run_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	gold = int(state.get("gold", gold))
	weapon_shards = int(state.get("weapon_shards", weapon_shards))
	dungeon_resources = (state.get("dungeon_resources", dungeon_resources) as Dictionary).duplicate()
	spray_level = int(state.get("spray_level", spray_level))
	shield_standart_level = int(state.get("shield_standart_level", shield_standart_level))
	shield_enchant = str(state.get("shield_enchant", shield_enchant))
	shield_enchant_ups = (state.get("shield_enchant_ups", []) as Array).duplicate(true)
	owned_weapons = (state.get("owned_weapons", []) as Array).duplicate(true)
	owned_items = (state.get("owned_items", []) as Array).duplicate(true)
	enchant_banish_left = int(state.get("enchant_banish_left", enchant_banish_left))
	enchant_banished = (state.get("enchant_banished", []) as Array).duplicate(true)
	enchant_reaction_power = float(state.get("enchant_reaction_power", enchant_reaction_power))
	enchant_damage_percent = float(state.get("enchant_damage_percent", enchant_damage_percent))
	run_kills = int(state.get("run_kills", run_kills))
	free_evo_rerolls_left = int(state.get("free_evo_rerolls_left", free_evo_rerolls_left))


signal run_about_to_reset


var run_character_serial: int = 0


signal run_character_committing


func preview_character(char_id: int) -> void:
	selected_char_id = char_id
	selected_character = int(Characters.get_def(char_id).get("skill", 1))


func set_run_character(char_id: int) -> void:
	run_character_committing.emit()
	run_character_serial += 1
	selected_char_id = char_id
	MetaUpgradesScript.set_view_char(0)
	selected_character = int(Characters.get_def(char_id).get("skill", 1))
	_apply_character_start_rights()
	revives_updated.emit(revives_remaining)


func _apply_character_start_rights() -> void:
	max_revives = MetaUpgradesScript.BASE_REVIVES + int(MetaUpgradesScript.bonus("revive"))
	free_rerolls_per_card = int(MetaUpgradesScript.bonus("free_reroll")) \
			+ int(MetaUpgradesScript.fx_if("kumarbaz", "rerolls"))
	reroll_cost_mult = MetaUpgradesScript.fx_value("kumarbaz", "cost") if MetaUpgradesScript.has_fx("kumarbaz") else 1.0
	free_evo_rerolls_left = MetaUpgradesScript.BASE_FREE_EVO_REROLLS
	revives_remaining = max_revives


signal scene_leaving


func change_scene_file(path: String) -> Error:
	scene_leaving.emit()
	return get_tree().change_scene_to_file(path)


func invalidate_map_caches() -> void:
	_terrain_su_layer = null
	_terrain_ice_layer = null
	_terrain_ice_edge_layer = null
	_terrain_ev_layer = null
	_terrain_forest_layer = null
	_terrain_tree_layers.clear()
	_terrain_layers_searched = false
	_map_world_rect = Rect2()
	_map_world_rect_searched = false


func reset() -> void:
	run_about_to_reset.emit()
	_blocking_panels.clear()
	_terrain_su_layer = null
	_terrain_ice_layer = null
	_terrain_ice_edge_layer = null
	_terrain_ev_layer = null
	_terrain_forest_layer = null
	_terrain_tree_layers.clear()
	_terrain_layers_searched = false
	TerrainCollisionScript.reset()
	DungeonWorldScript.reset()
	preload("res://scripts/kill_gold.gd").reset_pool()
	_map_world_rect = Rect2()
	_map_world_rect_searched = false
	game_time = 0.0
	_passive_gold_left = PASSIVE_GOLD_INTERVAL
	invasion_pending = false
	story_active = false
	story_outdoors = false
	babaanne_target = null
	babaanne_dead = false
	bebek_kacirildi = false
	is_game_over = false
	run_surrendered = false
	victory_reached = false
	endless_active = false
	endless_layer = 0
	castle_wave = 1
	castle_wave_ends_at = -1.0
	run_max_tier = 1
	run_kills = 0
	run_boss_kills = 0
	run_contract_applied = {}
	run_quest_applied = {}
	run_shards_banked = 0
	run_victory_shards_given = false
	run_shards_earned = 0
	run_shard_marks = {"tier": 0, "layer": 0, "min": 0}
	run_keys.clear()
	leave_test_map()
	run_debug_used = debug_mode_unlocked or content_unlock_mode
	run_clock_origin = 0.0
	merchant_zone_active = false
	merchant_zone_pos = Vector2.ZERO
	_mini_shop_cooldown_remaining = 0.0
	team_level = 1
	team_xp = 0.0
	team_xp_needed = _xp_needed_for_level(1)
	team_xp_changed.emit(team_xp, team_xp_needed)
	_apply_character_start_rights()
	peer_revives.clear()
	_revive_regen_left.clear()
	heart_buy_pending = false
	_revive_regen_assist.clear()
	_revive_regen_rate.clear()
	_revive_regen_rate_sent.clear()
	_revive_regen_hearts.clear()
	_revive_peak.clear()
	_revive_item_rate.clear()
	_revive_assist_timer = 0.0
	_revive_regen_sync_timer = 0.0
	revives_updated.emit(revives_remaining)
	gold = 0
	weapon_shards = 0
	dungeon_resources = {}
	spray_level = 0
	shield_standart_level = 0
	shield_enchant = ""
	shield_enchant_ups = []
	owned_weapons = []
	owned_items = []
	market_saved = []
	market_banned = []
	pending_chest_tiers = []
	pending_elite_chests = 0
	pending_chest_gold = {"normal": [], "elite": []}
	enchant_banish_left = 3
	enchant_banished = []
	enchant_reaction_power = 0.0
	enchant_damage_percent = 0.0
