extends CanvasLayer


const MDK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const KampScript := preload("res://scripts/kale_kampi.gd")
const StandsScript := preload("res://scripts/weapon_stands.gd")
const OrduScript := preload("res://scripts/kale_ordu.gd")
const SoldierScript := preload("res://scripts/kale_asker.gd")
const HaritaScript := preload("res://scripts/komuta_harita.gd")
const BaseTowerScript := preload("res://scripts/base_tower.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const KAYNAK_ICON: Texture2D = preload("res://assets/map/kale_kampi/kaynak_ikon.png")

const GROUP := &"komuta_paneli"
const PAGE_TOWERS := 0
const PAGE_CAMP := 1
const REFRESH_EVERY := 0.2
const MESSAGE_SECONDS := 3.0
const CAMP_CARD_W := 500.0
const LANE_NAMES: Array[String] = ["Kuzey yolu", "Güney yolu"]
const LANE_CHOICES: Array[String] = ["Sırayla", "Kuzey yolu", "Güney yolu"]
const TOWER_NAMES: Array[String] = ["Kuzey yol, ön kule", "Kuzey yol, arka kule", "Güney yol, ön kule", "Güney yol, arka kule"]

class KuleBar extends "res://scripts/house_hp_bar.gd":
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(bar_w, BAR_H) * scale_px
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _process(_delta: float) -> void:
		pass

	func show_ratio(r: float) -> void:
		if not is_equal_approx(r, _ratio):
			_ratio = r
			queue_redraw()

	func _draw() -> void:
		_draw_bar(0, HP_TEX, _ratio, "")


var harita: HBoxContainer = null
var page: int = PAGE_TOWERS
var lane_choice: int = -1
var _player: Node = null
var _opened_frame: int = -1
var _wait: float = 0.0
var _closing: bool = false
var _message_left: float = 0.0
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _lane_btns: Array[Button] = []
var _kaynak: Label = null
var _rate: Label = null
var _house: HBoxContainer = null
var _house_bar: Control = null
var _house_pct: Label = null
var _army_head: Label = null
var _enemy_head: Label = null
var _status: Label = null
var _hints: Label = null
var _worker_lbl: Label = null
var _worker_pips: HBoxContainer = null
var _worker_rate: Label = null
var _hire_btn: Button = null
var _hire_note: Label = null
var _army_lbl: Label = null
var _army_pips: HBoxContainer = null
var _army_split: Label = null
var _soldier_hp: Label = null
var _squad_btn: Button = null
var _squad_note: Label = null
var _sale_worth: Label = null
var _sell_btn: Button = null
var _sell_all_btn: Button = null


func setup(player: Node) -> void:
	_player = player
	_opened_frame = Engine.get_process_frames()
	layer = 80
	add_to_group(GROUP)
	add_to_group("reading_ui")
	_build()
	refresh()
	GameManager.register_blocking_panel(self)


func _exit_tree() -> void:
	GameManager.unregister_blocking_panel(self)


func close() -> void:
	if _closing:
		return
	_closing = true
	visible = false
	queue_free()


func _process(delta: float) -> void:
	if _closing:
		return
	if not is_instance_valid(_player) or GameManager.is_game_over or _player.get("is_indoors") != true \
			or _player.get("is_dead") == true or _player.get("is_downed") == true:
		close()
		return
	if Input.is_action_just_pressed("ui_cancel"):
		GameManager.mark_ui_cancel_consumed()
		close()
		return
	if Engine.get_process_frames() != _opened_frame and not _typing() and Input.is_action_just_pressed("interact"):
		close()
		return
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_show_hint()
	_wait -= delta
	if _wait <= 0.0:
		refresh()


func _typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit or (is_instance_valid(_player) and _player.get("is_chat_typing") == true)


func _input(event: InputEvent) -> void:
	if _closing or _typing():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = (event as InputEventKey).physical_keycode
		if key == KEY_Q:
			show_page(PAGE_TOWERS)
		elif key == KEY_E:
			show_page(PAGE_CAMP)
		elif page == PAGE_TOWERS and key >= KEY_1 and key <= KEY_4:
			harita.focus_tower(key - KEY_1)
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER:
		show_page((page + 1) % _pages.size())
		if _tabs[page].is_visible_in_tree():
			_tabs[page].grab_focus()
		get_viewport().set_input_as_handled()


func camp() -> Node:
	return KampScript.get_mgr(get_tree())


func stands() -> Node:
	return StandsScript.get_mgr(get_tree())


func army() -> Node:
	return OrduScript.get_mgr(get_tree())


func resource() -> int:
	var m: Node = camp()
	return int(m.get("kaynak")) if m != null else 0


func key_hints() -> bool:
	return not MobileUIScript.enabled


func say(text: String, good: bool) -> void:
	_message_left = MESSAGE_SECONDS
	_status.text = text
	_status.add_theme_color_override("font_color", HT.GOOD if good else HT.BAD)


func press_camp(act: int) -> void:
	var m: Node = camp()
	if m == null:
		return
	var result: Array = _camp_result(act)
	m.call("request", act)
	if not str(result[0]).is_empty():
		say(str(result[0]), bool(result[1]))
	_wait = 0.0


func _camp_result(act: int) -> Array:
	var m: Node = camp()
	var kaynak: int = resource()
	var no_money: Array = [Loc.t("Yeterli Kaynak yok"), false]
	if act == KampScript.ACT_WORKER:
		var have: int = (m.get("workers") as Array).size()
		if have >= int(m.call("max_workers")):
			return [Loc.t("İşçi sayısı dolu"), false]
		return no_money if kaynak < int(KampScript.worker_cost(have)) else [Loc.t("Yeni işçi yola çıktı"), true]
	if act == KampScript.ACT_SELL or act == KampScript.ACT_SELL_ALL:
		var n: int = kaynak if act == KampScript.ACT_SELL_ALL else mini(KampScript.SELL_PACK, kaynak)
		if n <= 0:
			return [Loc.t("Satılacak Kaynak yok"), false]
		return [Loc.t("+%d altın takıma bölündü") % (n * KampScript.SELL_PRICE), true]
	if act == KampScript.ACT_SQUAD or act >= KampScript.ACT_SQUAD_LANE:
		var a: Node = army()
		if a == null or not a.can_hire():
			return [Loc.t("Ordu dolu"), false]
		if kaynak < OrduScript.SQUAD_COST:
			return no_money
		var lane: int = int(a.get("next_lane")) if act == KampScript.ACT_SQUAD else act - KampScript.ACT_SQUAD_LANE
		return [Loc.t("Manga çıktı: %s") % Loc.t(LANE_NAMES[lane % LANE_NAMES.size()]), true]
	var t: Node = tower(act % 10)
	if t == null:
		return ["", false]
	var upgrade: bool = act >= KampScript.ACT_TOWER_UP
	var cost: int = int(t.call("upgrade_cost" if upgrade else "fix_cost"))
	if cost <= 0:
		return ["", false]
	if kaynak < cost:
		return no_money
	if upgrade:
		return [Loc.t("Kule Sv %d oldu") % (int(t.get("level")) + 1), true]
	return [Loc.t("Kule yeniden kuruldu") if t.get("is_dead") == true else Loc.t("Kule onarıldı"), true]


func press_tower(upgrade: bool) -> void:
	press_camp((KampScript.ACT_TOWER_UP if upgrade else KampScript.ACT_TOWER_FIX) + harita.focus)


func press_squad() -> void:
	press_camp(KampScript.ACT_SQUAD if lane_choice < 0 else KampScript.ACT_SQUAD_LANE + lane_choice)


func choose_lane(choice: int) -> void:
	lane_choice = choice - 1
	refresh()


func press_stand(id: int, slot: int) -> void:
	var m: Node = stands()
	if m == null or not is_instance_valid(_player):
		return
	var mine: bool = (m.get("my_entries") as Dictionary).has(id)
	var result: String = m.call("request_clear", id, _player) if mine else m.call("request_weapon", id, _player, slot)
	if result.is_empty():
		say(Loc.t("Silah geri alındı") if mine else Loc.t("Silah kuleye kondu"), true)
	elif result != "-":
		say(Loc.t(result), false)
	_wait = 0.0


func refresh() -> void:
	_wait = REFRESH_EVERY
	if _closing:
		return
	_refresh_header()
	if page == PAGE_TOWERS:
		harita.refresh()
	else:
		_refresh_camp()


func _refresh_header() -> void:
	var m: Node = camp()
	_kaynak.text = str(resource())
	var rate: int = _income(m)
	_rate.text = Loc.t("+%d/dk") % rate if rate > 0 else ""
	var siege: Node = HouseSiege.live
	_house.visible = siege != null
	if siege != null:
		var ratio: float = float(siege.call("ratio"))
		_house_bar.call("show_ratio", ratio)
		_house_pct.text = "%d%%" % int(ceil(ratio * 100.0))
		_house_pct.add_theme_color_override("font_color", HT.BAD if ratio < 0.35 else HT.TEXT)
	var a: Node = army()
	_army_head.text = Loc.t("Asker  %d/%d") % [a.alive_count() if a != null else 0, OrduScript.MAX_SOLDIERS]
	var foes: Array = get_tree().get_nodes_in_group(BaseTowerScript.GROUP)
	var standing: int = foes.filter(func(b: Node) -> bool: return b.get("is_dead") != true).size()
	_enemy_head.visible = not foes.is_empty()
	_enemy_head.text = Loc.t("Düşman kulesi  %d/%d") % [standing, foes.size()]


func _income(m: Node) -> int:
	if m == null:
		return 0
	var sum: float = 0.0
	for w: Node in m.get("workers"):
		var cycle: float = float(w.call("cycle_length"))
		if cycle > 0.0:
			sum += KampScript.DELIVERY * 60.0 / cycle
	return int(round(sum))


func _refresh_camp() -> void:
	var m: Node = camp()
	if m == null:
		return
	var kaynak: int = int(m.get("kaynak"))
	var have: int = (m.get("workers") as Array).size()
	var most: int = int(m.call("max_workers"))
	var cost: int = int(KampScript.worker_cost(have))
	_worker_lbl.text = Loc.t("Toplayıcı işçi  %d/%d") % [have, most]
	_fill_pips(_worker_pips, have, most)
	_worker_rate.text = Loc.t("Yaklaşık %d Kaynak/dk") % _income(m)
	_hire_btn.text = Loc.t("Dolu") if have >= most else Loc.t("İşçi al - %d") % cost
	_enable(_hire_btn, have < most and kaynak >= cost)
	_note(_hire_note, Loc.t("%d Kaynak eksik") % (cost - kaynak) if have < most and kaynak < cost else "", true)
	_refresh_army(kaynak)
	var pack: int = mini(KampScript.SELL_PACK, kaynak) if kaynak > 0 else KampScript.SELL_PACK
	_sale_worth.text = Loc.t("Elindeki %d Kaynak = %d altın") % [kaynak, kaynak * KampScript.SELL_PRICE]
	_sell_btn.text = Loc.t("%d sat  +%d altın") % [pack, pack * KampScript.SELL_PRICE]
	_sell_all_btn.text = Loc.t("Hepsi  +%d altın") % (kaynak * KampScript.SELL_PRICE)
	_enable(_sell_btn, kaynak > 0)
	_enable(_sell_all_btn, kaynak > 0)


func _refresh_army(kaynak: int) -> void:
	var a: Node = army()
	var count: int = a.alive_count() if a != null else 0
	var room: bool = a != null and a.can_hire()
	_army_lbl.text = Loc.t("Asker  %d/%d") % [count, OrduScript.MAX_SOLDIERS]
	_fill_pips(_army_pips, count, OrduScript.MAX_SOLDIERS)
	var lanes: Array[int] = [0, 0]
	if a != null:
		for u: Variant in (a.get("units") as Dictionary).values():
			if is_instance_valid(u) and not u.is_dead:
				lanes[clampi(int(u.lane), 0, 1)] += 1
	_army_split.text = Loc.t("Kuzey %d  ·  Güney %d") % [lanes[0], lanes[1]]
	var tier: int = a.current_tier() if a != null else 1
	_soldier_hp.text = Loc.t("Asker canı %d, kademeyle artar") % int(SoldierScript.BASE_HEALTH * (1.0 + SoldierScript.TIER_STEP * (tier - 1)))
	for i in _lane_btns.size():
		MDK.style_button(_lane_btns[i], "tile_on" if i - 1 == lane_choice else "tile")
	_squad_btn.text = Loc.t("Manga al - %d") % OrduScript.SQUAD_COST if room else Loc.t("Dolu")
	_enable(_squad_btn, room and kaynak >= OrduScript.SQUAD_COST)
	var next: int = int(a.get("next_lane")) if a != null else 0
	if room and kaynak < OrduScript.SQUAD_COST:
		_note(_squad_note, Loc.t("%d Kaynak eksik") % (OrduScript.SQUAD_COST - kaynak), true)
	else:
		var goes: int = next if lane_choice < 0 else lane_choice
		_note(_squad_note, Loc.t("Sıradaki manga: %s") % Loc.t(LANE_NAMES[goes % LANE_NAMES.size()]), false)


func _note(l: Label, text: String, bad: bool) -> void:
	l.text = text
	l.add_theme_color_override("font_color", HT.BAD if bad else HT.DIM)


func _fill_pips(row: HBoxContainer, have: int, most: int) -> void:
	while row.get_child_count() < most:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(24, 24)
		row.add_child(pip)
	for i in row.get_child_count():
		(row.get_child(i) as ColorRect).color = HT.ACCENT if i < have else HT.WIN_INSET


func weapon_slots() -> Array:
	var out: Array = []
	if not is_instance_valid(_player) or _player.get("owned_weapon_nodes") == null:
		return out
	var n: int = (_player.get("owned_weapon_nodes") as Array).size() - (_player.get("_talon_mirror_copies") as Array).size()
	for i in mini(n, GameManager.owned_weapons.size()):
		out.append(str(GameManager.owned_weapons[i].get("key", "")))
	return out


func show_page(i: int) -> void:
	page = i
	for k in _pages.size():
		_pages[k].visible = k == i
		MDK.style_button(_tabs[k], "primary" if k == i else "ghost")
	_message_left = 0.0
	_show_hint()
	refresh()


func _show_hint() -> void:
	_status.text = Loc.t("Silahı kuleye sürükle ya da seçip kuleye tıkla.") if page == PAGE_TOWERS else Loc.t("Kaynağı işçiye, askere ya da satışa harca.")
	_status.add_theme_color_override("font_color", HT.DIM)
	var pad: Node = get_node_or_null("/root/GamepadUI")
	_hints.visible = key_hints()
	if pad != null and pad.get("joypad_active") == true:
		_hints.text = Loc.t("RB: sekme   B: kapat")
	else:
		_hints.text = Loc.t("Q/E: sekme   1-4: kule   Esc: kapat")


func tower(index: int) -> Node:
	for t: Node in get_tree().get_nodes_in_group(&"ally_towers"):
		if int(t.get("index")) == index:
			return t
	return null


func tower_name(index: int) -> String:
	var towers: Array = get_tree().get_nodes_in_group(&"ally_towers")
	var names: Array[String] = tower_names(towers.map(func(t: Node) -> Vector2: return (t as Node2D).global_position))
	for k in towers.size():
		if int(towers[k].get("index")) == index:
			return Loc.t(names[k])
	return ""


func tower_ratio(t: Node) -> float:
	if t.get("is_dead") == true:
		return 0.0
	return clampf(float(t.get("health")) / maxf(1.0, float(t.get("max_health"))), 0.0, 1.0)


func make_bar(width: int) -> Control:
	var bar := KuleBar.new()
	bar.bar_w = width
	return bar


static func tower_names(spots: Array) -> Array[String]:
	var mid: float = 0.0
	for p: Vector2 in spots:
		mid += p.y / float(spots.size())
	var out: Array[String] = []
	for p: Vector2 in spots:
		var north: bool = p.y < mid
		var outer: bool = false
		for q: Vector2 in spots:
			if q != p and (q.y < mid) == north and q.x < p.x:
				outer = true
		out.append(TOWER_NAMES[(0 if north else 2) + (0 if outer else 1)])
	return out


func _enable(b: Button, on: bool) -> void:
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.55


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(HT.DEEP, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.theme = MDK.theme()
	add_child(center)
	var window := PanelContainer.new()
	window.name = "Pencere"
	window.add_theme_stylebox_override("panel", MDK.sb(MDK.C_PANEL, MDK.C_LINE_HI, 3, 8, 24.0))
	center.add_child(window)
	var col: VBoxContainer = MDK.v(12)
	window.add_child(col)
	_build_header(col)
	col.add_child(MDK.hline())

	var tabs: HBoxContainer = MDK.h(12)
	col.add_child(tabs)
	var titles: Array[String] = ["Kuleler", "Kamp"]
	var ids: Array[String] = ["SekmeKule", "SekmeKamp"]
	for k in titles.size():
		var tab: Button = MDK.btn(Loc.t(titles[k]), "ghost", MDK.FS_BODY, 56.0, 260.0)
		tab.name = ids[k]
		tab.pressed.connect(show_page.bind(k))
		tabs.add_child(tab)
		_tabs.append(tab)
	_tabs[PAGE_TOWERS].add_to_group(&"gamepad_first_focus")

	harita = HaritaScript.new()
	harita.setup(self)
	col.add_child(harita)
	var camp_page: HBoxContainer = MDK.h(16)
	camp_page.name = "Yonetim"
	col.add_child(camp_page)
	_pages = [harita, camp_page]
	_build_camp(camp_page)

	var foot: HBoxContainer = MDK.h(16)
	col.add_child(foot)
	_status = MDK.lbl("", MDK.FS_BODY, HT.DIM)
	_status.name = "Durum"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status)
	_hints = MDK.lbl("", MDK.FS_BODY, HT.DIM)
	foot.add_child(_hints)
	camp_page.custom_minimum_size = harita.get_combined_minimum_size()
	show_page(PAGE_TOWERS)
	UISound.connect_all_buttons(self)


func _build_header(col: VBoxContainer) -> void:
	var head: HBoxContainer = MDK.h(32)
	col.add_child(head)
	var title: Label = MDK.lbl(Loc.t("Komuta Tezgâhı"), MDK.FS_TITLE, HT.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var money: HBoxContainer = MDK.h(12)
	money.add_child(_kaynak_icon())
	money.add_child(MDK.lbl(Loc.t("Kaynak"), MDK.FS_BODY, HT.TEXT))
	_kaynak = MDK.lbl("0", MDK.FS_BODY, HT.PRICE)
	money.add_child(_kaynak)
	_rate = MDK.lbl("", MDK.FS_BODY, HT.GOOD)
	money.add_child(_rate)
	head.add_child(money)

	_house = MDK.h(12)
	_house.add_child(MDK.lbl(Loc.t("Ev"), MDK.FS_BODY, HT.TEXT))
	_house_bar = make_bar(48)
	_house.add_child(_house_bar)
	_house_pct = MDK.lbl("", MDK.FS_BODY, HT.TEXT)
	_house.add_child(_house_pct)
	head.add_child(_house)

	_army_head = MDK.lbl("", MDK.FS_BODY, HT.TEXT)
	head.add_child(_army_head)
	_enemy_head = MDK.lbl("", MDK.FS_BODY, HT.TEXT)
	head.add_child(_enemy_head)

	var x: Button = MDK.btn("X", "ghost", MDK.FS_BODY, 56.0, 56.0)
	x.name = "Kapat"
	x.tooltip_text = Loc.t("Kapat")
	x.pressed.connect(close)
	head.add_child(x)


func _kaynak_icon() -> TextureRect:
	var r := TextureRect.new()
	r.texture = KAYNAK_ICON
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _card(into: HBoxContainer, title: String) -> VBoxContainer:
	var p: PanelContainer = MDK.box(MDK.C_PANEL2, MDK.C_LINE, 20.0, 3, 6)
	p.custom_minimum_size.x = CAMP_CARD_W
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = MDK.v(16)
	v.add_child(MDK.lbl(title, MDK.FS_TITLE, HT.ACCENT))
	v.add_child(MDK.hline())
	p.add_child(v)
	into.add_child(p)
	return v


func _text(into: VBoxContainer, text: String, color: Color = HT.DIM) -> Label:
	var l: Label = MDK.wrap(text, MDK.FS_BODY, color, CAMP_CARD_W - 48.0)
	into.add_child(l)
	return l


func _action(into: VBoxContainer, label: String, id: String, call: Callable) -> Button:
	var b: Button = MDK.btn(label, "primary", MDK.FS_BODY, 64.0)
	b.name = id
	b.pressed.connect(call)
	into.add_child(b)
	return b


func _build_camp(into: HBoxContainer) -> void:
	var workers: VBoxContainer = _card(into, Loc.t("İşçiler"))
	_worker_lbl = _text(workers, "", HT.TEXT)
	_worker_pips = MDK.h(6)
	workers.add_child(_worker_pips)
	_text(workers, Loc.t("Ormanda odun keser; her teslimat +%d Kaynak.") % KampScript.DELIVERY)
	_worker_rate = _text(workers, "", HT.GOOD)
	_text(workers, Loc.t("Sen de ağaç kesersen +%d Kaynak.") % KampScript.TREE_GAIN)
	workers.add_child(MDK.sp(0, 0, false, true))
	_hire_note = _text(workers, "")
	_hire_btn = _action(workers, "", "IsciAl", press_camp.bind(KampScript.ACT_WORKER))

	var soldiers: VBoxContainer = _card(into, Loc.t("Askerler"))
	_army_lbl = _text(soldiers, "", HT.TEXT)
	_army_pips = MDK.h(6)
	soldiers.add_child(_army_pips)
	_army_split = _text(soldiers, "", HT.TEXT)
	_text(soldiers, Loc.t("%d kişilik manga yol boyunca ilerler; yaratıklara ve düşman kulelerine saldırır.") % OrduScript.SQUAD_SIZE)
	_soldier_hp = _text(soldiers, "")
	soldiers.add_child(MDK.sp(0, 0, false, true))
	var lanes: HBoxContainer = MDK.h(9)
	soldiers.add_child(lanes)
	var ids: Array[String] = ["YolSirayla", "YolKuzey", "YolGuney"]
	for i in LANE_CHOICES.size():
		var b: Button = MDK.btn(Loc.t(LANE_CHOICES[i]), "tile", MDK.FS_BODY, 56.0)
		b.name = ids[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(choose_lane.bind(i))
		lanes.add_child(b)
		_lane_btns.append(b)
	_squad_note = _text(soldiers, "")
	_squad_btn = _action(soldiers, "", "MangaAl", press_squad)

	var sale: VBoxContainer = _card(into, Loc.t("Satış"))
	_sale_worth = _text(sale, "", HT.TEXT)
	_text(sale, Loc.t("1 Kaynak = %d altın. Altın takıma eşit bölünür.") % KampScript.SELL_PRICE)
	_text(sale, Loc.t("Kaynağı kulelere ve orduya da harcayabilirsin."))
	sale.add_child(MDK.sp(0, 0, false, true))
	_sell_btn = _action(sale, "", "Sat", press_camp.bind(KampScript.ACT_SELL))
	_sell_all_btn = _action(sale, "", "HepsiniSat", press_camp.bind(KampScript.ACT_SELL_ALL))
