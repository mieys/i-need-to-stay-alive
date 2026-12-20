extends HBoxContainer


const MDK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const Meta := preload("res://scripts/kale_vadisi_meta.gd")
const AllyTower := preload("res://scripts/ally_tower.gd")
const BaseTowerScript := preload("res://scripts/base_tower.gd")
const MinimapScript := preload("res://scripts/minimap.gd")

const CELL := 16.0
const ZOOM := 5.0
const TOWER_SIZE := Vector2(72, 116)
const ART_RECT := Rect2(1, -28, 70, 130)
const FOOT_Y := 100.0
const ICON := 48.0
const CARD_W := 460.0
const HIT_SECONDS := 2.5
const BLINK_MSEC := 250


class Mark extends Button:
	var owner_map: Node = null
	var target_id: int = 0
	var tower: Node2D = null
	var last_health: float = -1.0
	var hit_until: int = 0

	func _get_drag_data(_at: Vector2) -> Variant:
		return owner_map.drag_from_mark(self)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("slot") and owner_map.accepts(self)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		owner_map.place(self, int(data["slot"]))


class Chip extends Button:
	var owner_map: Node = null
	var slot: int = 0

	func _get_drag_data(_at: Vector2) -> Variant:
		return owner_map.drag_from_tray(self)


class Tray extends PanelContainer:
	var owner_map: Node = null

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("take")

	func _drop_data(_at: Vector2, data: Variant) -> void:
		owner_map.take(int(data["take"]))


class Layer extends Control:
	var dots: Array = []

	func _draw() -> void:
		for d: Array in dots:
			var at: Vector2 = (d[0] as Vector2).round()
			var col: Color = d[1]
			var s: float = d[2]
			var half := Vector2(s, s) * 0.5
			if s >= 9.0:
				draw_rect(Rect2(at - half - Vector2(3, 3), Vector2(s + 6.0, s + 6.0)), HT.OUTLINE)
			draw_rect(Rect2(at - half, Vector2(s, s)), col)
			if d.size() > 3:
				var bar := Rect2(at + Vector2(-18.0, half.y + 6.0), Vector2(36.0, 6.0))
				draw_rect(bar.grow(3.0), HT.OUTLINE)
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(d[3]), bar.size.y)), col)


var panel: Node = null
var selected: int = -1
var focus: int = 0
var card: PanelContainer = null
var _map: Control = null
var _layer: Layer = null
var _tray: HBoxContainer = null
var _sig: String = ""
var _name: Label = null
var _alert: Label = null
var _pips: Array[PanelContainer] = []
var _bar: Control = null
var _hp: Label = null
var _power: Label = null
var _held_icon: TextureRect = null
var _held_name: Label = null
var _held_note: Label = null
var _take: Button = null
var _fix: Button = null
var _fix_note: Label = null
var _up: Button = null
var _up_note: Label = null


func setup(owner_panel: Node) -> void:
	panel = owner_panel
	name = "SilahHaritasi"
	add_theme_constant_override("separation", 16)
	var left: VBoxContainer = MDK.v(12)
	add_child(left)
	_build_map(left)
	_build_legend(left)
	_build_tray(left)
	_build_card()


func _build_map(into: VBoxContainer) -> void:
	var cells: Rect2i = Meta.PLAY_CELLS
	var frame: PanelContainer = MDK.box(HT.WIN_INSET, MDK.C_LINE, 6.0, 3, 6)
	into.add_child(frame)
	_map = Control.new()
	_map.name = "Harita"
	_map.custom_minimum_size = Vector2(cells.size) * ZOOM
	_map.clip_contents = true
	frame.add_child(_map)
	var ground := TextureRect.new()
	var cut := AtlasTexture.new()
	cut.atlas = MapProfilesScript.minimap_texture()
	cut.region = Rect2(cells)
	ground.texture = cut
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.size = _map.custom_minimum_size
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(ground)
	_layer = Layer.new()
	_layer.name = "Canlilar"
	_layer.size = _map.custom_minimum_size
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.z_index = 1
	_map.add_child(_layer)


func _build_legend(into: VBoxContainer) -> void:
	var row: HBoxContainer = MDK.h(24)
	into.add_child(row)
	for e: Array in [["Takım", MinimapScript.COLOR_REMOTE_PLAYER], ["Asker", HT.GOOD],
			["Yaratık", MinimapScript.COLOR_ENEMY], ["Düşman kulesi", HT.BAD], ["Kale", HT.PRICE], ["Ev", HT.TEXT]]:
		var item: HBoxContainer = MDK.h(8)
		var dot := ColorRect.new()
		dot.color = e[1]
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(dot)
		item.add_child(MDK.lbl(Loc.t(e[0]), MDK.FS_BODY, HT.DIM))
		row.add_child(item)


func _build_tray(into: VBoxContainer) -> void:
	var tray := Tray.new()
	tray.name = "Canta"
	tray.owner_map = self
	tray.add_theme_stylebox_override("panel", MDK.sb(MDK.C_PANEL2, MDK.C_LINE, 3, 6, 12.0))
	into.add_child(tray)
	var line: HBoxContainer = MDK.h(16)
	tray.add_child(line)
	line.add_child(MDK.lbl(Loc.t("Silahların"), MDK.FS_BODY, HT.ACCENT))
	_tray = MDK.h(12)
	_tray.custom_minimum_size.y = 80.0
	line.add_child(_tray)


func _build_card() -> void:
	card = MDK.box(MDK.C_PANEL2, MDK.C_LINE, 16.0, 3, 6)
	card.name = "KuleKarti"
	card.custom_minimum_size.x = CARD_W
	add_child(card)
	var col: VBoxContainer = MDK.v(10)
	card.add_child(col)
	_name = MDK.lbl("", MDK.FS_BODY, HT.ACCENT)
	col.add_child(_name)
	var pips: HBoxContainer = MDK.h(9)
	col.add_child(pips)
	for i in AllyTower.LEVEL_HEALTH.size():
		var pip := PanelContainer.new()
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.add_child(MDK.lbl(Loc.t("Sv %d") % (i + 1), MDK.FS_BODY, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER))
		pips.add_child(pip)
		_pips.append(pip)
	var hp_row: HBoxContainer = MDK.h(12)
	col.add_child(hp_row)
	_bar = panel.call("make_bar", 64)
	hp_row.add_child(_bar)
	_hp = MDK.lbl("", MDK.FS_BODY, HT.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(_hp)
	_power = MDK.lbl("", MDK.FS_BODY, HT.DIM)
	col.add_child(_power)
	_alert = MDK.lbl("", MDK.FS_BODY, HT.BAD)
	_alert.name = "Uyari"
	col.add_child(_alert)
	col.add_child(MDK.hline())
	var weapon: HBoxContainer = MDK.h(12)
	col.add_child(weapon)
	var well: PanelContainer = MDK.box(HT.WIN_INSET, MDK.C_LINE, 8.0, 3, 6)
	weapon.add_child(well)
	_held_icon = TextureRect.new()
	_held_icon.custom_minimum_size = Vector2(72, 72)
	_held_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_held_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	well.add_child(_held_icon)
	var text: VBoxContainer = MDK.v(4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	weapon.add_child(text)
	_held_name = MDK.wrap("", MDK.FS_BODY, HT.TEXT, CARD_W - 150.0)
	text.add_child(_held_name)
	_held_note = MDK.wrap("", MDK.FS_BODY, HT.DIM, CARD_W - 150.0)
	text.add_child(_held_note)
	_take = MDK.btn(Loc.t("Silahı al"), "ghost", MDK.FS_BODY, 56.0)
	_take.name = "SilahiAl"
	_take.pressed.connect(func() -> void: take(focus_slot()))
	col.add_child(_take)
	col.add_child(MDK.hline())
	_fix = MDK.btn("", "primary", MDK.FS_BODY, 56.0)
	_fix.name = "Tamir"
	_fix.pressed.connect(func() -> void: panel.call("press_tower", false))
	col.add_child(_fix)
	_fix_note = MDK.wrap("", MDK.FS_BODY, HT.DIM, CARD_W - 40.0)
	col.add_child(_fix_note)
	_up = MDK.btn("", "primary", MDK.FS_BODY, 56.0)
	_up.name = "Yukselt"
	_up.pressed.connect(func() -> void: panel.call("press_tower", true))
	col.add_child(_up)
	_up_note = MDK.wrap("", MDK.FS_BODY, HT.DIM, CARD_W - 40.0)
	col.add_child(_up_note)


static func map_point(world: Vector2) -> Vector2:
	return (world / CELL - Vector2(Meta.PLAY_CELLS.position)) * ZOOM


func stands() -> Node:
	return panel.call("stands")


func _build_marks() -> void:
	for t: Node in get_tree().get_nodes_in_group(AllyTower.GROUP):
		var i: int = int(t.get("index"))
		if not _map.has_node("Kule%d" % i):
			_add_mark(i, t as Node2D)


func _add_mark(i: int, tower: Node2D) -> void:
	var mark := Mark.new()
	mark.name = "Kule%d" % i
	mark.owner_map = self
	mark.tower = tower
	mark.target_id = AllyTower.SLOT_BASE + i
	mark.size = TOWER_SIZE
	mark.position = (map_point(tower.global_position) - Vector2(TOWER_SIZE.x * 0.5, FOOT_Y)).clamp(Vector2.ZERO, _map.custom_minimum_size - TOWER_SIZE).round()
	mark.pressed.connect(press.bind(mark))
	_map.add_child(mark)
	var art := TextureRect.new()
	art.name = "Govde"
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = ART_RECT.position
	art.size = ART_RECT.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(art)
	var held := TextureRect.new()
	held.name = "Silah"
	held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	held.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	held.position = Vector2((TOWER_SIZE.x - ICON) * 0.5, 0.0)
	held.size = Vector2(ICON, ICON)
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(held)
	var bar: Control = panel.call("make_bar", 16)
	bar.name = "Can"
	mark.add_child(bar)
	bar.size = bar.custom_minimum_size
	bar.position = Vector2((TOWER_SIZE.x - bar.size.x) * 0.5, TOWER_SIZE.y - bar.size.y + 4.0).round()
	var number: Label = MDK.lbl(str(i + 1), MDK.FS_BODY, HT.DIM)
	number.name = "No"
	number.position = Vector2(6, 2)
	number.visible = panel.call("key_hints")
	mark.add_child(number)


static func tower_frame(tower: Node2D) -> Texture2D:
	var body: Sprite2D = tower.get("_body") as Sprite2D if is_instance_valid(tower) else null
	if body == null or body.texture == null:
		return null
	if body.hframes <= 1:
		return body.texture
	var cut := AtlasTexture.new()
	cut.atlas = body.texture
	cut.region = Rect2(0, 0, body.texture.get_width() / float(body.hframes), body.texture.get_height())
	return cut


func stand_state(id: int) -> Dictionary:
	var m: Node = stands()
	if m == null or not (m.get("stands") as Dictionary).has(id):
		return {}
	var row: Dictionary = m.get("stands")[id]
	return {"key": str(row["w_key"]), "tier": int(row.get("w_tier", 1)), "owner": int(row.get("w_owner", 0)),
			"mine": (m.get("my_entries") as Dictionary).has(id), "pending": (m.get("_pending") as Dictionary).has(id),
			"closed": bool(m.call("slot_closed", id))}


func accepts(mark: Mark) -> bool:
	var s: Dictionary = stand_state(mark.target_id)
	return not s.is_empty() and str(s["key"]).is_empty() and not s["pending"] and not s["closed"]


func drag_from_tray(chip: Chip) -> Variant:
	selected = chip.slot
	chip.set_drag_preview(_preview(chip.icon))
	_sig = ""
	return {"slot": chip.slot}


func drag_from_mark(mark: Mark) -> Variant:
	var s: Dictionary = stand_state(mark.target_id)
	if s.is_empty() or not s["mine"]:
		return null
	mark.set_drag_preview(_preview(WeaponCatalog.icon(str(s["key"]))))
	return {"take": mark.target_id}


func _preview(tex: Texture2D) -> Control:
	var root := Control.new()
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size = Vector2(72, 72)
	pic.position = Vector2(-36, -36)
	root.add_child(pic)
	return root


func press(mark: Mark) -> void:
	focus = mark.target_id - AllyTower.SLOT_BASE
	if selected >= 0:
		if accepts(mark):
			place(mark, selected)
			return
		var s: Dictionary = stand_state(mark.target_id)
		if s.get("closed", false):
			panel.call("say", Loc.t("Yıkık kuleye silah konamaz"), false)
		elif not str(s.get("key", "")).is_empty():
			panel.call("say", Loc.t("Bu kulede silah var"), false)
	_sig = ""
	panel.call("refresh")


func focus_tower(index: int) -> void:
	if _map.has_node("Kule%d" % index):
		press(_map.get_node("Kule%d" % index))


func focus_slot() -> int:
	return AllyTower.SLOT_BASE + focus


func can_take(id: int) -> bool:
	return bool(stand_state(id).get("mine", false))


func place(mark: Mark, slot: int) -> void:
	if not accepts(mark):
		return
	selected = -1
	focus = mark.target_id - AllyTower.SLOT_BASE
	panel.call("press_stand", mark.target_id, slot)
	_sig = ""


func take(id: int) -> void:
	if can_take(id):
		panel.call("press_stand", id, 0)
		_sig = ""


func select(slot: int) -> void:
	selected = -1 if selected == slot else slot
	_sig = ""
	panel.call("refresh")


func _marks_list() -> Array:
	var out: Array = []
	for c: Node in _map.get_children():
		if c is Mark and is_instance_valid((c as Mark).tower):
			out.append(c)
	return out


func refresh() -> void:
	if not is_inside_tree():
		return
	_build_marks()
	var slots: Array = panel.call("weapon_slots")
	if selected >= slots.size():
		selected = -1
	var now: int = Time.get_ticks_msec()
	var states: Array = []
	for mark: Mark in _marks_list():
		var health: float = float(mark.tower.get("health"))
		if mark.last_health >= 0.0 and health < mark.last_health - 0.5:
			mark.hit_until = now + int(HIT_SECONDS * 1000.0)
		mark.last_health = health
		var blink: bool = now < mark.hit_until and (now / BLINK_MSEC) % 2 == 0
		mark.get_node("Can").call("show_ratio", panel.call("tower_ratio", mark.tower))
		states.append([stand_state(mark.target_id), (mark.tower.get("_body") as Sprite2D).texture.resource_path,
				mark.tower.get("is_dead"), mark.tower.get("level"), blink])
	_refresh_card()
	_refresh_dots()
	var sig: String = "%s|%d|%d|%s" % [slots, selected, focus, states]
	if sig == _sig:
		return
	for mark: Mark in _marks_list():
		_paint(mark)
	if get_viewport().gui_is_dragging():
		return
	_sig = sig
	_refresh_tray(slots)


func _refresh_tray(slots: Array) -> void:
	var had_focus: int = -1
	for c: Node in _tray.get_children():
		if c is Chip and (c as Chip).has_focus():
			had_focus = (c as Chip).slot
		_tray.remove_child(c)
		c.queue_free()
	if slots.is_empty():
		_tray.add_child(MDK.lbl(Loc.t("Elinde silah yok"), MDK.FS_BODY, HT.DIM))
		return
	for i in slots.size():
		var chip := Chip.new()
		chip.name = "Yuva%d" % i
		chip.owner_map = self
		chip.slot = i
		chip.custom_minimum_size = Vector2(80, 80)
		chip.icon = WeaponCatalog.icon(str(slots[i]))
		chip.expand_icon = true
		chip.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tier: int = int(GameManager.owned_weapons[i].get("level", 1)) if i < GameManager.owned_weapons.size() else 1
		chip.tooltip_text = "%s  %s" % [WeaponCatalog.display_name(str(slots[i])), Loc.t("Sv %d") % tier]
		MDK.style_button(chip, "tile_on" if i == selected else "tile")
		chip.pressed.connect(select.bind(i))
		if tier > 1:
			var badge: Label = MDK.lbl(str(tier), MDK.FS_BODY, HT.PRICE)
			badge.position = Vector2(56, 46)
			chip.add_child(badge)
		_tray.add_child(chip)
		if i == had_focus:
			chip.grab_focus()
	UISound.connect_all_buttons(_tray)


func _paint(mark: Mark) -> void:
	var held: TextureRect = mark.get_node("Silah")
	held.texture = null
	held.modulate = Color.WHITE
	(mark.get_node("Govde") as TextureRect).texture = tower_frame(mark.tower)
	var s: Dictionary = stand_state(mark.target_id)
	var key: String = str(s.get("key", ""))
	var title: String = str(panel.call("tower_name", mark.target_id - AllyTower.SLOT_BASE))
	if not key.is_empty():
		held.texture = WeaponCatalog.icon(key)
		held.modulate.a = 1.0 if s["mine"] else 0.65
		mark.tooltip_text = "%s\n%s" % [title, WeaponCatalog.display_name(key)]
	elif s.get("closed", false):
		mark.tooltip_text = "%s\n%s" % [title, Loc.t("Yıkıldı")]
	else:
		mark.tooltip_text = "%s\n%s" % [title, Loc.t("Boş")]
	var now: int = Time.get_ticks_msec()
	var edge := Color(0, 0, 0, 0)
	if now < mark.hit_until and (now / BLINK_MSEC) % 2 == 0:
		edge = HT.BAD
	elif selected >= 0 and accepts(mark):
		edge = HT.ACCENT
	elif mark.target_id == focus_slot():
		edge = HT.TEXT
	mark.add_theme_stylebox_override("normal", MDK.sb(Color(HT.DEEP, 0.25), edge, 3, 6))
	mark.add_theme_stylebox_override("hover", MDK.sb(Color(HT.DEEP, 0.45), HT.ACCENT_SOFT, 3, 6))
	mark.add_theme_stylebox_override("pressed", MDK.sb(Color(HT.DEEP, 0.55), HT.ACCENT, 3, 6))
	mark.add_theme_stylebox_override("focus", MDK.sb(Color(0, 0, 0, 0), HT.ACCENT, 3, 6))


func _refresh_card() -> void:
	var t: Node = panel.call("tower", focus)
	card.modulate.a = 1.0 if t != null else 0.0
	if t == null:
		return
	var dead: bool = t.get("is_dead") == true
	var level: int = int(t.get("level"))
	var kaynak: int = int(panel.call("resource"))
	_name.text = str(panel.call("tower_name", focus))
	for i in _pips.size():
		var on: bool = not dead and i < level
		_pips[i].add_theme_stylebox_override("panel", MDK.sb(HT.ACCENT_DK if on else HT.WIN_INSET, HT.ACCENT if on else MDK.C_LINE, 3, 6, 4.0))
		(_pips[i].get_child(0) as Label).add_theme_color_override("font_color", HT.TEXT if on else HT.DIM)
	_bar.call("show_ratio", panel.call("tower_ratio", t))
	_hp.text = Loc.t("Yıkıldı") if dead else "%d / %d" % [int(ceil(float(t.get("health")))), int(t.get("max_health"))]
	_hp.add_theme_color_override("font_color", HT.BAD if dead else HT.TEXT)
	_power.text = Loc.t("Silah hasarı x%s") % _times(AllyTower.LEVEL_POWER[clampi(level - 1, 0, AllyTower.LEVEL_POWER.size() - 1)])
	var mark: Mark = _map.get_node_or_null("Kule%d" % focus)
	_alert.text = Loc.t("Saldırı altında!") if mark != null and Time.get_ticks_msec() < mark.hit_until else ""
	_refresh_weapon(dead)
	var fix_cost: int = int(t.call("fix_cost"))
	if fix_cost <= 0:
		_set_action(_fix, _fix_note, Loc.t("Tamir"), Loc.t("Kule sağlam"), false, false)
	else:
		var note: String = Loc.t("Sv 1 olarak yeniden kurulur") if dead else Loc.t("Canı tamamen dolar")
		if kaynak < fix_cost:
			note = Loc.t("%d Kaynak eksik") % (fix_cost - kaynak)
		_set_action(_fix, _fix_note, Loc.t("Kur - %d" if dead else "Tamir - %d") % fix_cost, note, kaynak >= fix_cost, kaynak < fix_cost)
	var up_cost: int = int(t.call("upgrade_cost"))
	if up_cost <= 0:
		_set_action(_up, _up_note, Loc.t("Yükselt"), Loc.t("Önce kuleyi kur") if dead else Loc.t("En üst seviye"), false, false)
	else:
		var next: String = Loc.t("Sv %d: can %d, hasar x%s") % [level + 1, int(AllyTower.LEVEL_HEALTH[level]), _times(AllyTower.LEVEL_POWER[level])]
		if kaynak < up_cost:
			next = Loc.t("%d Kaynak eksik") % (up_cost - kaynak)
		_set_action(_up, _up_note, Loc.t("Yükselt - %d") % up_cost, next, kaynak >= up_cost, kaynak < up_cost)


func _refresh_weapon(dead: bool) -> void:
	var s: Dictionary = stand_state(focus_slot())
	var key: String = str(s.get("key", ""))
	var mine: bool = bool(s.get("mine", false))
	_held_icon.texture = WeaponCatalog.icon(key) if not key.is_empty() else null
	if not key.is_empty():
		_held_name.text = "%s  %s" % [WeaponCatalog.display_name(key), Loc.t("Sv %d") % int(s.get("tier", 1))]
		_held_note.text = Loc.t("Senin silahın") if mine else Loc.t("Sahibi: %s") % NetworkManager.get_player_names([int(s.get("owner", 0))])
	elif s.get("pending", false):
		_held_name.text = Loc.t("Yerleştiriliyor...")
		_held_note.text = ""
	else:
		_held_name.text = Loc.t("Silah yok")
		_held_note.text = Loc.t("Kule yıkıkken silah konamaz") if dead else Loc.t("Boş kule ateş etmez")
	_take.disabled = not mine
	_take.modulate.a = 1.0 if mine else 0.55


func _set_action(b: Button, note: Label, text: String, note_text: String, on: bool, short: bool) -> void:
	b.text = text
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.55
	note.text = note_text
	note.add_theme_color_override("font_color", HT.BAD if short else HT.DIM)


static func _health_ratio(n: Node) -> float:
	return clampf(float(n.get("health")) / maxf(1.0, float(n.get("max_health"))), 0.0, 1.0)


static func _times(v: float) -> String:
	return ("%.2f" % v).trim_suffix("0").trim_suffix("0").trim_suffix(".")


func _refresh_dots() -> void:
	var dots: Array = []
	var siege: Node = HouseSiege.live
	if siege != null and (siege.get("house_rect") as Rect2).size != Vector2.ZERO:
		dots.append([map_point((siege.get("house_rect") as Rect2).get_center()), HT.TEXT, 18.0])
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or e.is_in_group(BaseTowerScript.GROUP) or e.is_in_group("castle_core") or e.get("is_dead") == true:
			continue
		var at: Vector2 = map_point((e as Node2D).global_position)
		if Rect2(Vector2.ZERO, _layer.size).has_point(at):
			dots.append([at, MinimapScript.COLOR_ENEMY, 6.0])
	for b: Node in get_tree().get_nodes_in_group(BaseTowerScript.GROUP):
		if b.get("is_dead") != true:
			dots.append([map_point((b as Node2D).global_position), HT.BAD, 15.0, _health_ratio(b)])
	for k: Node in get_tree().get_nodes_in_group("castle_core"):
		if k.get("is_dead") != true:
			dots.append([map_point((k as Node2D).global_position), HT.PRICE, 21.0, _health_ratio(k)])
	for u: Node in get_tree().get_nodes_in_group("ally_soldiers"):
		dots.append([map_point((u as Node2D).global_position), HT.GOOD, 9.0])
	for p: Node in get_tree().get_nodes_in_group("remote_players"):
		if p is Node2D:
			dots.append([map_point((p as Node2D).global_position), MinimapScript.COLOR_REMOTE_PLAYER, 12.0])
	_layer.dots = dots
	_layer.queue_redraw()
