extends Panel

const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const ChestArt := preload("res://scripts/chest_art.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const PixeloidBold: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const SHOP_ICON: Texture2D = preload("res://assets/ui/kit/hud_icon_shop.png")

const W := 210.0
const PLATE := Rect2(0.0, 0.0, 210.0, 45.0)
const ROW := Rect2(69.0, 57.0, 141.0, 39.0)
const H := 96.0
const ICON := 32.0
const CHEST_REGION := Rect2(3.0, 7.0, 27.0, 24.0)
const ROW_GAP := 3
const NUM_FS := 18
const NAME_FS := 32
const KEY_FS := 32
const KEY_SIDE := 33.0
const TIP_W := 456.0
const TIP_GAP := 9.0
const READY_PULSE_HZ := 0.9

var _plate: Button = null
var _icon: TextureRect = null
var _name_lbl: Label = null
var _key_box: PanelContainer = null
var _key_lbl: Label = null
var _timer_lbl: Label = null
var _row: HBoxContainer = null
var _wells: Dictionary = {}
var _sig: String = ""
var _ready_now: bool = false
var _t: float = 0.0
var _tip: PanelContainer = null


func _ready() -> void:
	name = "ShopConsole"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	size = Vector2(W, H)
	custom_minimum_size = size
	_plate = Button.new()
	_plate.name = "ShopPlate"
	_plate.focus_mode = Control.FOCUS_NONE
	HudTrayKit.style_plate_button(_plate)
	_place(_plate, PLATE)
	add_child(_plate)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 9.0
	hb.offset_right = -9.0
	hb.add_theme_constant_override("separation", 6)
	_plate.add_child(hb)
	_icon = TextureRect.new()
	_icon.texture = SHOP_ICON
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_icon)
	_name_lbl = Label.new()
	_name_lbl.text = tr("Dükkan")
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.add_theme_font_size_override("font_size", NAME_FS)
	hb.add_child(_name_lbl)
	_key_box = HudTooltip.make_keycap("", KEY_SIDE, KEY_FS)
	_key_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_key_lbl = _key_box.get_child(0) as Label
	hb.add_child(_key_box)
	_timer_lbl = Label.new()
	_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_override("font", PixeloidBold)
	_timer_lbl.add_theme_font_size_override("font_size", NUM_FS)
	_timer_lbl.add_theme_color_override("font_color", HudTheme.DIM)
	hb.add_child(_timer_lbl)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", ROW_GAP)
	_place(_row, ROW)
	add_child(_row)
	for kind: String in ["normal", "elite"]:
		_wells[kind] = _make_well(kind == "elite")
		_row.add_child((_wells[kind] as Dictionary)["box"])
	_plate.pressed.connect(_on_pressed)
	_plate.mouse_entered.connect(_open_tip)
	_plate.mouse_exited.connect(_close_tip)
	_refresh(true)


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	c.custom_minimum_size = r.size


func _make_well(elite: bool) -> Dictionary:
	var box := PanelContainer.new()
	box.name = "EliteChests" if elite else "Chests"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", HudTrayKit.well())
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	box.add_child(hb)
	var at := AtlasTexture.new()
	at.atlas = ChestArt.sheet(elite)
	at.region = Rect2(Vector2(ChestArt.FRAME_CLOSED * ChestArt.FRAME_PX, 0.0) + CHEST_REGION.position, CHEST_REGION.size)
	var tr_ := TextureRect.new()
	tr_.texture = at
	tr_.custom_minimum_size = CHEST_REGION.size
	tr_.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr_.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(tr_)
	var lb := Label.new()
	lb.name = "Count"
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_theme_font_override("font", PixeloidBold)
	lb.add_theme_font_size_override("font_size", NUM_FS)
	lb.add_theme_color_override("font_color", HudTheme.SOUL if elite else HudTheme.PRICE)
	hb.add_child(lb)
	return {"box": box, "count": lb}


func _main() -> Node:
	var m: Node = get_tree().current_scene if is_inside_tree() else null
	return m if m != null and m.has_method("shop_charge_left") else null


static func format_time(sec: float) -> String:
	var s: int = int(ceil(maxf(0.0, sec)))
	return "%d:%02d" % [s / 60, s % 60]


static func chest_counts() -> Vector2i:
	return Vector2i(GameManager.pending_chest_tiers.size(), int(GameManager.pending_elite_chests))


func _process(delta: float) -> void:
	_refresh(false)
	if _ready_now:
		_t += delta
		var k: float = 0.5 + 0.5 * sin(_t * TAU * READY_PULSE_HZ)
		_icon.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.25, 1.18, 1.05), k)
	if _tip != null and is_instance_valid(_tip):
		_place_tip()


func _refresh(force: bool) -> void:
	var m: Node = _main()
	var on: bool = m != null and bool(m.call("shop_enabled"))
	if visible != on:
		visible = on
	if not on:
		return
	var is_ready: bool = bool(m.call("shop_ready"))
	var left: float = float(m.call("shop_charge_left"))
	var counts: Vector2i = chest_counts()
	var key: String = GameManager.get_action_hint_label("shop")
	var sig: String = "%s|%d|%d|%d|%s" % [is_ready, int(ceil(left)), counts.x, counts.y, key]
	if sig == _sig and not force:
		return
	_sig = sig
	if is_ready != _ready_now:
		_ready_now = is_ready
		_t = 0.0
		_icon.modulate = Color.WHITE
	_name_lbl.add_theme_color_override("font_color", HudTheme.ACCENT if is_ready else HudTheme.DIM)
	_icon.self_modulate = Color.WHITE if is_ready else Color(1.0, 1.0, 1.0, 0.55)
	_key_box.visible = is_ready
	_key_lbl.text = key
	_timer_lbl.visible = not is_ready
	_timer_lbl.text = format_time(left)
	(_wells["normal"]["count"] as Label).text = "x%d" % counts.x
	(_wells["elite"]["count"] as Label).text = "x%d" % counts.y
	if _tip != null and is_instance_valid(_tip):
		_open_tip()


func _on_pressed() -> void:
	var m: Node = _main()
	if m != null:
		m.call("request_shop_stop")


func _tip_body() -> String:
	var m: Node = _main()
	var lines: Array = [tr("Her 3 dakikada bir dükkan hakkın dolar; hak birikmez.")]
	lines.append(tr("Açınca önce biriken sandıkların açılır, ardından dükkan gelir."))
	if m != null and not bool(m.call("shop_ready")):
		lines.append("[color=#%s]%s[/color]" % [HudTheme.DIM.to_html(false), tr("Hazır olmasına %s") % format_time(float(m.call("shop_charge_left")))])
	return "\n".join(lines)


func _open_tip() -> void:
	var rebuilding: bool = _tip != null and is_instance_valid(_tip)
	_close_tip()
	var layer: Node = get_parent()
	if layer == null:
		return
	_tip = HudTooltip.make_panel(TIP_W)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 9)
	_tip.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var t := HudTooltip.make_label(tr("DÜKKAN"), UIKit.FS_BODY, HudTheme.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(HudTooltip.make_keycap(GameManager.get_action_hint_label("shop")))
	v.add_child(HudTooltip.make_divider())
	var body: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT)
	body.text = _tip_body()
	v.add_child(body)
	layer.add_child(_tip)
	_place_tip()
	if not rebuilding:
		UiAnim.reveal(_tip, 0.0, 0.12)


func _place_tip() -> void:
	_tip.reset_size()
	var r: Rect2 = get_global_rect()
	_tip.global_position = Vector2(roundf(r.position.x), roundf(r.end.y + TIP_GAP))


func _close_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null


func _exit_tree() -> void:
	_close_tip()
