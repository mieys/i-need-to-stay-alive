extends CanvasLayer


signal chosen(act: int)

const MDK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")
const KAYNAK_ICON: Texture2D = preload("res://assets/map/kale_kampi/kaynak_ikon.png")
const ICONS: Array[Texture2D] = [
	preload("res://assets/ui/us_menusu/isci.png"), preload("res://assets/ui/us_menusu/asker.png"),
	preload("res://assets/ui/us_menusu/tamir.png"), preload("res://assets/ui/us_menusu/sat.png"),
	preload("res://assets/ui/us_menusu/kule.png"),
]
const GROUP := &"us_menusu"
const KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const CARD := Vector2(232.0, 84.0)
const ICON_PX := 48.0
const BOTTOM := -276.0
const KEY_PX := 30.0
const KEY_AT := Vector2(-6.0, -9.0)

var buttons: Array[Button] = []
var _titles: Array[Label] = []
var _subs: Array[Label] = []
var _costs: Array[TextureRect] = []
var _extras: Array[Label] = []
var _icons: Array[TextureRect] = []
var _bodies: Array[Control] = []
var _amount: Label = null


func _ready() -> void:
	layer = 41
	visible = false
	add_to_group(GROUP)
	UiHideScript.mark_layer(self)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.offset_top = BOTTOM
	holder.offset_bottom = BOTTOM
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var box: PanelContainer = MDK.box(MDK.C_PANEL, MDK.C_LINE_HI, 12.0, 3, 6)
	holder.add_child(box)
	var col: VBoxContainer = MDK.v(9)
	box.add_child(col)
	col.add_child(_header())
	var row: HBoxContainer = MDK.h(9)
	col.add_child(row)
	for i in ICONS.size():
		row.add_child(_card(i))
	UISound.connect_all_buttons(self)


func _header() -> HBoxContainer:
	var head: HBoxContainer = MDK.h(9)
	head.add_child(MDK.lbl(Loc.t("Kamp"), MDK.FS_BODY, HT.ACCENT))
	head.add_child(MDK.sp(0.0, 0.0, true))
	head.add_child(_kaynak_icon())
	head.add_child(MDK.lbl(Loc.t("Kaynak"), MDK.FS_BODY, HT.TEXT))
	_amount = MDK.lbl("0", MDK.FS_BODY, HT.PRICE)
	_amount.name = "Miktar"
	head.add_child(_amount)
	return head


func _kaynak_icon() -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = KAYNAK_ICON
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _card(i: int) -> Button:
	var b: Button = MDK.btn("", "tile", MDK.FS_BODY, CARD.y, CARD.x)
	b.name = "Secenek%d" % (i + 1)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: chosen.emit(i + 1))
	var row: HBoxContainer = MDK.h(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key: Control = HudTooltip.make_keycap(str(i + 1), KEY_PX, 32)
	key.name = "Tus"
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.position = KEY_AT
	var icon := TextureRect.new()
	icon.texture = ICONS[i]
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icons.append(icon)
	row.add_child(icon)
	var text: VBoxContainer = MDK.v(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title: Label = MDK.lbl("", MDK.FS_BODY, HT.TEXT)
	var sub: Label = MDK.lbl("", MDK.FS_BODY, HT.PRICE)
	var extra: Label = MDK.lbl("", MDK.FS_BODY, HT.DIM)
	var cost: TextureRect = _kaynak_icon()
	cost.custom_minimum_size = Vector2(30.0, 0.0)
	for l: Label in [title, sub, extra]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: HBoxContainer = MDK.h(3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [sub, cost, extra]:
		line.add_child(c)
	text.add_child(title)
	text.add_child(line)
	_costs.append(cost)
	_extras.append(extra)
	_titles.append(title)
	_subs.append(sub)
	row.add_child(text)
	MDK.btn_row(b, row, false)
	_bodies.append(b.get_child(0) as Control)
	b.add_child(key)
	buttons.append(b)
	return b


func refresh(kaynak: int, options: Array) -> void:
	_amount.text = str(kaynak)
	for i in mini(options.size(), buttons.size()):
		var o: Dictionary = options[i]
		var ok: bool = bool(o["ok"])
		_titles[i].text = o["title"]
		_subs[i].text = o["note"] if o.has("note") else str(o["cost"])
		_costs[i].visible = not o.has("note")
		_costs[i].modulate.a = 1.0 if ok else 0.45
		_extras[i].text = o.get("extra", "")
		_subs[i].add_theme_color_override("font_color", HT.PRICE if ok else HT.DIM)
		_titles[i].add_theme_color_override("font_color", HT.TEXT if ok else HT.DIM)
		_icons[i].modulate.a = 1.0 if ok else 0.45
		buttons[i].disabled = not ok
	_fit_cards()


func _fit_cards() -> void:
	var wide: float = CARD.x
	for body: Control in _bodies:
		wide = maxf(wide, body.get_combined_minimum_size().x)
	for b: Button in buttons:
		b.custom_minimum_size.x = wide


static func key_slot(event: InputEvent) -> int:
	return KEYS.find((event as InputEventKey).keycode) if event is InputEventKey else -1


static func holds_number_keys(tree: SceneTree) -> bool:
	var m: Node = tree.get_first_node_in_group(GROUP) if tree != null else null
	return m != null and (m as CanvasLayer).visible


func _input(event: InputEvent) -> void:
	var i: int = key_slot(event)
	if i < 0 or not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	if buttons[i].disabled:
		chosen.emit(i + 1)
	else:
		buttons[i].pressed.emit()
