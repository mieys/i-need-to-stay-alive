extends Control
class_name DebugMenu


const DK := preload("res://scripts/menu_dark_kit.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const PerfProbeScript := preload("res://scripts/perf_probe.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const BossBarArtScript := preload("res://scripts/boss_bar_art.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const WeaponShardDropScript := preload("res://scripts/weapon_shard_drop.gd")

const FS := 32
const PANEL_W := 648.0
const EDGE := 18.0
const ROW_H := 48.0
const GAP := 6
const ICON := 69.0
const ICON_ART := 64.0
const SCROLL_PAD := 12
const ICON_COLUMNS := 8
const REFRESH_FRAMES := 12
const COOLDOWN_SKIP := 100000.0
const TABS := ["Oyuncu", "Yaratık", "Eşya", "Dünya"]
const LEVEL_STEPS := [1, 5, 10]
const GOLD_STEPS := [100, 1000]
const SHARD_STEPS := [10, 50]
const SPEEDS := [0.25, 0.5, 1.0, 2.0, 4.0]
const AUTO_TIER := 0
const TIER_PRESETS := [AUTO_TIER, 1, 3, 5, 7, 10, 15]
const COUNT_PRESETS := [1, 5, 10, 25, 50]
const ATMO_TIME_PRESETS := [["Sabah", 20.0], ["Öğle", 150.0], ["İkindi", 290.0], ["Gün batımı", 350.0], ["Gece", 450.0], ["Gün doğumu", 560.0]]
const ATMO_WEATHERS := ["Açık", "Rüzgarlı", "Yağmurlu", "Sağanak"]
const ATMO_FAST_TIME_SCALE := 20.0
const SHAKES := [["Hafif", 0.3], ["Orta", 0.6], ["Güçlü", 1.0]]

var _built: bool = false
var _panel: PanelContainer = null
var _pages: Array[ScrollContainer] = []
var _tab_buttons: Array[Button] = []
var _status_label: Label = null
var _host_buttons: Array[Button] = []

var _level_label: Label = null
var _gold_label: Label = null
var _shard_label: Label = null
var _atmosphere_label: Label = null
var _enemy_label: Label = null
var _toggles: Array[Dictionary] = []
var _auto_cards: bool = false
var _run_tier_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}

var _tier: int = AUTO_TIER
var _count: int = 1
var _tier_buttons: Dictionary = {}
var _count_buttons: Dictionary = {}
var _creature_buttons: Dictionary = {}
var _boss_buttons: Dictionary = {}
var _weapon_buttons: Dictionary = {}
var _item_buttons: Dictionary = {}
var _mission_buttons: Dictionary = {}


func _ready() -> void:
	add_to_group(&"gamepad_modal")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _input(event: InputEvent) -> void:
	if not GameManager.debug_mode_unlocked:
		return
	if event.is_action_pressed("debug_menu"):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		GameManager.mark_ui_cancel_consumed()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if GameManager.debug_free_skills:
		_refill_skills()
	if not visible:
		return
	_layout()
	if Engine.get_process_frames() % REFRESH_FRAMES == 0:
		_refresh()


func _layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var want := Vector2(minf(PANEL_W, vp.x - EDGE * 2.0), vp.y - EDGE * 2.0)
	_panel.custom_minimum_size = want
	_panel.size = want
	_panel.position = Vector2(EDGE, EDGE)


func open() -> void:
	if not _built:
		_build()
	visible = true
	if get_parent():
		get_parent().move_child(self, -1)
	_layout()
	_refresh()


func close() -> void:
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _build() -> void:
	_built = true
	_panel = DK.box(DK.C_PANEL, DK.C_LINE_HI, 18.0)
	_panel.theme = DK.theme()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var root := DK.v(12)
	_panel.add_child(root)

	var head := DK.h(12)
	root.add_child(head)
	head.add_child(DK.lbl("DEBUG", DK.FS_TITLE, DK.C_ACCENT))
	head.add_child(DK.sp(0.0, 0.0, true))
	head.add_child(DK.lbl("F9 aç / kapat", FS, DK.C_DIM))
	head.add_child(_btn("X", close, "ghost", 54.0))

	var tabs := DK.h(GAP)
	root.add_child(tabs)
	for i in range(TABS.size()):
		var tb := _btn(TABS[i], _show_page.bind(i), "tile")
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tb)
		_tab_buttons.append(tb)

	for i in range(TABS.size()):
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(scroll)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_right", SCROLL_PAD)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(pad)
		var page := DK.v(GAP)
		pad.add_child(page)
		_pages.append(scroll)
		match i:
			0: _build_player_page(page)
			1: _build_creature_page(page)
			2: _build_item_page(page)
			3: _build_world_page(page)

	root.add_child(DK.hline())
	_status_label = DK.lbl("Tıkla, anında uygulanır.", FS, DK.C_DIM)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_status_label.custom_minimum_size = Vector2(0, 66)
	root.add_child(_status_label)

	UISound.connect_all_buttons(self)
	_show_page(0)


func _btn(text: String, action: Callable, kind: String = "ghost", w: float = 0.0, host_only: bool = false) -> Button:
	var b: Button = DK.btn(text, kind, FS, ROW_H, w)
	b.pressed.connect(func() -> void:
		action.call()
		if not _joypad():
			b.release_focus()
		if visible:
			_refresh())
	if host_only:
		_host_buttons.append(b)
	return b


func _joypad() -> bool:
	var g: Node = GameManager.get_node_or_null("GamepadUi")
	return g != null and bool(g.get("joypad_active"))


func _section(page: Control, text: String) -> Label:
	if page.get_child_count() > 0:
		page.add_child(DK.sp(0.0, 12.0))
	var row := DK.h(12)
	page.add_child(row)
	row.add_child(DK.lbl(text, FS, DK.C_ACCENT))
	row.add_child(DK.sp(0.0, 0.0, true))
	var value: Label = DK.lbl("", FS, DK.C_DIM)
	row.add_child(value)
	return value


func _row(page: Control, text: String) -> Array:
	var row := DK.h(GAP)
	page.add_child(row)
	var name_label: Label = DK.lbl(text, FS)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	return [row, name_label]


func _grid(page: Control, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", GAP)
	g.add_theme_constant_override("v_separation", GAP)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(g)
	return g


func _grid_btn(grid: GridContainer, text: String, action: Callable, host_only: bool = false, kind: String = "ghost") -> Button:
	var b := _btn(text, action, kind, 0.0, host_only)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	grid.add_child(b)
	return b


func _toggle_row(page: Control, text: String, getter: Callable, setter: Callable, host_only: bool = false) -> Button:
	var row: Array = _row(page, text)
	var b := _btn("", func() -> void: setter.call(not bool(getter.call())), "tile", 132.0, host_only)
	(row[0] as Control).add_child(b)
	_toggles.append({"button": b, "get": getter})
	return b


func _mark(buttons: Dictionary, selected: Variant) -> void:
	for k in buttons:
		_paint(buttons[k], k == selected)


func _paint(b: Button, on: bool) -> void:
	if b.has_meta(&"on") and b.get_meta(&"on") == on:
		return
	b.set_meta(&"on", on)
	DK.style_button(b, "tile_on" if on else "tile")


func _set_status(text: String, good: bool = true) -> void:
	if _status_label:
		_status_label.text = text
		_status_label.add_theme_color_override("font_color", DK.C_GOOD if good else DK.C_BAD)


func _announce(text: String) -> void:
	NetworkManager.announce_debug_action(text)


func _is_client() -> bool:
	return NetworkManager.is_multiplayer_active and not NetworkManager.is_host


func _show_page(idx: int) -> void:
	for i in range(_pages.size()):
		_pages[i].visible = i == idx
		_paint(_tab_buttons[i], i == idx)


func _refresh() -> void:
	var client: bool = _is_client()
	for b: Button in _host_buttons:
		b.disabled = client
		b.modulate.a = 0.45 if client else 1.0
	_level_label.text = "Level %d" % GameManager.team_level
	_gold_label.text = "Altın %d" % GameManager.gold
	_shard_label.text = "Parçacık %d" % GameManager.weapon_shards
	for t: Dictionary in _toggles:
		var on: bool = bool((t["get"] as Callable).call())
		(t["button"] as Button).text = "AÇIK" if on else "KAPALI"
		_paint(t["button"], on)
	_refresh_run_tier(client)
	for s: float in _speed_buttons:
		_paint(_speed_buttons[s], is_equal_approx(s, Engine.time_scale))
		(_speed_buttons[s] as Button).disabled = NetworkManager.is_multiplayer_active
		(_speed_buttons[s] as Button).modulate.a = 0.45 if NetworkManager.is_multiplayer_active else 1.0
	_enemy_label.text = "sahada %d" % get_tree().get_nodes_in_group("enemies").size()
	var owned: Array = GameManager.owned_weapons.map(func(e: Dictionary) -> String: return str(e.get("key", "")))
	for k: String in _weapon_buttons:
		_paint(_weapon_buttons[k], owned.has(k))
	var wem: Node = _find_world_event_manager()
	for kind_name: String in _mission_buttons:
		_paint(_mission_buttons[kind_name], wem != null and bool(wem.call("debug_is_mission_running", kind_name)))
	var atmo: Node = _find_atmosphere()
	_atmosphere_label.text = String(atmo.call("debug_describe")) if atmo else "burada hava yok"


func _refresh_run_tier(client: bool) -> void:
	var spawner: Node = _find_enemy_spawner()
	var now: int = int(spawner.call("debug_current_tier")) if spawner else 0
	for t: int in _run_tier_buttons:
		var b: Button = _run_tier_buttons[t]
		_paint(b, t == now)
		b.disabled = client or now <= 0 or t <= now
		b.modulate.a = 0.45 if b.disabled and t != now else 1.0


func _find_enemy_spawner() -> Node:
	var scene: Node = get_tree().current_scene
	return scene.get_node_or_null("EnemySpawner") if scene else null


func _find_world_event_manager() -> Node:
	var scene: Node = get_tree().current_scene
	return scene.get_node_or_null("WorldEventManager") if scene else null


func _find_atmosphere() -> Node:
	return get_tree().get_first_node_in_group("atmosphere")


func _local_player() -> Node2D:
	return get_tree().get_first_node_in_group("player")


func _main_with(method: String) -> Node:
	var scene: Node = get_tree().current_scene
	return scene if scene and scene.has_method(method) else null


func _build_player_page(page: VBoxContainer) -> void:
	var level_row: Array = _row(page, "Level")
	_level_label = level_row[1]
	for n: int in LEVEL_STEPS:
		(level_row[0] as Control).add_child(_btn("+%d" % n, _add_levels.bind(n), "primary", 84.0, true))
	var gold_row: Array = _row(page, "Altın")
	_gold_label = gold_row[1]
	for n: int in GOLD_STEPS:
		(gold_row[0] as Control).add_child(_btn("+%d" % n, _add_gold.bind(n), "ghost", 114.0))
	var shard_row: Array = _row(page, "Parçacık")
	_shard_label = shard_row[1]
	for n: int in SHARD_STEPS:
		(shard_row[0] as Control).add_child(_btn("+%d" % n, _add_shards.bind(n), "ghost", 114.0))
	var heal_row: Array = _row(page, "Can ve mana")
	(heal_row[0] as Control).add_child(_btn("Doldur", _full_heal, "ghost", 234.0))

	_section(page, "ANAHTARLAR")
	_toggle_row(page, "Ölümsüzlük", func() -> bool: return GameManager.debug_immortal, _set_immortal)
	_toggle_row(page, "Bekleme ve mana yok", func() -> bool: return GameManager.debug_free_skills, _set_free_skills)
	_toggle_row(page, "Level kartını kendisi seçsin", func() -> bool: return _auto_cards, func(v: bool) -> void: _auto_cards = v)

	_section(page, "KADEMEYE ATLA")
	var tiers := _grid(page, 10)
	for t in range(1, 11):
		_run_tier_buttons[t] = _grid_btn(tiers, str(t), _jump_to_tier.bind(t), false, "tile")

	_section(page, "OYUN HIZI").text = "yalnız tek oyunculu"
	var speeds := _grid(page, SPEEDS.size())
	for s: float in SPEEDS:
		_speed_buttons[s] = _grid_btn(speeds, _speed_text(s), _set_speed.bind(s), false, "tile")


func _add_levels(n: int) -> void:
	var main: Node = _main_with("debug_add_levels")
	var got: int = int(main.call("debug_add_levels", n, _auto_cards)) if main else 0
	if got <= 0:
		_set_status("Level atlanamadı.", false)
		return
	_set_status("+%d level, şimdi %d." % [got, GameManager.team_level])
	_announce("%d level atlattı (Level %d)" % [got, GameManager.team_level])


func _add_gold(n: int) -> void:
	GameManager.gold += n
	_set_status("+%d altın." % n)
	_announce("kendine %d altın verdi" % n)


func _add_shards(n: int) -> void:
	GameManager.add_weapon_shards(n)
	NetworkManager.show_weapon_shard_text(n)
	_set_status("+%d silah parçacığı." % n)
	_announce("kendine %d silah parçacığı verdi" % n)


func _full_heal() -> void:
	var main: Node = _main_with("debug_full_heal")
	var ok: bool = main != null and bool(main.call("debug_full_heal"))
	_set_status("Can ve mana doldu." if ok else "Oyun bitmiş, doldurulamaz.", ok)
	if ok:
		_announce("canını ve manasını doldurdu")


func _set_immortal(v: bool) -> void:
	GameManager.debug_immortal = v
	_set_status("Ölümsüzlük %s." % ("açık" if v else "kapalı"))
	_announce("ÖLÜMSÜZLÜĞÜ %s" % ("AÇTI" if v else "KAPATTI"))


func _set_free_skills(v: bool) -> void:
	GameManager.debug_free_skills = v
	_set_status("Yetenekler beklemesiz ve bedava." if v else "Yetenek bekleme ve mana bedeli normal.")
	_announce("yetenek beklemesini %s" % ("KAPATTI" if v else "AÇTI"))


func _refill_skills() -> void:
	var p: Node2D = _local_player()
	if p == null or not p.has_method("_process_cooldowns_while_down") or p.get("is_dead") == true:
		return
	p.call("_process_cooldowns_while_down", COOLDOWN_SKIP)
	if p.get("spirit_state") == "cooldown":
		p.set("spirit_timer", minf(float(p.get("spirit_timer")), 0.01))
	if float(p.get("item_shield_hp")) < float(p.get("item_shield_max")):
		p.set("item_shield_hp", p.get("item_shield_max"))
		p.emit_signal("item_shield_changed", p.get("item_shield_hp"), p.get("item_shield_max"))


func _jump_to_tier(t: int) -> void:
	var spawner: Node = _find_enemy_spawner()
	if spawner == null:
		return
	var ok: bool = bool(spawner.call("debug_jump_to_tier", t))
	_set_status("Saha temizlendi, Kademe %d başladı." % t if ok else str(spawner.get("debug_last_error")), ok)
	if ok:
		_announce("Kademe %d'e atladı" % t)


func _set_speed(s: float) -> void:
	if NetworkManager.is_multiplayer_active:
		_set_status("Oyun hızı yalnız tek oyunculuda değişir.", false)
		return
	Engine.time_scale = s
	_set_status("Oyun hızı %s." % _speed_text(s))


static func _speed_text(s: float) -> String:
	return str(s).trim_suffix(".0") + "x"


func _build_creature_page(page: VBoxContainer) -> void:
	var tier_row: Array = _row(page, "Kademe")
	for t: int in TIER_PRESETS:
		var tb := _btn("Oto" if t == AUTO_TIER else str(t), _set_tier.bind(t), "tile", 60.0)
		(tier_row[0] as Control).add_child(tb)
		_tier_buttons[t] = tb
	var count_row: Array = _row(page, "Adet")
	for n: int in COUNT_PRESETS:
		var cb := _btn(str(n), _set_count.bind(n), "tile", 60.0)
		(count_row[0] as Control).add_child(cb)
		_count_buttons[n] = cb
	_set_tier(AUTO_TIER)
	_set_count(1)

	var spawner: Node = _find_enemy_spawner()
	var ids: Array = spawner.call("get_debug_creature_ids") if spawner else []
	var boss_ids: Array = spawner.call("debug_boss_ids") if spawner else []
	var families: Dictionary = {}
	for id in ids:
		if not boss_ids.has(id):
			var fam: String = String(id).rstrip("0123456789")
			families[fam] = families.get(fam, []) + [String(id)]

	_enemy_label = _section(page, "SAHA")
	if MapProfilesScript.is_test_map():
		page.add_child(DK.lbl("Test haritası: yaratık yalnız buradan doğar.", FS, DK.C_DIM))
	else:
		_toggle_row(page, "Yaratıklar kendiliğinden doğsun", func() -> bool: return GameManager.debug_enemy_spawns_enabled, _set_spawns, true)
	_toggle_row(page, "Ölünce bir şey düşmesin", func() -> bool: return GameManager.debug_no_drops, _set_no_drops, true)
	var field := _grid(page, 2)
	_grid_btn(field, "Öldür (ödüllü)", _kill_all, true)
	_grid_btn(field, "Temizle (ödülsüz)", _clear_all, true)

	_section(page, "BOSS DOĞUR").text = "Oto = oyundaki kademesi"
	var boss_grid := _grid(page, 2)
	var trio: Array = _trio_ids()
	var bosses: Array = boss_ids.filter(func(id: String) -> bool: return ids.has(id) and (not trio.has(id) or id == String(trio[0])))
	bosses.sort_custom(func(a: String, b: String) -> bool: return _before(_boss_label(a), _boss_label(b)))
	for id: String in bosses:
		var bb := _grid_btn(boss_grid, _boss_label(id), _spawn.bind(id), true)
		_boss_buttons[id] = bb
		_creature_buttons[id] = bb

	_section(page, "YARATIK DOĞUR")
	var grid := _grid(page, 2)
	grid.add_theme_constant_override("h_separation", 24)
	var names: Array = families.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _before(_family_name(a), _family_name(b)))
	var wide: Array = names.filter(func(f: String) -> bool: return (families[f] as Array).size() > 3)
	for fam: String in names:
		if not wide.has(fam):
			_family_row(grid, fam, families[fam])
	for fam: String in wide:
		_family_row(page, fam, families[fam])


func _family_row(parent: Control, fam: String, members: Array) -> void:
	var row: Array = _row(parent, _family_name(fam))
	var box: HBoxContainer = row[0]
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(row[1] as Label).clip_text = true
	for id: String in members:
		var b := _btn(id.trim_prefix(fam), _spawn.bind(id), "ghost", 45.0, true)
		box.add_child(b)
		_creature_buttons[id] = b


const SHORT_NAMES := {"slime": "Slime", "lich": "Lich", "kertenkele": "Kertenkele"}


static func _family_name(id: String) -> String:
	var fam: String = id.rstrip("0123456789")
	if SHORT_NAMES.has(fam):
		return SHORT_NAMES[fam]
	var words: Array = Array(BossBarArtScript.display_name(fam).split(" ")).map(func(w: String) -> String:
		return w.left(1) + w.substr(1).replace("I", "ı").replace("İ", "i").to_lower())
	return " ".join(words)


const SORT_LETTERS := {"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u"}


static func _before(a: String, b: String) -> bool:
	return _sort_key(a) < _sort_key(b)


static func _sort_key(text: String) -> String:
	var out: String = text.replace("İ", "i").to_lower()
	for letter: String in SORT_LETTERS:
		out = out.replace(letter, SORT_LETTERS[letter])
	return out


func _boss_label(id: String) -> String:
	return _family_name(id) if not _trio_ids().has(id) else "Üç Kardeş"


func _creature_label(id: String) -> String:
	if _boss_buttons.has(id):
		return _boss_label(id)
	var fam: String = id.rstrip("0123456789")
	return "%s %s" % [_family_name(fam), id.trim_prefix(fam)]


func _trio_ids() -> Array:
	var spawner: Node = _find_enemy_spawner()
	return spawner.call("debug_trio_ids") if spawner else []


func _set_tier(v: int) -> void:
	_tier = v
	_mark(_tier_buttons, v)


func _set_count(v: int) -> void:
	_count = v
	_mark(_count_buttons, v)


func _spawn_tier_for(id: String) -> int:
	if _tier != AUTO_TIER:
		return _tier
	var spawner: Node = _find_enemy_spawner()
	if _boss_buttons.has(id):
		return int(spawner.call("debug_boss_tier", id))
	return maxi(1, int(spawner.call("debug_current_tier")))


func _spawn(id: String) -> void:
	var spawner: Node = _find_enemy_spawner()
	var player: Node2D = _local_player()
	if spawner == null or player == null:
		return
	var tier: int = _spawn_tier_for(id)
	var want: int = 1 if _boss_buttons.has(id) else _count
	var got: int = int(spawner.call("debug_spawn_creature", id, tier, want, player.global_position))
	var err: String = str(spawner.get("debug_last_error"))
	if got <= 0 or err != "":
		_set_status(err if err != "" else "Doğmadı.", false)
	else:
		_set_status("%d x %s doğdu (Kademe %d)." % [got, _creature_label(id), tier])
	if got > 0:
		_announce("%d x %s spawnladı (Kademe %d)" % [got, _creature_label(id), tier])


func _set_spawns(v: bool) -> void:
	GameManager.debug_enemy_spawns_enabled = v
	_set_status("Kendiliğinden doğuş %s." % ("açık" if v else "kapalı"))
	_announce("yaratık doğuşunu %s" % ("AÇTI" if v else "KAPATTI"))


func _set_no_drops(v: bool) -> void:
	GameManager.debug_no_drops = v
	_set_status("Yaratıklar ölünce bir şey düşürmüyor." if v else "Yaratık düşürmeleri normal.")
	_announce("yaratık düşürmelerini %s" % ("KAPATTI" if v else "AÇTI"))


func _kill_all() -> void:
	var spawner: Node = _find_enemy_spawner()
	if spawner == null:
		return
	var n: int = int(spawner.call("debug_kill_all"))
	_set_status("%d yaratık öldü." % n)
	if n > 0:
		_announce("bütün yaratıkları öldürdü (%d)" % n)


func _clear_all() -> void:
	var spawner: Node = _find_enemy_spawner()
	if spawner == null:
		return
	var n: int = int(spawner.call("debug_clear_creatures"))
	_set_status("%d yaratık ödülsüz kaldırıldı." % n)
	if n > 0:
		_announce("sahayı temizledi (%d yaratık)" % n)


func _build_item_page(page: VBoxContainer) -> void:
	_section(page, "SİLAHLAR").text = "tekrar tıkla = bırak"
	var player: Node2D = _local_player()
	var weapon_keys: Array = player.WEAPON_SCENES_BY_KEY.keys() if player and "WEAPON_SCENES_BY_KEY" in player else []
	weapon_keys.sort_custom(func(a: String, b: String) -> bool: return _before(WeaponCatalogScript.display_name(a), WeaponCatalogScript.display_name(b)))
	var weapon_grid := _grid(page, ICON_COLUMNS)
	for key: String in weapon_keys:
		_weapon_buttons[key] = _icon_btn(weapon_grid, WeaponCatalogScript.icon(key), WeaponCatalogScript.display_name(key), _toggle_weapon.bind(key))

	_section(page, "EŞYALAR")
	var item_keys: Array = Items.DEFS.keys()
	item_keys.sort_custom(func(a: String, b: String) -> bool: return _before(Items.item_name(a), Items.item_name(b)))
	var item_grid := _grid(page, ICON_COLUMNS)
	for key: String in item_keys:
		_item_buttons[key] = _icon_btn(item_grid, Items.icon(key), Items.item_name(key), _give_item.bind(key))

	_section(page, "EKRAN AÇ")
	var screens := _grid(page, 2)
	_grid_btn(screens, "Sandık", _open_chest.bind(false))
	_grid_btn(screens, "Elit sandık", _open_chest.bind(true))
	_grid_btn(screens, "Efsun", _open_enchant)
	_grid_btn(screens, "Evrim seç", _open_evolution)
	_grid_btn(screens, "Tüm evrimleri ver", _grant_evolutions)
	_grid_btn(screens, "Parçacık düşür", _drop_shard, true)


func _icon_btn(grid: GridContainer, tex: Texture2D, label: String, action: Callable) -> Button:
	var b := _btn("", action, "tile", ICON)
	b.custom_minimum_size = Vector2(ICON, ICON)
	b.tooltip_text = label
	b.mouse_entered.connect(func() -> void: _set_status(label))
	var ic: CenterContainer = DK.icon(tex, ICON_ART)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	grid.add_child(b)
	return b


func _toggle_weapon(key: String) -> void:
	var player: Node2D = _local_player()
	if player == null:
		return
	var label: String = WeaponCatalogScript.display_name(key)
	for i in range(GameManager.owned_weapons.size()):
		if str(GameManager.owned_weapons[i].get("key", "")) != key:
			continue
		if GameManager.owned_weapons.size() <= 1:
			_set_status("Son silah bırakılamaz.", false)
			return
		_drop_weapon(player, i)
		_set_status("%s bırakıldı." % label)
		_announce("silahını bıraktı: %s" % label)
		return
	var replaced: String = ""
	if GameManager.owned_weapons.size() >= int(player.call("get_max_owned_weapons")):
		var last: int = GameManager.owned_weapons.size() - 1
		replaced = WeaponCatalogScript.display_name(str(GameManager.owned_weapons[last].get("key", "")))
		_drop_weapon(player, last)
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(key, 1, 0))
	if not bool(player.call("buy_weapon_copy", key, 1)):
		GameManager.owned_weapons.pop_back()
		_set_status("%s verilemedi." % label, false)
		return
	_set_status("%s alındı%s." % [label, "" if replaced == "" else ", %s gitti" % replaced])
	_announce("kendine silah verdi: %s" % label)


func _drop_weapon(player: Node2D, index: int) -> void:
	player.call("remove_owned_weapon", index)
	GameManager.owned_weapons.remove_at(index)


func _give_item(key: String) -> void:
	var player: Node2D = _local_player()
	if player == null:
		return
	var ok: bool = bool(player.call("acquire_item", key, {}, 0))
	_set_status("%s alındı." % Items.item_name(key) if ok else Items.purchase_block_reason(key, GameManager.owned_items, int(player.call("get_max_item_slots"))), ok)
	if ok:
		_announce("kendine eşya verdi: %s" % Items.item_name(key))


func _open_chest(elite: bool) -> void:
	var main: Node = _main_with("debug_open_chest")
	if main == null:
		return
	close()
	_announce("%ssandık açtı" % ("elit " if elite else ""))
	main.call("debug_open_chest", elite)


func _open_enchant() -> void:
	var main: Node = _main_with("debug_open_enchant_screen")
	if main == null:
		return
	close()
	_announce("efsun ekranını açtı")
	main.call("debug_open_enchant_screen")


func _open_evolution() -> void:
	var main: Node = _main_with("debug_open_evolution_screen")
	if main == null or not bool(main.call("debug_open_evolution_screen")):
		_set_status("Bu karakterin evrimi yok ya da bir ekran açık.", false)
		return
	close()
	_announce("evrim ekranını açtı")


func _grant_evolutions() -> void:
	var main: Node = _main_with("debug_grant_all_evolutions")
	var n: int = int(main.call("debug_grant_all_evolutions")) if main else 0
	_set_status("%d evrim verildi." % n if n > 0 else "Verilecek evrim yok.", n > 0)
	if n > 0:
		_announce("kendine TÜM evrimleri verdi (%d)" % n)


func _drop_shard() -> void:
	var player: Node2D = _local_player()
	if player == null:
		return
	WeaponShardDropScript.spawn(get_tree(), player.global_position + Vector2(70, 0), 1)
	_set_status("Yanına parçacık düştü.")
	_announce("silah parçacığı düşürdü")


func _build_world_page(page: VBoxContainer) -> void:
	var wem: Node = _find_world_event_manager()
	_section(page, "GÖREVLER").text = "tekrar tıkla = durdur" if wem else "bu haritada görev yok"
	if wem:
		var labels: Dictionary = wem.get("MISSION_LABELS")
		var kinds: Dictionary = wem.get("MISSION_KIND_NAMES")
		var missions := _grid(page, 2)
		for kind in kinds.keys():
			var kind_name: String = String(kinds[kind])
			_mission_buttons[kind_name] = _grid_btn(missions, String(labels.get(kind, kind_name)), _toggle_mission.bind(kind_name, String(labels.get(kind, kind_name))), true, "tile")
		page.add_child(DK.sp(0.0, 6.0))
		_grid_btn(_grid(page, 1), "Görevleri durdur", _stop_missions, true)

	_atmosphere_label = _section(page, "SAAT VE HAVA")
	var times := _grid(page, 3)
	for preset: Array in ATMO_TIME_PRESETS:
		_grid_btn(times, String(preset[0]), _atmosphere_call.bind("debug_set_time", float(preset[1]), String(preset[0])), true)
	page.add_child(DK.sp(0.0, 6.0))
	var weathers := _grid(page, 3)
	for i in range(ATMO_WEATHERS.size()):
		_grid_btn(weathers, ATMO_WEATHERS[i], _atmosphere_call.bind("debug_set_weather", i, ATMO_WEATHERS[i]), true)
	_grid_btn(weathers, "Yıldırım", _atmosphere_call.bind("debug_force_strike", null, "Yıldırım"), true)
	_toggle_row(page, "Gün %d kat hızlı aksın" % int(ATMO_FAST_TIME_SCALE), _is_fast_time, func(v: bool) -> void:
		_atmosphere_call("debug_set_time_scale", ATMO_FAST_TIME_SCALE if v else 1.0, "Hızlı gün" if v else "Normal gün"), true)

	_section(page, "ÖLÇÜM")
	var shake_row: Array = _row(page, "Sarsıntı")
	for entry: Array in SHAKES:
		(shake_row[0] as Control).add_child(_btn(String(entry[0]), _shake.bind(float(entry[1])), "ghost", 108.0))
	var perf_row: Array = _row(page, "Kasma testi, 50 sn")
	(perf_row[0] as Control).add_child(_btn("Başlat", _start_perf, "ghost", 234.0))


func _stop_missions() -> void:
	var wem: Node = _find_world_event_manager()
	if wem == null:
		return
	var n: int = int(wem.call("debug_stop_missions"))
	_set_status("%d görev durduruldu." % n if n > 0 else "Süren görev yok.", n > 0)
	if n > 0:
		_announce("görevleri durdurdu")


func _toggle_mission(kind_name: String, label: String) -> void:
	var wem: Node = _find_world_event_manager()
	var player: Node2D = _local_player()
	if wem == null or player == null:
		return
	if bool(wem.call("debug_is_mission_running", kind_name)):
		wem.call("debug_stop_missions", kind_name)
		_set_status("Görev durduruldu: %s." % label)
		_announce("görevi durdurdu: %s" % label)
		return
	var ok: bool = bool(wem.call("debug_force_start_mission", kind_name, player.global_position))
	_set_status("Görev başladı: %s." % label if ok else "Bu görev burada başlatılamıyor.", ok)
	if ok:
		_announce("görev başlattı: %s" % label)


func _is_fast_time() -> bool:
	var atmo: Node = _find_atmosphere()
	return atmo != null and float(atmo.get("debug_time_scale")) > 1.0


func _atmosphere_call(method: String, arg: Variant, label: String) -> void:
	var atmo: Node = _find_atmosphere()
	var ok: bool = atmo != null and bool(atmo.call(method, arg))
	_set_status("%s." % label if ok else "Burada uygulanamadı.", ok)
	if ok:
		_announce("havayı/saati değiştirdi (%s)" % label)


func _shake(amount: float) -> void:
	CameraShakeScript.add(amount)
	_set_status("Sarsıntı %.1f (ayar: %s)." % [amount, "kapalı" if UISound.camera_shake_percent <= 0.0 else "%d%%" % int(UISound.camera_shake_percent)])


func _start_perf() -> void:
	close()
	PerfProbeScript.start(get_tree())
