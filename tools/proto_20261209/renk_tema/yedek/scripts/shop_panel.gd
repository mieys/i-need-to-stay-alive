extends Control
class_name ShopPanel
const Loc := preload("res://scripts/localization.gd")

signal closed

const MAX_LEVELS := {
	"spray": 10,
	"dagger": 20, "fire_staff": 20, "lightning_staff": 20, "tabanca": 20, "tuftuf": 20, "tufek": 20, "arcane": 20, "yay": 20,
	"crossbow": 20, "boomerang": 20, "buz_asasi": 20, "fisek": 20, "pence": 20, "topuz": 20, "uzunkilic": 20,
}
const UPGRADE_NAMES := {
	"spray": "İtici Sprey",
	"dagger": "Bıçak", "fire_staff": "Ateş Asası", "lightning_staff": "Yıldırım Asası", "tabanca": "Tabanca",
	"tuftuf": "Zehir Asası", "tufek": "Tüfek", "arcane": "Arcane Asası", "yay": "Yay",
	"crossbow": "Arbalet", "boomerang": "Çakram", "buz_asasi": "Buz Asası", "fisek": "Dinamit",
	"pence": "Tırpan", "topuz": "Balyoz", "uzunkilic": "Uzunkılıç",
}

const WEAPON_ICON_TEXTURES := {
	"dagger": "res://assets/weapons/yeni/bicak.png",
	"fire_staff": "res://assets/weapons/yeni/fire_staff.png",
	"lightning_staff": "res://assets/weapons/yeni/yildirim_asasi.png",
	"tabanca": "res://assets/weapons/yeni/tabanca.png",
	"tuftuf": "res://assets/weapons/yeni/zehir_asasi.png",
	"tufek": "res://assets/weapons/yeni/tufek.png",
	"arcane": "res://assets/weapons/yeni/arcane.png",
	"yay": "res://assets/weapons/yeni/yay.png",
	"crossbow": "res://assets/weapons/yeni/arbalet.png",
	"boomerang": "res://assets/weapons/yeni/chakram.png",
	"buz_asasi": "res://assets/weapons/yeni/buz_asasi.png",
	"fisek": "res://assets/weapons/yeni/dinamit.png",
	"pence": "res://assets/weapons/yeni/tirpan.png",
	"topuz": "res://assets/weapons/yeni/topuz.png",
	"uzunkilic": "res://assets/weapons/yeni/uzunkilic.png",
}
const WEAPON_KEYS := ["dagger", "fire_staff", "lightning_staff", "tabanca", "tuftuf", "tufek", "arcane", "yay", "crossbow", "boomerang", "buz_asasi", "fisek", "pence", "topuz", "uzunkilic"]
const MAX_OWNED_WEAPONS := 3
const PRICE_LABEL_EXTRA_HEIGHT := 36.0

@onready var upgrade_slot_panels: Array = [
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/FireUpgradeRow,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/LightningUpgradeRow,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TabancaUpgradeRow,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TuftufUpgradeRow,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TufekUpgradeRow,
]
@onready var upgrade_slot_rows: Array = [
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/FireUpgradeRow/Inner/RowVBox/HBox,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/LightningUpgradeRow/Inner/RowVBox/HBox,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TabancaUpgradeRow/Inner/RowVBox/HBox,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TuftufUpgradeRow/Inner/RowVBox/HBox,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage/TufekUpgradeRow/Inner/RowVBox/HBox,
]

@onready var selectable_rows := {
	"spray": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/OtherPage/SprayRow, "kind": "upgrade"},
	"dagger": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/DaggerRow, "kind": "copy"},
	"fire_staff": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/FireRow, "kind": "copy"},
	"lightning_staff": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/LightningRow, "kind": "copy"},
	"tabanca": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/TabancaRow, "kind": "copy"},
	"tuftuf": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/TuftufRow, "kind": "copy"},
	"tufek": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/TufekRow, "kind": "copy"},
	"arcane": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/ArcaneRow, "kind": "copy"},
	"yay": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/YayRow, "kind": "copy"},
	"crossbow": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/CrossbowRow, "kind": "copy"},
	"boomerang": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/BoomerangRow, "kind": "copy"},
	"buz_asasi": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/BuzAsasiRow, "kind": "copy"},
	"fisek": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/FisekRow, "kind": "copy"},
	"pence": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/PenceRow, "kind": "copy"},
	"topuz": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/TopuzRow, "kind": "copy"},
	"uzunkilic": {"panel": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage/UzunkilicRow, "kind": "copy"},
}

var selected_key: String = ""

@onready var preview_panel: Control = $PreviewPanel
@onready var preview_name_label: Label = $PreviewPanel/PreviewNameLabel
@onready var preview_icon_holder: Control = $PreviewPanel/PreviewMargin/PreviewVBox/IconHolder
@onready var preview_status_label: Label = $PreviewPanel/PreviewMargin/PreviewVBox/StatusLabel
@onready var preview_desc_label: Label = $PreviewPanel/PreviewMargin/PreviewVBox/DescScroll/DescLabel
@onready var preview_buy_button: Button = $PreviewPanel/PreviewMargin/PreviewVBox/PreviewBuyButton

@onready var tab_bar: GridContainer = $Frame/Margin/VBox/Body/TabBar
@onready var pages := {
	"weapons": $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsPage,
	"other": $Frame/Margin/VBox/Body/Scroll/PagesVBox/OtherPage,
}
@onready var page_headers := {
	"weapons": [$Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsHeader, $Frame/Margin/VBox/Body/Scroll/PagesVBox/WeaponsDivider],
	"other": [$Frame/Margin/VBox/Body/Scroll/PagesVBox/OtherHeader, $Frame/Margin/VBox/Body/Scroll/PagesVBox/OtherDivider],
}
@onready var upgrades_page: GridContainer = $Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesPage
@onready var upgrade_header_nodes: Array[Control] = [
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesHeader,
	$Frame/Margin/VBox/Body/Scroll/PagesVBox/UpgradesDivider,
]

var _selected_row_style: StyleBoxFlat
var _card_normal_style: StyleBoxFlat

const PAL_WINDOW_BG := Color(0.47, 0.39, 0.23, 1.0)
const PAL_WINDOW_BORDER := Color(0.25, 0.15, 0.08, 1.0)
const PAL_HEADER_BG := Color(0.42, 0.28, 0.16, 1.0)
const PAL_HEADER_BORDER := Color(0.28, 0.17, 0.09, 1.0)
const PAL_CONTENT_BG := Color(0.23921569, 0.2, 0.14901961, 1.0)
const PAL_CONTENT_BORDER := Color(0.16862746, 0.13725491, 0.101960786, 1.0)
const PAL_ACCENT := Color(0.83, 0.56, 0.30, 1.0)

const OPEN_ANIM_DURATION := 0.2
const OPEN_ANIM_START_SCALE := 0.9
var _open_tween: Tween = null


const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
func _enter_tree() -> void:
	add_to_group(ReadingUiWatcher.GROUP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		_play_open_animation()


func _play_open_animation() -> void:
	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()
	modulate.a = 0.0
	scale = Vector2(OPEN_ANIM_START_SCALE, OPEN_ANIM_START_SCALE)
	_open_tween = create_tween()
	_open_tween.set_parallel(true)
	_open_tween.set_ease(Tween.EASE_OUT)
	_open_tween.set_trans(Tween.TRANS_CUBIC)
	_open_tween.tween_property(self, "modulate:a", 1.0, OPEN_ANIM_DURATION)
	_open_tween.tween_property(self, "scale", Vector2.ONE, OPEN_ANIM_DURATION)


static func _make_flat(bg: Color, border: Color, border_width: int, radius: int, with_shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = border_width
	sb.border_width_top = border_width
	sb.border_width_right = border_width
	sb.border_width_bottom = border_width
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	if with_shadow:
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(3, 4)
	return sb


const BUTTON_WOOD_TINT_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const BUTTON_WOOD_TINT_HOVER := Color(1.22, 1.14, 1.04, 1.0)
const BUTTON_WOOD_TINT_PRESSED := Color(0.72, 0.68, 0.64, 1.0)
const BUTTON_WOOD_TINT_DISABLED := Color(0.55, 0.55, 0.55, 0.75)
const BUTTON_WOOD_TINT_FOCUS := Color(1.4, 1.15, 0.6, 1.0)

static func _state_for_tint(tint: Color) -> String:
	if tint.is_equal_approx(BUTTON_WOOD_TINT_HOVER):
		return "hover"
	if tint.is_equal_approx(BUTTON_WOOD_TINT_PRESSED):
		return "pressed"
	if tint.is_equal_approx(BUTTON_WOOD_TINT_DISABLED):
		return "disabled"
	if tint.is_equal_approx(BUTTON_WOOD_TINT_FOCUS):
		return "focus"
	return "normal"


static func _make_wood_button_style(tint: Color = BUTTON_WOOD_TINT_NORMAL) -> StyleBoxTexture:
	return UIKit.button_style("wood", _state_for_tint(tint), false).duplicate() as StyleBoxTexture


static func _apply_wood_button_style(btn: Button) -> void:
	UIKit.style_button(btn, "wood", false)


static func _make_mini_wood_button_style(tint: Color = BUTTON_WOOD_TINT_NORMAL) -> StyleBoxTexture:
	return UIKit.button_style("wood", _state_for_tint(tint), true).duplicate() as StyleBoxTexture


static func _apply_mini_wood_button_style(btn: Button) -> void:
	UIKit.style_button(btn, "wood", true)


func _apply_inventory_palette() -> void:
	var window_style: StyleBoxFlat = _make_flat(PAL_WINDOW_BG, PAL_WINDOW_BORDER, 4, 28)
	for path: String in ["Frame/ContentBG", "PreviewPanel/PreviewBG"]:
		var bg: Panel = get_node_or_null(path) as Panel
		if bg:
			bg.self_modulate = Color(1, 1, 1, 1)
			bg.add_theme_stylebox_override("panel", window_style)

	var header_style := StyleBoxFlat.new()
	header_style.bg_color = PAL_HEADER_BG
	header_style.border_width_bottom = 4
	header_style.border_color = PAL_HEADER_BORDER
	header_style.corner_radius_top_left = 28
	header_style.corner_radius_top_right = 28
	header_style.shadow_color = Color(0, 0, 0, 0.35)
	header_style.shadow_size = 2
	header_style.shadow_offset = Vector2(3, 4)
	for path: String in ["Frame/HeaderBG", "PreviewPanel/PreviewHeaderBG"]:
		var header: Panel = get_node_or_null(path) as Panel
		if header:
			header.self_modulate = Color(1, 1, 1, 1)
			header.add_theme_stylebox_override("panel", header_style)

	var sidebar: Panel = get_node_or_null("Frame/SidebarBG") as Panel
	if sidebar:
		var sidebar_style := StyleBoxFlat.new()
		sidebar_style.bg_color = PAL_CONTENT_BG
		sidebar_style.border_width_right = 2
		sidebar_style.border_width_bottom = 2
		sidebar_style.border_color = PAL_CONTENT_BORDER
		sidebar_style.corner_radius_bottom_left = 12
		sidebar_style.shadow_color = Color(0, 0, 0, 0.35)
		sidebar_style.shadow_size = 2
		sidebar_style.shadow_offset = Vector2(3, 4)
		sidebar.self_modulate = Color(1, 1, 1, 1)
		sidebar.add_theme_stylebox_override("panel", sidebar_style)

	var desc_scroll: ScrollContainer = get_node_or_null(
		"PreviewPanel/PreviewMargin/PreviewVBox/DescScroll") as ScrollContainer
	if desc_scroll:
		var desc_style := _make_flat(PAL_CONTENT_BG, PAL_CONTENT_BORDER, 2, 12)
		desc_style.content_margin_left = 8.0
		desc_style.content_margin_right = 8.0
		desc_style.content_margin_top = 6.0
		desc_style.content_margin_bottom = 6.0
		desc_scroll.add_theme_stylebox_override("panel", desc_style)
		var desc_label: Label = desc_scroll.get_node_or_null("DescLabel") as Label
		if desc_label:
			desc_label.add_theme_color_override("font_color", Color(0.96, 0.89, 0.74, 1))

	var scroll: ScrollContainer = get_node_or_null("Frame/Margin/VBox/Body/Scroll") as ScrollContainer
	if scroll:
		var scroll_style := StyleBoxFlat.new()
		scroll_style.bg_color = PAL_CONTENT_BG
		scroll_style.border_width_left = 2
		scroll_style.border_width_top = 2
		scroll_style.border_width_right = 0
		scroll_style.border_width_bottom = 0
		scroll_style.border_color = PAL_CONTENT_BORDER
		scroll_style.corner_radius_bottom_right = 12
		scroll_style.shadow_color = Color(0, 0, 0, 0.35)
		scroll_style.shadow_size = 2
		scroll_style.shadow_offset = Vector2(3, 4)
		scroll_style.content_margin_left = 12.0
		scroll_style.content_margin_right = 16.0
		scroll_style.content_margin_top = 14.0
		scroll_style.content_margin_bottom = 14.0
		scroll.add_theme_stylebox_override("panel", scroll_style)

	var margin_node: MarginContainer = get_node_or_null("Frame/Margin") as MarginContainer
	if margin_node:
		margin_node.add_theme_constant_override("margin_bottom", 0)
		margin_node.add_theme_constant_override("margin_top", 15)

	var vbox_node: VBoxContainer = get_node_or_null("Frame/Margin/VBox") as VBoxContainer
	if vbox_node:
		vbox_node.add_theme_constant_override("separation", 15)

	var body_node: HBoxContainer = get_node_or_null("Frame/Margin/VBox/Body") as HBoxContainer
	if body_node:
		body_node.add_theme_constant_override("separation", 20)

	var status_label: Label = get_node_or_null(
		"PreviewPanel/PreviewMargin/PreviewVBox/StatusLabel") as Label
	if status_label:
		status_label.add_theme_color_override("font_color", Color(0.96, 0.89, 0.74, 1))

	var buy_buttons: Array[Button] = []
	var preview_buy: Button = get_node_or_null(
		"PreviewPanel/PreviewMargin/PreviewVBox/PreviewBuyButton") as Button
	if preview_buy:
		buy_buttons.append(preview_buy)
	var preview_sell: Button = get_node_or_null(
		"PreviewPanel/PreviewMargin/PreviewVBox/PreviewSellButton") as Button
	if preview_sell:
		buy_buttons.append(preview_sell)
	for row: Node in upgrade_slot_rows:
		var up_btn: Button = row.get_node_or_null("UpgradeButton") as Button
		if up_btn:
			buy_buttons.append(up_btn)
	for btn: Button in buy_buttons:
		_apply_wood_button_style(btn)

	var bar: Node = get_node_or_null("Frame/Margin/VBox/Body/TabBar")
	if bar:
		for child: Node in bar.get_children():
			if child is Button:
				var tab: Button = child
				tab.add_theme_stylebox_override("normal", _make_mini_wood_button_style(BUTTON_WOOD_TINT_NORMAL))
				tab.add_theme_stylebox_override("hover", _make_mini_wood_button_style(BUTTON_WOOD_TINT_HOVER))
				tab.add_theme_stylebox_override("pressed", _make_mini_wood_button_style(BUTTON_WOOD_TINT_PRESSED))
				tab.add_theme_stylebox_override("focus", _make_mini_wood_button_style(BUTTON_WOOD_TINT_PRESSED))


var _ready_done := false

func _ready() -> void:
	if _ready_done:
		return
	_ready_done = true
	GameManager.register_blocking_panel(self)
	pivot_offset = size * 0.5
	_selected_row_style = _make_flat(Color(0.42, 0.33, 0.24, 1.0), PAL_ACCENT, 4, 16)
	_card_normal_style = _make_flat(Color(0.34, 0.27, 0.20, 1.0), Color(0.18, 0.12, 0.07, 1.0), 3, 16)
	_apply_inventory_palette()

	for items_path in ["Frame/Margin/VBox/Body/TabBar/ItemsTab", "Frame/Margin/VBox/Body/Scroll/PagesVBox/ItemsPage",
			"Frame/Margin/VBox/Body/Scroll/PagesVBox/ItemsHeader", "Frame/Margin/VBox/Body/Scroll/PagesVBox/ItemsDivider"]:
		var items_node: Control = get_node_or_null(items_path) as Control
		if items_node:
			items_node.visible = false
			if items_node is Button:
				(items_node as Button).disabled = true
	var production_tab: Button = get_node_or_null("Frame/Margin/VBox/Body/TabBar/ProductionTab") as Button
	if production_tab:
		production_tab.visible = false
		production_tab.disabled = true
	var production_page: Control = get_node_or_null("Frame/Margin/VBox/Body/Scroll/PagesVBox/ProductionPage") as Control
	if production_page:
		production_page.visible = false
	var production_header: Control = get_node_or_null("Frame/Margin/VBox/Body/Scroll/PagesVBox/ProductionHeader") as Control
	if production_header:
		production_header.visible = false
	var production_divider: Control = get_node_or_null("Frame/Margin/VBox/Body/Scroll/PagesVBox/ProductionDivider") as Control
	if production_divider:
		production_divider.visible = false

	for key: String in page_headers:
		var header_label: Label = page_headers[key][0] as Label
		header_label.add_theme_color_override("font_color", Color(0.96, 0.89, 0.74, 1))
		header_label.add_theme_font_size_override("font_size", 20)
		header_label.custom_minimum_size = Vector2(0, 32)
		header_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var upgrades_header_label: Label = upgrade_header_nodes[0] as Label
	upgrades_header_label.custom_minimum_size = Vector2(0, 32)
	upgrades_header_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	UISound.connect_all_buttons(self)
	ShopPanel._apply_mini_wood_button_style($Frame/Margin/VBox/TitleBar/CloseButton)
	$Frame/Margin/VBox/TitleBar/CloseButton.pressed.connect(_on_close_pressed)

	for key in selectable_rows:
		var entry: Dictionary = selectable_rows[key]
		var panel: PanelContainer = entry["panel"]
		var row_name_label: Label = panel.get_node_or_null("Inner/RowVBox/HBox/NameLabel") as Label
		if row_name_label:
			if entry.get("kind") == "item":
				row_name_label.text = Items.get_def(key).get("name", key.capitalize())
			else:
				row_name_label.text = UPGRADE_NAMES.get(key, key)
		panel.gui_input.connect(_on_row_gui_input.bind(key))

		panel.set_meta("description", panel.tooltip_text)
		panel.tooltip_text = ""

		if entry.get("kind") == "item":
			var icon_node = panel.get_node_or_null("Inner/RowVBox/HBox/Icon")
			if icon_node:
				if "item_key" in icon_node:
					icon_node.item_key = key
				icon_node.modulate = Color(1, 1, 1, 1)
		elif entry.get("kind") == "copy":
			var icon_node = panel.get_node_or_null("Inner/RowVBox/HBox/Icon")
			if icon_node and icon_node is TextureRect:
				var tex_path = WEAPON_ICON_TEXTURES.get(key)
				if tex_path != "":
					icon_node.texture = load(tex_path) as Texture2D

		var row_vbox: VBoxContainer = panel.get_node("Inner/RowVBox")
		var price_label := Label.new()
		price_label.name = "PriceLabel"
		price_label.custom_minimum_size = Vector2(104, 27)
		price_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_label.clip_text = true
		price_label.add_theme_font_size_override("font_size", 21)
		price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
		row_vbox.add_child(price_label)
		entry["price_label"] = price_label
		panel.custom_minimum_size.y += PRICE_LABEL_EXTRA_HEIGHT
	preview_buy_button.pressed.connect(_on_buy_bar_pressed)

	for i in range(upgrade_slot_rows.size()):
		upgrade_slot_rows[i].get_node("UpgradeButton").pressed.connect(_on_upgrade_weapon.bind(i))
		upgrade_slot_rows[i].get_node("SellButton").pressed.connect(_on_sell_weapon.bind(i))

	$Frame/Margin/VBox/Body/TabBar/AllTab.pressed.connect(_on_tab_selected.bind("all"))
	$Frame/Margin/VBox/Body/TabBar/WeaponsTab.pressed.connect(_on_tab_selected.bind("weapons"))
	$Frame/Margin/VBox/Body/TabBar/ProductionTab.pressed.connect(_on_tab_selected.bind("production"))
	$Frame/Margin/VBox/Body/TabBar/OtherTab.pressed.connect(_on_tab_selected.bind("other"))
	$Frame/Margin/VBox/Body/TabBar/UpgradesTab.pressed.connect(_on_tab_selected.bind("upgrades"))
	$Frame/Margin/VBox/Body/TabBar/ItemsTab.pressed.connect(_on_tab_selected.bind("items"))

	_on_tab_selected("all")
	_refresh()


func _on_close_pressed() -> void:
	$AnimHelper.close_shop()
	closed.emit()


func _on_row_gui_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected_key = key
		_refresh()


func _on_buy_bar_pressed() -> void:
	if selected_key == "" or not selectable_rows.has(selected_key):
		return
	var kind: String = selectable_rows[selected_key]["kind"]
	if kind == "upgrade":
		_on_buy_upgrade(selected_key)
	elif kind == "item":
		_on_buy_item(selected_key)
	else:
		_on_buy_copy(selected_key)


func _on_tab_selected(category: String) -> void:
	for key in pages:
		var page_visible: bool = category == "all" or key == category
		pages[key].visible = page_visible
		var show_header: bool = category == "all" or key == category
		for header_node: Control in page_headers[key]:
			header_node.visible = show_header
	upgrades_page.visible = category == "upgrades"
	for header_node: Control in upgrade_header_nodes:
		header_node.visible = category == "upgrades"


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_refresh_price_labels()
	if visible and Input.is_action_just_pressed("ui_cancel"):
		_on_close_pressed()


func _refresh_price_labels() -> void:
	for key in selectable_rows:
		var entry: Dictionary = selectable_rows[key]
		var price_label: Label = entry.get("price_label")
		if price_label:
			price_label.text = _display_cost_text(key)


func _display_cost_text(key: String) -> String:
	var entry: Dictionary = selectable_rows[key]
	var kind: String = entry["kind"]
	if kind == "upgrade":
		var level: int = int(GameManager.get(key + "_level"))
		var max_level: int = MAX_LEVELS[key]
		if level >= max_level:
			return "MAX"
		return Loc.t("%d Altın") % _upgrade_cost(key, level + 1)
	elif kind == "item":
		var owned_count: int = _item_count_owned(key)
		var slot_max: int = _max_item_slots()
		if GameManager.owned_items.size() >= slot_max:
			return "DOLU"
		return Loc.t("%d Altın") % _item_cost(key, owned_count + 1)
	else:
		if GameManager.owned_weapons.size() >= _max_owned_weapons():
			return "DOLU"
		return Loc.t("%d Altın") % _copy_cost(key, GameManager.owned_weapons.size() + 1)


const DEBUG_ALL_COSTS_ONE := false

const WEAPON_UPGRADE_COST_EXPONENT := 0.5
const WEAPON_UPGRADE_COST_MULT := 0.167

const LEVEL_SCALE_TO_OLD_100 := 5.0

static func _get_max_level(item: String) -> int:
	return MAX_LEVELS.get(item, 100)

static func _weapon_upgrade_cost(base: int, next_level: int) -> int:
	return int(round(base * pow(float(next_level) * LEVEL_SCALE_TO_OLD_100, WEAPON_UPGRADE_COST_EXPONENT) * WEAPON_UPGRADE_COST_MULT))

static func _upgrade_cost(item: String, next_level: int) -> int:
	return GameManager.apply_shop_discount(_upgrade_cost_raw(item, next_level))


static func _upgrade_cost_raw(item: String, next_level: int) -> int:
	if DEBUG_ALL_COSTS_ONE:
		return 1
	match item:
		"spray":
			return 15 * next_level * next_level
		"dagger":
			return _weapon_upgrade_cost(60, next_level)
		"fire_staff":
			return _weapon_upgrade_cost(80, next_level)
		"lightning_staff":
			return _weapon_upgrade_cost(120, next_level)
		"tabanca":
			return _weapon_upgrade_cost(100, next_level)
		"tuftuf":
			return _weapon_upgrade_cost(90, next_level)
		"tufek":
			return _weapon_upgrade_cost(100, next_level)
		"arcane":
			return _weapon_upgrade_cost(110, next_level)
		"yay":
			return _weapon_upgrade_cost(100, next_level)
		"crossbow":
			return _weapon_upgrade_cost(100, next_level)
		"boomerang":
			return _weapon_upgrade_cost(110, next_level)
		"buz_asasi":
			return _weapon_upgrade_cost(95, next_level)
		"fisek":
			return _weapon_upgrade_cost(120, next_level)
		"pence":
			return _weapon_upgrade_cost(90, next_level)
		"topuz":
			return _weapon_upgrade_cost(105, next_level)
		"uzunkilic":
			return _weapon_upgrade_cost(100, next_level)
	return next_level


const SECOND_WEAPON_COST := 30
const LATER_WEAPON_COST := 80
static func _copy_cost(_item: String, next_total_count: int) -> int:
	return GameManager.apply_shop_discount(_copy_cost_raw(_item, next_total_count))


static func _copy_cost_raw(_item: String, next_total_count: int) -> int:
	if DEBUG_ALL_COSTS_ONE:
		return 1
	if next_total_count <= 2:
		return SECOND_WEAPON_COST
	return LATER_WEAPON_COST


func _item_count_owned(key: String) -> int:
	var n := 0
	for entry in GameManager.owned_items:
		if entry.get("key", "") == key:
			n += 1
	return n


static func _item_cost(item: String, next_count: int) -> int:
	return GameManager.apply_shop_discount(_item_cost_raw(item, next_count))


static func _item_cost_raw(item: String, next_count: int) -> int:
	if DEBUG_ALL_COSTS_ONE:
		return 1
	var base: int = int(Items.get_def(item).get("cost_base", 50))
	return base * next_count * next_count


func _max_item_slots() -> int:
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_max_item_slots"):
		return player.get_max_item_slots()
	return 0


func _on_buy_item(item: String) -> void:
	if GameManager.owned_items.size() >= _max_item_slots():
		return
	var count: int = _item_count_owned(item)
	var cost: int = _item_cost(item, count + 1)
	if GameManager.gold < cost:
		return

	var player = get_tree().get_first_node_in_group("player")
	if not player or not player.has_method("buy_item") or not player.buy_item(item):
		return

	GameManager.spend_shop_gold(cost)

	_refresh()


func _on_buy_upgrade(item: String) -> void:
	if not MAX_LEVELS.has(item):
		return
	var level_prop := item + "_level"
	var current: int = GameManager.get(level_prop)
	var max_level: int = MAX_LEVELS[item]
	if current >= max_level:
		return
	var next_level: int = current + 1
	var cost: int = _upgrade_cost(item, next_level)
	if GameManager.gold < cost:
		return
	GameManager.spend_shop_gold(cost)
	GameManager.set(level_prop, next_level)

	_refresh()


func _count_owned(key: String) -> int:
	var n := 0
	for entry in GameManager.owned_weapons:
		if entry.get("key", "") == key:
			n += 1
	return n


func _max_owned_weapons() -> int:
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_max_owned_weapons"):
		return player.get_max_owned_weapons()
	return MAX_OWNED_WEAPONS


func _on_buy_copy(item: String) -> void:
	if GameManager.owned_weapons.size() >= _max_owned_weapons() or GameManager.owns_weapon(item):
		return
	var cost: int = _copy_cost(item, GameManager.owned_weapons.size() + 1)
	if GameManager.gold < cost:
		return
	GameManager.spend_shop_gold(cost)
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(item, 1, cost))

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("buy_weapon_copy"):
		player.buy_weapon_copy(item, 1)

	_refresh()


func _on_upgrade_weapon(index: int) -> void:
	if index < 0 or index >= GameManager.owned_weapons.size():
		return
	var entry: Dictionary = GameManager.owned_weapons[index]
	var key: String = entry.get("key", "")
	var level: int = entry.get("level", 1)
	var max_level: int = MAX_LEVELS[key]
	if level >= max_level:
		return
	var next_level: int = level + 1
	var cost: int = _upgrade_cost(key, next_level)
	if GameManager.gold < cost:
		return
	GameManager.spend_shop_gold(cost)
	entry["level"] = next_level
	entry["spent"] = int(entry.get("spent", 0)) + cost
	GameManager.owned_weapons[index] = entry

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_owned_weapon_level"):
		player.set_owned_weapon_level(index, next_level)

	_refresh()


func _on_sell_weapon(index: int) -> void:
	if index < 0 or index >= GameManager.owned_weapons.size():
		return
	var entry: Dictionary = GameManager.owned_weapons[index]
	var refund: int = EnchantDefs.sell_refund_gold(entry)
	var shard_refund: int = EnchantDefs.sell_refund_shards(entry)

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("remove_owned_weapon"):
		player.remove_owned_weapon(index)

	GameManager.owned_weapons.remove_at(index)
	GameManager.gold += refund
	GameManager.add_weapon_shards(shard_refund)

	_refresh()


func _refresh() -> void:
	_refresh_selection_highlight()
	_refresh_preview()
	_refresh_upgrade_page()


func _refresh_selection_highlight() -> void:
	for key in selectable_rows:
		var panel: PanelContainer = selectable_rows[key]["panel"]
		if key == selected_key:
			panel.self_modulate = Color(1, 1, 1, 1)
			panel.add_theme_stylebox_override("panel", _selected_row_style)
		else:
			panel.self_modulate = Color(1, 1, 1, 1)
			panel.add_theme_stylebox_override("panel", _card_normal_style)


func _refresh_preview() -> void:
	if selected_key == "" or not selectable_rows.has(selected_key):
		preview_panel.visible = false
		return

	preview_panel.visible = true
	var entry: Dictionary = selectable_rows[selected_key]
	var row_panel: PanelContainer = entry["panel"]
	var kind: String = entry["kind"]

	if kind == "item":
		preview_name_label.text = Items.get_def(selected_key).get("name", selected_key.capitalize())
	else:
		preview_name_label.text = UPGRADE_NAMES.get(selected_key, selected_key)

	if kind == "item":
		preview_desc_label.text = Items.get_def(selected_key).get("desc", "")
	else:
		preview_desc_label.text = str(row_panel.get_meta("description", ""))

	for child in preview_icon_holder.get_children():
		child.queue_free()
	var src_icon: Control = row_panel.get_node("Inner/RowVBox/HBox/Icon")
	var big_icon: Control = src_icon.duplicate()
	if "item_key" in src_icon and "item_key" in big_icon:
		big_icon.item_key = src_icon.item_key
	big_icon.anchor_left = 0.5
	big_icon.anchor_right = 0.5
	big_icon.anchor_top = 0.5
	big_icon.anchor_bottom = 0.5
	big_icon.offset_left = -70.0
	big_icon.offset_right = 70.0
	big_icon.offset_top = -70.0
	big_icon.offset_bottom = 70.0
	big_icon.custom_minimum_size = Vector2(140, 140)
	preview_icon_holder.add_child(big_icon)

	if kind == "upgrade":
		var level: int = GameManager.get(selected_key + "_level")
		var max_level: int = MAX_LEVELS[selected_key]
		preview_status_label.text = Loc.t("Seviye: %d/%d") % [level, max_level]

		if level >= max_level:
			preview_buy_button.text = "MAX"
			preview_buy_button.disabled = true
		else:
			var cost: int = _upgrade_cost(selected_key, level + 1)
			preview_buy_button.text = Loc.t("Satın Al (%d)") % cost
			preview_buy_button.disabled = GameManager.gold < cost
	elif kind == "item":
		var owned_count: int = _item_count_owned(selected_key)
		var slot_max: int = _max_item_slots()
		preview_status_label.text = Loc.t("Sahip: %d  Slot: %d/%d") % [owned_count, GameManager.owned_items.size(), slot_max]
		if GameManager.owned_items.size() >= slot_max:
			preview_buy_button.text = "DOLU"
			preview_buy_button.disabled = true
		else:
			var cost: int = _item_cost(selected_key, owned_count + 1)
			preview_buy_button.text = Loc.t("Satın Al (%d)") % cost
			preview_buy_button.disabled = GameManager.gold < cost
	else:
		var count: int = _count_owned(selected_key)
		preview_status_label.text = Loc.t("Sahip olunan: %d") % count
		if GameManager.owned_weapons.size() >= _max_owned_weapons():
			preview_buy_button.text = "DOLU"
			preview_buy_button.disabled = true
		else:
			var cost: int = _copy_cost(selected_key, GameManager.owned_weapons.size() + 1)
			preview_buy_button.text = Loc.t("Satın Al (%d)") % cost
			preview_buy_button.disabled = GameManager.gold < cost


func _refresh_upgrade_page() -> void:
	for i in range(upgrade_slot_panels.size()):
		var panel: PanelContainer = upgrade_slot_panels[i]
		if i >= GameManager.owned_weapons.size():
			panel.visible = false
			continue
		panel.visible = true

		var entry: Dictionary = GameManager.owned_weapons[i]
		var key: String = entry.get("key", "")
		var level: int = entry.get("level", 1)
		var max_level: int = MAX_LEVELS.get(key, 10)
		var row: VBoxContainer = upgrade_slot_rows[i]

		var icon: TextureRect = row.get_node("Icon")
		var tex_path = WEAPON_ICON_TEXTURES.get(key)
		if tex_path is String:
			icon.texture = load(tex_path) as Texture2D
		else:
			icon.texture = tex_path

		var name_label: Label = row.get_node("NameLabel")
		name_label.text = Loc.t("%s Lv%d/%d") % [UPGRADE_NAMES.get(key, key), level, max_level]

		var upgrade_button: Button = row.get_node("UpgradeButton")
		if level >= max_level:
			upgrade_button.text = "MAX"
			upgrade_button.disabled = true
		else:
			var cost: int = _upgrade_cost(key, level + 1)
			upgrade_button.text = str(cost)
			upgrade_button.disabled = GameManager.gold < cost
		_apply_wood_button_style(upgrade_button)

		var sell_button: Button = row.get_node("SellButton")
		var refund: int = EnchantDefs.sell_refund_gold(entry)
		var shard_refund: int = EnchantDefs.sell_refund_shards(entry)
		sell_button.disabled = false
		sell_button.text = Loc.t("Sat (%d)") % refund
		sell_button.tooltip_text = (Loc.t("Satınca +%d Silah Parçacığı da geri gelir") % shard_refund) if shard_refund > 0 else ""
		_apply_wood_button_style(sell_button)
