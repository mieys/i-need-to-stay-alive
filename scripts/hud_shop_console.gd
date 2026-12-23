extends Panel

const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const CellScript := preload("res://scripts/hud_console_cell.gd")
const ChestArt := preload("res://scripts/chest_art.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const PixeloidBold: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const SHOP_ICON: Texture2D = preload("res://assets/ui/kit/hud_icon_scale.png")

const SIZE := Vector2(309.0, 93.0)
const WELL_CHEST := Rect2(180.0, 54.0, 63.0, 39.0)
const WELL_ELITE := Rect2(246.0, 54.0, 63.0, 39.0)
const ICON_PX := 3.0
const ICON_Y := 33.0
const CHEST_REGION := Rect2(3.0, 7.0, 27.0, 24.0)
const EMPTY_TINT := Color(0.5, 0.47, 0.45)
const NUM_FS := 18
const TIP_W := 456.0
const GLOW_SPEED := 5.6
const HOP_SPEED := 4.2
const HOP_PX := 5.0

var _plate: Button = null
var _cell: Control = null
var _wells: Dictionary = {}
var _sig: String = ""
var _ready_now: bool = false
var _t: float = 0.0
var _tip: PanelContainer = null


func _ready() -> void:
	name = "ShopConsole"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	size = SIZE
	custom_minimum_size = size
	_plate = Button.new()
	_plate.name = "ShopPlate"
	_place(_plate, Rect2(Vector2.ZERO, CellScript.SIZE))
	add_child(_plate)
	_cell = CellScript.attach(_plate, SHOP_ICON, ICON_PX, ICON_Y)
	for kind: String in ["normal", "elite"]:
		_wells[kind] = _make_well(kind == "elite")
		var box: Control = (_wells[kind] as Dictionary)["box"]
		add_child(box)
	_plate.pressed.connect(_on_pressed)
	_plate.mouse_entered.connect(_open_tip)
	_plate.mouse_exited.connect(_close_tip)
	_refresh(true)
	_place_wells()
	_place_wells.call_deferred()


func _place_wells() -> void:
	_place((_wells["normal"] as Dictionary)["box"], WELL_CHEST)
	_place((_wells["elite"] as Dictionary)["box"], WELL_ELITE)


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	c.custom_minimum_size = r.size


func _make_well(elite: bool) -> Dictionary:
	var box := PanelContainer.new()
	box.name = "EliteChests" if elite else "Chests"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", HudTrayKit.well(6.0))
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 6)
	box.add_child(hb)
	var at := AtlasTexture.new()
	at.atlas = ChestArt.sheet(elite)
	at.region = Rect2(Vector2(ChestArt.FRAME_CLOSED * ChestArt.FRAME_PX, 0.0) + CHEST_REGION.position, CHEST_REGION.size)
	var tr_ := TextureRect.new()
	tr_.name = "Icon"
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
	hb.add_child(lb)
	return {"box": box, "count": lb, "icon": tr_, "color": HudTheme.SOUL if elite else HudTheme.PRICE}


static func show_count(lb: Label, ic: CanvasItem, n: int, col: Color) -> void:
	lb.text = str(n)
	lb.add_theme_color_override("font_color", col if n > 0 else HudTheme.DIM)
	if ic != null:
		ic.self_modulate = Color.WHITE if n > 0 else EMPTY_TINT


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
		_cell.call("set_ready_fx", 0.5 + 0.5 * sin(_t * GLOW_SPEED), maxf(0.0, sin(_t * HOP_SPEED)) * HOP_PX)
	if _tip != null and is_instance_valid(_tip):
		_cell.call("place_tip", _tip)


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
	if is_ready != _ready_now or force:
		_ready_now = is_ready
		_t = 0.0
		_cell.call("set_ready_fx", 0.0 if is_ready else -1.0, 0.0)
	_cell.call("set_charge", -1.0 if is_ready else float(m.call("shop_charge_ratio")))
	if is_ready:
		_cell.call("set_plate", key, false)
	else:
		_cell.call("set_plate", format_time(left), true, CellScript.TIME_W)
	for pair: Array in [["normal", counts.x], ["elite", counts.y]]:
		var w: Dictionary = _wells[pair[0]]
		show_count(w["count"], w["icon"], int(pair[1]), w["color"])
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
	_tip = CellScript.make_tip(tr("DÜKKAN"), GameManager.get_action_hint_label("shop"), _tip_body(), TIP_W)
	layer.add_child(_tip)
	_cell.call("place_tip", _tip)
	if not rebuilding:
		UiAnim.reveal(_tip, 0.0, 0.12)


func _close_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null


func _exit_tree() -> void:
	_close_tip()
