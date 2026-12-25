extends CanvasLayer
const Loc := preload("res://scripts/localization.gd")

@onready var health_bar = $CharacterCluster/HealthBar
@onready var item_shield_bar = $CharacterCluster/ShieldBar
@onready var health_value_label: Label = $CharacterCluster/HealthValueLabel
@onready var shield_value_label: Label = $CharacterCluster/ShieldValueLabel
@onready var level_label: Label = $CharacterCluster/LevelLabel
@onready var portrait: TextureRect = $CharacterCluster/PortraitClip/Portrait
@onready var xp_bar: Control = $XPBar
@onready var skill_icon = $SkillBar/SkillIcon
@onready var passive_icon = $SkillBar/PassiveIcon
@onready var skill2_icon = $SkillBar/Skill2Icon
var skill3_icon = null
var _buyucu_variation_icon_cache: Dictionary = {}

func _cached_texture(path: String) -> Texture2D:
	var cached: Variant = _buyucu_variation_icon_cache.get(path)
	if cached != null:
		return cached
	var tex: Texture2D = load(path)
	if tex:
		_buyucu_variation_icon_cache[path] = tex
	return tex
var spirit_icon = null
const SPIRIT_ICON_SCALE := 1.0
const ABILITY_GROUP_GAP := 22.0
const SPIRIT_ICON_BASE_SIZE := 52.0
const ABILITY_ICON_GAP := 12.0
const SPIRIT_ICON_GAP := ABILITY_ICON_GAP
const SPIRIT_FRAME_TINT := Color(1, 1, 1, 1)
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")
var ability_bar_frame: Panel = null
const ABILITY_BAR_FRAME_PAD := 16.0
var status_bar: Control = null
var status_buff_row: HBoxContainer = null
var status_debuff_row: HBoxContainer = null
const StatusEffectBadgeScene: PackedScene = preload("res://scenes/status_effect_badge.tscn")
@onready var shop_panel = $ShopPanel
@onready var revive_hearts = $ReviveHearts
@onready var gold_indicator: Control = $GoldIndicator
@onready var gold_indicator_label: Label = $GoldIndicator/GoldMargin/GoldHBox/Label
@onready var fps_label: Label = $FpsLabel
var _fps_update_timer: float = 0.0
@onready var envanter_toggle_button: Button = $EnvanterToggleButton
@onready var stats_panel_instance = $StatsPanelInstance
@onready var inventory_panel_instance = $InventoryPanelInstance
var player: Node = null


func _connect_once(sig: Signal, callable: Callable) -> void:
	if not sig.is_connected(callable):
		sig.connect(callable)


func _ready() -> void:
	visible = true ## main.tscn'de gizli: editörde haritanın üstünü kapatmasın
	UiHideScript.mark_layer(self)
	UISound.connect_all_buttons(self)
	UISound.apply_wood_buttons(self)
	_setup_debug_mode()
	if passive_icon:
		passive_icon.frame_border = 4.0
	if is_inside_tree():
		player = get_tree().get_first_node_in_group("player")
	item_shield_bar.visible = true
	shield_value_label.visible = true
	item_shield_bar.max_value = 1.0
	item_shield_bar.value = 0.0
	item_shield_bar.tint_progress = Color(0.24, 0.59, 0.91)
	shield_value_label.text = "0/0"
	if player:
		update_health(player.health, player.max_health)
		skill_icon.skill_id = player.get_skill_character_id()
		if player.has_signal("item_shield_changed"):
			player.item_shield_changed.connect(_on_item_shield_changed)
	_create_skill3_icon()
	_create_spirit_icon()
	_create_ability_bar_frame()
	_create_status_bar()
	_create_player_dock()
	_setup_ability_icons()
	_setup_portrait()
	_layout_bar_kit()
	_setup_revive_display()
	_layout_shop_inventory_buttons()
	_style_envanter_and_gold_buttons()
	_create_gold_gain_popup()
	_create_soul_tab()
	_setup_key_label_sync()
	if is_inside_tree() and not has_node("PartyPanelLayer"):
		var party_layer := CanvasLayer.new()
		party_layer.name = "PartyPanelLayer"
		party_layer.layer = 96
		party_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		UiHideScript.mark_layer(party_layer)
		add_child(party_layer)
		var party_panel := Control.new()
		party_panel.name = "PartyPanel"
		party_panel.set_script(preload("res://scripts/party_panel.gd"))
		party_layer.add_child(party_panel)
		if inventory_panel_instance and is_instance_valid(inventory_panel_instance):
			inventory_panel_instance.reparent(party_layer)
	_connect_once(envanter_toggle_button.pressed, _on_envanter_toggle)
	_connect_once(shop_panel.closed, _on_shop_closed)
	_connect_once(inventory_panel_instance.closed, _on_envanter_closed)
	GameManager.register_blocking_panel(inventory_panel_instance)
	_create_chat_ui()
	_create_shop_console()
	_create_evo_upgrade()
	_register_ui_opacity()
	_setup_mobile_hud()


const ShopConsoleScript := preload("res://scripts/hud_shop_console.gd")
const EvoUpgradeScript := preload("res://scripts/hud_evo_upgrade.gd")
var shop_console: Panel = null
var evo_upgrade: Control = null


func _create_shop_console() -> void:
	if MobileUIScript.enabled or is_instance_valid(shop_console):
		return
	shop_console = ShopConsoleScript.new()
	add_child(shop_console)
	_place_shop_console()


func _place_shop_console() -> void:
	if not is_instance_valid(shop_console) or not is_instance_valid(_left_console):
		return
	shop_console.set_anchors_preset(Control.PRESET_TOP_LEFT)
	shop_console.position = (_left_console.position + CONSOLE_SHOP).round()
	_position_debug_button()


func _create_evo_upgrade() -> void:
	if MobileUIScript.enabled or is_instance_valid(evo_upgrade):
		return
	evo_upgrade = EvoUpgradeScript.new()
	evo_upgrade.setup({"skill": skill_icon, "skill2": skill2_icon, "skill3": skill3_icon})
	add_child(evo_upgrade)


const UI_OPACITY_NODES: Array[String] = ["BottomBar", "CharacterCluster", "SkillBar", "GoldIndicator", "MinimapControl",
	"ReviveHearts", "XPBar", "EnvanterToggleButton", "FpsLabel", "PartyPanelLayer/PartyPanel",
	"DockFrame", "DockDivider", "DockPet", "ShopConsole", "EvoUpgrade"]


func _register_ui_opacity() -> void:
	for path: String in UI_OPACITY_NODES:
		var n: Node = get_node_or_null(path)
		if n:
			UISound.register_ui_opacity(n)
	if _chat_scroll:
		UISound.register_ui_opacity(_chat_scroll)
	if _chat_view:
		UISound.register_ui_opacity(_chat_view)


var _shard_indicator: PanelContainer = null
var _shard_label: Label = null
var _shard_shown: int = -1
const SHARD_ICON_PATH := "res://assets/pickups/weapon_shard/shard_icon.png"


func _create_soul_tab() -> void:
	if not is_inside_tree() or MobileUIScript.enabled or has_node("SoulTab"):
		return
	var tab := Control.new()
	tab.set_script(SoulTabScript)
	add_child(tab)
	UISound.register_ui_opacity(tab)
	_dock_soul_tab()


func _dock_soul_tab() -> void:
	var st: Node = get_node_or_null("SoulTab")
	if st == null or not is_instance_valid(_left_console):
		return
	if st.get_index() > _left_console.get_index():
		move_child(st, _left_console.get_index())
	st.call("dock_to", Rect2(_left_console.position, CONSOLE_SIZE))


func _ensure_shard_indicator() -> void:
	if is_instance_valid(_shard_indicator):
		return
	_shard_indicator = PanelContainer.new()
	_shard_indicator.name = "ShardIndicator"
	_shard_indicator.process_mode = Node.PROCESS_MODE_ALWAYS
	var margin := MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	_shard_indicator.add_child(margin)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)
	var icon := TextureRect.new()
	icon.texture = load(SHARD_ICON_PATH) as Texture2D
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	_shard_label = Label.new()
	_shard_label.add_theme_font_size_override("font_size", 40)
	_shard_label.add_theme_color_override("font_color", HudTheme.SHARD)
	_shard_label.text = "0"
	box.add_child(_shard_label)
	add_child(_shard_indicator)
	_set_mouse_ignore_recursive(_shard_indicator)
	UISound.register_ui_opacity(_shard_indicator)
	if _gold_indicator_normal_style:
		_shard_indicator.add_theme_stylebox_override("panel", _gold_indicator_normal_style)
	if not GameManager.weapon_shards_changed.is_connected(_on_weapon_shards_changed):
		GameManager.weapon_shards_changed.connect(_on_weapon_shards_changed)
	_on_weapon_shards_changed(GameManager.weapon_shards)


func _on_weapon_shards_changed(total: int) -> void:
	if _shard_label and total != _shard_shown:
		_shard_shown = total
		_shard_label.text = str(total)
		_tint_shard_count()


func _tint_shard_count() -> void:
	if not is_instance_valid(_left_console) or not is_instance_valid(_shard_label):
		return
	ShopConsoleScript.show_count(_shard_label, _shard_label.get_parent().get_child(0) as CanvasItem, _shard_shown, HudTheme.SHARD)


func _left_stack_bottom() -> float:
	if is_instance_valid(_left_console) and _left_console.visible:
		var bottom: float = _left_console.get_global_rect().end.y
		if is_instance_valid(shop_console) and shop_console.visible:
			bottom = maxf(bottom, shop_console.get_global_rect().end.y)
		return bottom
	var y: float = gold_indicator.get_global_rect().end.y
	if is_instance_valid(_shard_indicator) and _shard_indicator.visible:
		y = maxf(y, _shard_indicator.get_global_rect().end.y)
	return y


func _layout_shop_inventory_buttons() -> void:
	var minimap: Control = get_node_or_null("MinimapControl")
	if not minimap:
		return
	_ensure_shard_indicator()
	if MobileUIScript.enabled and touch_controls != null:
		_layout_mobile_top_right()
		return
	const ORIGINAL_BTN_W := 240.0
	const ORIGINAL_BTN_H := 62.0
	const SHRINK_RATIO := 0.7
	const GAP := 10.0
	var btn_w: float = ORIGINAL_BTN_W * SHRINK_RATIO
	var btn_h: float = ORIGINAL_BTN_H * SHRINK_RATIO
	var left_edge: float = 20.0
	var top_y: float = 20.0
	var mobile_u: float = 1.0
	if MobileUIScript.enabled:
		mobile_u = MobileUIScript.HUD_SCALE
		var e: Rect2 = _mobile_edges()
		left_edge = e.position.x
		top_y = e.position.y + (MOBILE_CLUSTER_H + 6.0) * mobile_u
		btn_w = MOBILE_TOGGLE_SIZE.x * 2.0 + 10.0
	else:
		_layout_left_console(left_edge, top_y)
		return

	envanter_toggle_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	envanter_toggle_button.offset_left = left_edge
	envanter_toggle_button.offset_right = left_edge + btn_w
	envanter_toggle_button.add_theme_font_size_override("font_size", 26 if MobileUIScript.enabled else 32)
	envanter_toggle_button.clip_text = true
	envanter_toggle_button.offset_top = top_y
	envanter_toggle_button.offset_bottom = top_y + btn_h

	fps_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fps_label.grow_horizontal = Control.GROW_DIRECTION_END
	fps_label.offset_left = left_edge + btn_w + GAP
	fps_label.offset_right = fps_label.offset_left + 120.0
	fps_label.offset_top = top_y
	fps_label.offset_bottom = top_y + btn_h
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fps_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fps_label.add_theme_font_size_override("font_size", 16)
	fps_label.add_theme_color_override("font_color", Color(HudTheme.DIM, 0.6))
	fps_label.add_theme_color_override("font_outline_color", Color(HudTheme.OUTLINE, 0.6))
	fps_label.add_theme_constant_override("outline_size", 2)


	gold_indicator.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gold_indicator.offset_left = left_edge
	gold_indicator.offset_right = left_edge + btn_w
	gold_indicator.offset_top = top_y + (btn_h + GAP) * mobile_u
	gold_indicator.offset_bottom = gold_indicator.offset_top + btn_h
	gold_indicator.visible = true
	for c: Control in [envanter_toggle_button, gold_indicator]:
		c.pivot_offset = Vector2.ZERO
		c.scale = Vector2.ONE * mobile_u

	var gold_h: float = maxf(btn_h, gold_indicator.get_combined_minimum_size().y)
	_shard_indicator.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_shard_indicator.offset_left = left_edge
	_shard_indicator.offset_right = left_edge + btn_w
	_shard_indicator.offset_top = gold_indicator.offset_top + (gold_h + GAP) * mobile_u
	_shard_indicator.offset_bottom = _shard_indicator.offset_top + maxf(btn_h, _shard_indicator.get_combined_minimum_size().y)
	_shard_indicator.pivot_offset = Vector2.ZERO
	_shard_indicator.scale = Vector2.ONE * mobile_u
	_shard_indicator.visible = true


const CONSOLE_SIZE := Vector2(429.0, 126.0)
const SoulTabScript := preload("res://scripts/hud_soul_tab.gd")
const ConsoleCellScript := preload("res://scripts/hud_console_cell.gd")
const CONSOLE_BAG := Rect2(18.0, 15.0, 78.0, 93.0)
const CONSOLE_SHOP := Vector2(102.0, 15.0)
const CONSOLE_DIVIDER := Rect2(189.0, 21.0, 6.0, 84.0)
const CONSOLE_GOLD := Rect2(204.0, 15.0, 207.0, 51.0)
const CONSOLE_SHARD := Rect2(204.0, 69.0, 75.0, 39.0)
const CONSOLE_ICON := 32.0
const CONSOLE_BAG_PX := 2.0
const CONSOLE_BAG_Y := 36.0
const CONSOLE_TIP_W := 210.0
const PixeloidBold: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
var _left_console: Panel = null
var _bag_cell: Control = null
var _bag_tip: PanelContainer = null


class _ConsoleDivider extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), HudTheme.OUTLINE)
		draw_rect(Rect2(3.0, 0.0, 3.0, size.y), Color(HudTheme.RIM_HI, 0.6))


func _place_abs(c: Control, r: Rect2) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2.ONE
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


func _layout_left_console(left: float, top: float) -> void:
	if not is_instance_valid(_left_console):
		_left_console = Panel.new()
		_left_console.name = "LeftConsole"
		_left_console.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_left_console.add_theme_stylebox_override("panel", HudTrayKit.tray(15.0, 15.0))
		add_child(_left_console)
		move_child(_left_console, envanter_toggle_button.get_index())
		var dv := _ConsoleDivider.new()
		dv.name = "Divider"
		dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dv.position = CONSOLE_DIVIDER.position
		dv.size = CONSOLE_DIVIDER.size
		_left_console.add_child(dv)
		UISound.register_ui_opacity(_left_console)
	var o := Vector2(left, top)
	_place_abs(_left_console, Rect2(o, CONSOLE_SIZE))
	_place_abs(envanter_toggle_button, Rect2(o + CONSOLE_BAG.position, CONSOLE_BAG.size))
	_place_abs(gold_indicator, Rect2(o + CONSOLE_GOLD.position, CONSOLE_GOLD.size))
	gold_indicator.visible = true
	if is_instance_valid(_shard_indicator):
		_place_abs(_shard_indicator, Rect2(o + CONSOLE_SHARD.position, CONSOLE_SHARD.size))
		_shard_indicator.visible = true
	fps_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fps_label.grow_horizontal = Control.GROW_DIRECTION_END
	fps_label.offset_left = left + CONSOLE_SIZE.x + 9.0
	fps_label.offset_right = fps_label.offset_left + 120.0
	fps_label.offset_top = top + CONSOLE_BAG.position.y
	fps_label.offset_bottom = top + CONSOLE_BAG.end.y
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fps_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fps_label.add_theme_font_size_override("font_size", 16)
	fps_label.add_theme_color_override("font_color", Color(HudTheme.DIM, 0.6))
	fps_label.add_theme_color_override("font_outline_color", Color(HudTheme.OUTLINE, 0.6))
	fps_label.add_theme_constant_override("outline_size", 2)
	var gp: Node = get_node_or_null("GoldGainPopup")
	if gp:
		gp.set("anchor", _left_console)
	_place_shop_console()
	_dock_soul_tab()


func _refresh_bag_key() -> void:
	if is_instance_valid(_bag_cell):
		_bag_cell.call("set_plate", GameManager.get_action_hint_label("inventory"), false)


func _open_bag_tip() -> void:
	_close_bag_tip()
	_bag_tip = ConsoleCellScript.make_tip(tr("ENVANTER"), GameManager.get_action_hint_label("inventory"), "", CONSOLE_TIP_W)
	add_child(_bag_tip)
	_bag_cell.call("place_tip", _bag_tip)


func _close_bag_tip() -> void:
	if is_instance_valid(_bag_tip):
		_bag_tip.queue_free()
	_bag_tip = null


func _style_left_console() -> void:
	if not is_instance_valid(_bag_cell):
		_bag_cell = ConsoleCellScript.attach(envanter_toggle_button, HudTrayKit.BAG_ICON, CONSOLE_BAG_PX, CONSOLE_BAG_Y)
		_connect_once(envanter_toggle_button.mouse_entered, _open_bag_tip)
		_connect_once(envanter_toggle_button.mouse_exited, _close_bag_tip)
		_connect_once(envanter_toggle_button.pressed, _close_bag_tip)
	_refresh_bag_key()
	_gold_indicator_normal_style = HudTrayKit.well()
	for pair in [[gold_indicator, gold_indicator_label, 27, 12, HudTheme.PRICE], [_shard_indicator, _shard_label, 18, 6, HudTheme.SHARD]]:
		var box: PanelContainer = pair[0]
		if not is_instance_valid(box):
			continue
		box.add_theme_stylebox_override("panel", HudTrayKit.well())
		var m: MarginContainer = box.get_child(0) as MarginContainer
		if m:
			for side: String in ["left", "right"]:
				m.add_theme_constant_override("margin_" + side, int(pair[3]))
			for side2: String in ["top", "bottom"]:
				m.add_theme_constant_override("margin_" + side2, 0)
			var hb: HBoxContainer = m.get_child(0) as HBoxContainer
			if hb:
				hb.alignment = BoxContainer.ALIGNMENT_BEGIN
				hb.add_theme_constant_override("separation", 6)
				for c in hb.get_children():
					if c is TextureRect:
						(c as TextureRect).custom_minimum_size = Vector2.ONE * CONSOLE_ICON
						(c as TextureRect).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var lb: Label = pair[1]
		if lb:
			lb.add_theme_font_override("font", PixeloidBold)
			lb.add_theme_font_size_override("font_size", int(pair[2]))
			lb.add_theme_color_override("font_color", pair[4])
			lb.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
			lb.add_theme_constant_override("outline_size", 0)
	_tint_shard_count()


const PAL_WINDOW_BG := Color(0.47, 0.39, 0.23, 1.0)
const PAL_WINDOW_BORDER := Color(0.25, 0.15, 0.08, 1.0)
const PAL_ACCENT := Color(0.83, 0.56, 0.30, 1.0)
var _gold_indicator_normal_style: StyleBox
var _gold_indicator_hover_style: StyleBoxFlat

func _make_toggle_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = border
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	return sb


func _style_envanter_and_gold_buttons() -> void:
	UIKit.style_button(envanter_toggle_button, "hud")

	var plaque_clean := MenuKit._tex_style("plaque.png", [6, 5, 6, 5], [22, 6, 22, 6], false, MenuKit.GAME_DIR)
	plaque_clean.texture = load("res://assets/ui/game/hud_plaque_clean.png")
	_gold_indicator_normal_style = plaque_clean
	gold_indicator.add_theme_stylebox_override("panel", _gold_indicator_normal_style)
	if is_instance_valid(_shard_indicator):
		_shard_indicator.add_theme_stylebox_override("panel", _gold_indicator_normal_style)
	if gold_indicator_label:
		gold_indicator_label.add_theme_color_override("font_color", HudTheme.PRICE)
		gold_indicator_label.add_theme_constant_override("outline_size", 0)
	_set_mouse_ignore_recursive(gold_indicator)
	if is_instance_valid(_left_console):
		_style_left_console()


func _create_gold_gain_popup() -> void:
	if not is_instance_valid(gold_indicator) or get_node_or_null("GoldGainPopup") != null:
		return
	var popup := Label.new()
	popup.set_script(GoldGainPopupScript)
	popup.anchor = gold_indicator
	var fs: int = gold_indicator_label.get_theme_font_size("font_size") if gold_indicator_label else 40
	if is_instance_valid(_left_console):
		popup.anchor = _left_console
		popup.well = gold_indicator
		popup.value_label = gold_indicator_label
		popup.add_theme_font_override("font", PixeloidBold)
		popup.add_theme_color_override("font_color", HudTheme.PRICE)
		popup.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
		fs = 18
	popup.add_theme_font_size_override("font_size", fs)
	add_child(popup)


func _set_mouse_ignore_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_mouse_ignore_recursive(child)


func _create_skill3_icon() -> void:
	if not is_inside_tree():
		return
	var bar: Control = get_node_or_null("SkillBar")
	if not bar or bar.has_node("Skill3Icon"):
		return
	var icon := TextureRect.new()
	icon.name = "Skill3Icon"
	icon.offset_left = 2.0 * (SPIRIT_ICON_BASE_SIZE + ABILITY_ICON_GAP)
	icon.offset_top = 0.0
	icon.offset_right = icon.offset_left + SPIRIT_ICON_BASE_SIZE
	icon.offset_bottom = 52.0
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.set_script(preload("res://scripts/skill_icon.gd"))

	var bg := TextureRect.new()
	bg.name = "BG"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = preload("res://assets/ui/kit/hud_skill_frame.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.add_child(bg)

	var cooldown := Label.new()
	cooldown.name = "Cooldown"
	cooldown.set_anchors_preset(Control.PRESET_FULL_RECT)
	cooldown.add_theme_font_size_override("font_size", 50)
	cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cooldown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(cooldown)

	var key_label := Label.new()
	key_label.name = "KeyLabel"
	key_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	key_label.offset_left = -16.0
	key_label.offset_top = -18.0
	key_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	key_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	key_label.add_theme_color_override("font_color", Color(1, 1, 0.7, 1))
	key_label.add_theme_font_size_override("font_size", 25)
	key_label.text = "R"
	icon.add_child(key_label)

	var stack_badge := Label.new()
	stack_badge.name = "StackBadge"
	stack_badge.visible = false
	stack_badge.anchor_left = 1.0
	stack_badge.anchor_right = 1.0
	stack_badge.offset_left = -30.0
	stack_badge.offset_top = 4.0
	stack_badge.offset_right = -4.0
	stack_badge.offset_bottom = 28.0
	stack_badge.add_theme_color_override("font_color", Color(0.6, 0.95, 1, 1))
	stack_badge.add_theme_font_size_override("font_size", 32)
	stack_badge.text = "0"
	icon.add_child(stack_badge)

	bar.add_child(icon)
	skill3_icon = icon


func _setup_key_label_sync() -> void:
	_refresh_key_labels()
	if not UISound.key_hints_changed.is_connected(_refresh_key_labels):
		UISound.key_hints_changed.connect(_refresh_key_labels)
	var g: Node = GameManager.get_node_or_null("GamepadUi")
	if g != null and not g.input_mode_changed.is_connected(_on_input_mode_changed):
		g.input_mode_changed.connect(_on_input_mode_changed)


func _on_input_mode_changed(_joypad: bool) -> void:
	_refresh_key_labels()


func _refresh_key_labels() -> void:
	_refresh_bag_key()
	for pair: Array in [[skill_icon, "skill"], [skill2_icon, "skill2"], [skill3_icon, "skill3"], [spirit_icon, "skill4"]]:
		var icon_v: Variant = pair[0]
		if icon_v == null or not is_instance_valid(icon_v):
			continue
		var icon: Node = icon_v as Node
		if bool(icon.get("slot_mode")):
			icon.call("set_key_hint", GameManager.get_action_hint_label(str(pair[1])), UISound.key_hint_visible(str(pair[1])))
			continue
		var lbl: Label = icon.get_node_or_null("KeyLabel") as Label
		if lbl:
			lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
			lbl.text = GameManager.get_action_hint_label(str(pair[1]))
			# Tuş ipucu (madde 1121): ayar kapalı / tuş öğrenildi -> etiket görünmez. visible'ı başka yerler (kilit, mobil, pasif)
			# yönettiği için self_modulate ile gizlenir.
			lbl.self_modulate.a = 1.0 if UISound.key_hint_visible(str(pair[1])) else 0.0


func _create_spirit_icon() -> void:
	if not is_inside_tree():
		return
	var bar: Control = get_node_or_null("SkillBar")
	if not bar or bar.has_node("SpiritIcon"):
		return
	var icon := TextureRect.new()
	icon.name = "SpiritIcon"
	var size_px: float = SPIRIT_ICON_BASE_SIZE * SPIRIT_ICON_SCALE
	icon.offset_left = 168.0
	icon.offset_right = 168.0 + size_px
	icon.offset_top = (SPIRIT_ICON_BASE_SIZE - size_px) * 0.5
	icon.offset_bottom = icon.offset_top + size_px
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.set_script(preload("res://scripts/skill_icon.gd"))

	var bg := TextureRect.new()
	bg.name = "BG"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = preload("res://assets/ui/kit/hud_skill_frame_spirit.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.modulate = SPIRIT_FRAME_TINT
	icon.add_child(bg)

	var cooldown := Label.new()
	cooldown.name = "Cooldown"
	cooldown.set_anchors_preset(Control.PRESET_FULL_RECT)
	cooldown.add_theme_font_size_override("font_size", 50)
	cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cooldown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(cooldown)

	var key_label := Label.new()
	key_label.name = "KeyLabel"
	key_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	key_label.offset_left = -16.0
	key_label.offset_top = -18.0
	key_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	key_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	key_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7, 1))
	key_label.add_theme_font_size_override("font_size", 25)
	key_label.text = GameManager.get_action_key_label("skill4")
	key_label.self_modulate.a = 1.0 if UISound.key_hint_visible("skill4") else 0.0  # madde 1121
	icon.add_child(key_label)

	bar.add_child(icon)
	spirit_icon = icon
	icon.frame_border = 8.0


func _place_spirit_icon() -> void:
	if _layout_ability_icons():
		_update_ability_bar_frame()


var _ability_layout_sig: String = ""

func _layout_ability_icons() -> bool:
	var bar: Control = get_node_or_null("SkillBar")
	if bar == null or skill_icon == null:
		return false
	if MobileUIScript.enabled and touch_controls != null:
		return _layout_mobile_ability_icons()
	var sig: String = ""
	var slots: Array = [[skill_icon, 0.0], [skill2_icon, DOCK_SKILL_STEP], [skill3_icon, DOCK_SKILL_STEP * 2.0], [spirit_icon, DOCK_SPIRIT_X], [passive_icon, DOCK_SMALL_X]]
	for pair: Array in slots:
		var icon: Control = pair[0]
		if icon == null or not icon.visible:
			continue
		var side: float = DOCK_SMALL_PX if icon == passive_icon else DOCK_SKILL_PX
		icon.offset_left = float(pair[1])
		icon.offset_right = float(pair[1]) + side
		icon.offset_top = 0.0
		icon.offset_bottom = side
		sig += "%s," % icon.name
	if sig == _ability_layout_sig:
		return false
	_ability_layout_sig = sig
	_refresh_key_labels()
	return true


const SEALED_TINT := Color(0.42, 0.42, 0.46)


func _apply_hud_skill_override(icon, ov: Dictionary, slot: String) -> void:
	if icon == null or not is_instance_valid(icon):
		return
	if not ov.is_empty():
		icon.name_override = str(ov.get("name", ""))
		icon.desc_override = str(ov.get("desc", ""))
		icon.short_override = str(ov.get("short_desc", ""))
		icon.cooldown_override = float(ov.get("cooldown", -1.0))
		var tex: Texture2D = _cached_texture(str(ov.get("icon", ""))) if str(ov.get("icon", "")) != "" else null
		if tex and icon.custom_texture != tex:
			icon.custom_texture = tex
		icon.set_meta("hud_override", true)
	elif icon.has_meta("hud_override"):
		icon.remove_meta("hud_override")
		icon.name_override = ""
		icon.desc_override = ""
		icon.short_override = ""
		icon.cooldown_override = -1.0
		var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
		if def.has(slot + "_icon"):
			var base_tex: Texture2D = _cached_texture(str(def[slot + "_icon"]))
			if base_tex:
				icon.custom_texture = base_tex


func _setup_ability_icons() -> void:
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	if def.has("skill_icon"):
		var tex: Texture2D = load(def["skill_icon"])
		if tex:
			skill_icon.custom_texture = tex
	var has_skill2: bool = def.has("skill2")
	skill2_icon.visible = has_skill2
	if has_skill2:
		skill2_icon.skill_id = def.get("skill2", 0)
		if def.has("skill2_icon"):
			var tex2: Texture2D = load(def["skill2_icon"])
			if tex2:
				skill2_icon.custom_texture = tex2

	if skill3_icon:
		var has_skill3: bool = def.has("skill3")
		skill3_icon.visible = has_skill3
		if has_skill3:
			skill3_icon.skill_id = def.get("skill3", 0)
			if def.has("skill3_icon"):
				var tex3: Texture2D = load(def["skill3_icon"])
				if tex3:
					skill3_icon.custom_texture = tex3

	if spirit_icon:
		var spirit_def: Dictionary = SpiritualSkillsScript.get_def(GameManager.selected_spiritual)
		spirit_icon.visible = SpiritualSkillsScript.is_valid(GameManager.selected_spiritual)
		spirit_icon.skill_id = -2
		if spirit_def.has("icon"):
			var spirit_tex: Texture2D = load(str(spirit_def["icon"]))
			if spirit_tex:
				spirit_icon.custom_texture = spirit_tex
		_place_spirit_icon()

	var has_passive: bool = def.has("passive") and not str(def["passive"]).is_empty()
	passive_icon.visible = has_passive
	if has_passive:
		passive_icon.skill_id = def.get("passive_vector_id", -1)
		passive_icon.custom_texture = null
		if def.has("passive_icon"):
			var p_tex: Texture2D = load(def["passive_icon"])
			if p_tex:
				passive_icon.custom_texture = p_tex
	_ability_layout_sig = ""
	_layout_ability_icons()
	_update_ability_bar_frame()


func _create_ability_bar_frame() -> void:
	if not is_inside_tree():
		return
	var bar: Control = get_node_or_null("SkillBar")
	if not bar or bar.has_node("AbilityBarFrame"):
		return
	var frame := Panel.new()
	frame.name = "AbilityBarFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UIKit.panel_style("ability_bar"))
	bar.add_child(frame)
	bar.move_child(frame, 0)
	ability_bar_frame = frame


func _update_ability_bar_frame() -> void:
	var bar: Control = get_node_or_null("SkillBar")
	if not bar:
		return
	if is_instance_valid(ability_bar_frame):
		ability_bar_frame.visible = false
	_layout_player_dock()
	_update_status_bar_layout()


const DOCK_SIZE := Vector2(450.0, 189.0)
const DOCK_BOTTOM_MARGIN := 18.0
const DOCK_PAD := Vector2(15.0, 18.0)
const DOCK_SKILL_PX := 84.0
const DOCK_SKILL_STEP := 90.0
const DOCK_SPIRIT_X := 285.0
const DOCK_SMALL_X := 378.0
const DOCK_SMALL_PX := 42.0
const DOCK_DIVIDER_RECT := Rect2(273.0, 9.0, 3.0, 66.0)
const DOCK_LOW_Y := 96.0
const DOCK_LEVEL_SIZE := Vector2(60.0, 57.0)
const DOCK_LEVEL_FS := 18
const DOCK_BAR_X := 66.0
const DOCK_BAR_W := 354.0
const DOCK_BAR_H := 24.0
const DOCK_BAR_STEP := 33.0
const DOCK_SHIELD_KEY_W := 54.0
const DOCK_HEARTS_SIZE := Vector2(240.0, 30.0)
const DOCK_HEARTS_OUT := 15.0
const DOCK_STATUS_GAP := 12.0
const DOCK_STATUS_SCALE := 1.132
const DOCK_EAR_LIFT := 48.0
const MOBILE_HP_H := 22.0
const MOBILE_SHIELD_H := 16.0
const DOCK_BAR_GAP := 2.0
const PixelBarScript: GDScript = preload("res://scripts/hud_pixel_bar.gd")
const PortraitFaceScript := preload("res://scripts/portrait_face.gd")
const KeyPlateScript: GDScript = preload("res://scripts/hud_key_plate.gd")
const PetSlotScript: GDScript = preload("res://scripts/hud_pet_slot.gd")
const VALUE_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")

var dock_frame: Panel = null
var dock_pet: Control = null
var dock_shield_key: Control = null
var dock_divider: ColorRect = null
var dock_hp_bar: Control = null
var dock_shield_bar: Control = null
var _status_lifted: bool = false


func _create_player_dock() -> void:
	if not is_inside_tree() or has_node("DockFrame"):
		return
	var cluster: Control = get_node_or_null("CharacterCluster")
	dock_frame = Panel.new()
	dock_frame.name = "DockFrame"
	dock_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_frame.add_theme_stylebox_override("panel", UIKit.panel_style("ability_bar"))
	add_child(dock_frame)
	if cluster:
		move_child(dock_frame, cluster.get_index())
	if not MobileUIScript.enabled:
		dock_divider = ColorRect.new()
		dock_divider.name = "DockDivider"
		dock_divider.color = HudTheme.OUTLINE
		dock_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var groove := ColorRect.new()
		groove.color = Color(HudTheme.RIM_HI, 0.6)
		groove.mouse_filter = Control.MOUSE_FILTER_IGNORE
		groove.position = Vector2(DOCK_DIVIDER_RECT.size.x, 0.0)
		groove.size = DOCK_DIVIDER_RECT.size
		dock_divider.add_child(groove)
		add_child(dock_divider)
		move_child(dock_divider, dock_frame.get_index() + 1)
		dock_pet = Control.new()
		dock_pet.name = "DockPet"
		dock_pet.set_script(PetSlotScript)
		add_child(dock_pet)
		move_child(dock_pet, dock_frame.get_index() + 1)
		if cluster:
			move_child(dock_pet, cluster.get_index() + 1)
		_apply_tray_level(cluster)
		_apply_tray_slots()
		_apply_tray_minimap()
	if revive_hearts:
		if revive_hearts.get_index() < dock_frame.get_index():
			move_child(revive_hearts, dock_frame.get_index())
		if revive_hearts.has_method("set_regen_label_position"):
			revive_hearts.set_regen_label_position(Vector2(84.0, -3.0))
	if cluster:
		for n: String in ["HealthBar", "HealthBarFrame", "HealthValueLabel", "ShieldBar", "ShieldBarFrame", "ShieldValueLabel"]:
			var old: CanvasItem = cluster.get_node_or_null(n) as CanvasItem
			if old:
				old.visible = false
		dock_hp_bar = Control.new()
		dock_hp_bar.name = "DockHpBar"
		dock_hp_bar.set_script(PixelBarScript)
		cluster.add_child(dock_hp_bar)
		dock_shield_bar = Control.new()
		dock_shield_bar.name = "DockShieldBar"
		dock_shield_bar.set_script(PixelBarScript)
		dock_shield_bar.set("shield", true)
		cluster.add_child(dock_shield_bar)
		if not MobileUIScript.enabled:
			dock_hp_bar.set("panel_space", true)
			dock_shield_bar.set("panel_space", true)
			dock_hp_bar.set("show_icon", true)
			dock_shield_bar.set("show_icon", true)
			dock_shield_bar.set("value_center", _dock_value_center())
			dock_shield_bar.mouse_filter = Control.MOUSE_FILTER_PASS
			dock_shield_key = KeyPlateScript.new()
			dock_shield_key.name = "DockShieldKey"
			dock_shield_key.visible = false
			cluster.add_child(dock_shield_key)
		var hp_span: float = maxf(float(health_bar.max_value), 0.001)
		dock_hp_bar.call("set_values", clampf(float(health_bar.value) / hp_span, 0.0, 1.0), health_value_label.text)
		var sh_span: float = float(item_shield_bar.max_value)
		dock_shield_bar.call("set_values", clampf(float(item_shield_bar.value) / sh_span, 0.0, 1.0) if sh_span > 0.001 else 0.0,
			shield_value_label.text)
	var bar: Control = get_node_or_null("SkillBar")
	if bar:
		bar.pivot_offset = Vector2.ZERO
	if not MobileUIScript.enabled:
		_connect_once(get_viewport().size_changed, _layout_player_dock)


const MINIMAP_TRAY_EDGE := 12

func _apply_tray_minimap() -> void:
	var minimap: Control = get_node_or_null("MinimapControl")
	if minimap == null or minimap.has_node("TrayFrame"):
		return
	minimap.set("square", true)
	var map_side: float = minimap.custom_minimum_size.x - 4.0
	var fr := NinePatchRect.new()
	fr.name = "TrayFrame"
	fr.texture = UIKit.tex("hud_minimap_tray.png")
	fr.patch_margin_left = MINIMAP_TRAY_EDGE
	fr.patch_margin_top = MINIMAP_TRAY_EDGE
	fr.patch_margin_right = MINIMAP_TRAY_EDGE
	fr.patch_margin_bottom = MINIMAP_TRAY_EDGE
	fr.draw_center = false
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fr.position = Vector2.ONE * (2.0 - MINIMAP_TRAY_EDGE)
	fr.size = Vector2.ONE * (map_side + 2.0 * MINIMAP_TRAY_EDGE)
	minimap.add_child(fr)
	var spill: float = MINIMAP_TRAY_EDGE - 2.0
	minimap.offset_left -= spill
	minimap.offset_right -= spill
	minimap.queue_redraw()


func _apply_tray_level(cluster: Control) -> void:
	if cluster == null:
		return
	for n: String in ["PortraitFrame", "PortraitClip", "LevelBadge"]:
		var old: CanvasItem = cluster.get_node_or_null(n) as CanvasItem
		if old:
			old.visible = false
	var box := Panel.new()
	box.name = "LevelBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_theme_stylebox_override("panel", HudTrayKit.tray(0.0, 0.0))
	cluster.add_child(box)
	cluster.move_child(box, level_label.get_index())
	level_label.add_theme_font_override("font", VALUE_FONT)
	level_label.add_theme_color_override("font_color", HudTheme.ACCENT)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	update_level(int(player.get("level")) if player != null and is_instance_valid(player) else 1)


func _apply_tray_slots() -> void:
	for icon in [skill_icon, skill2_icon, skill3_icon, spirit_icon, passive_icon]:
		if icon == null or not is_instance_valid(icon):
			continue
		var bg: CanvasItem = icon.get_node_or_null("BG") as CanvasItem
		if bg:
			bg.visible = false
		if icon == passive_icon:
			icon.setup_slot(HudTheme.RIM_HI, HudTheme.RIM_HI, 1.0, false)
		elif icon == spirit_icon:
			icon.setup_slot(HudTheme.EVO_EDGE, HudTheme.EVO_EDGE.lerp(HudTheme.OUTLINE, 0.45), 2.0, true)
		else:
			icon.setup_slot(HudTheme.PICK_HOVER, HudTheme.RIM_LO, 2.0, true)
	if is_instance_valid(dock_pet):
		dock_pet.set("slot_mode", true)
		dock_pet.queue_redraw()


## Panelin ölçeği: ekran ölçeği kesirliyse (2560x1440 = 1,333) piksel sanatı ve yazılar düzensiz büyüyüp bulanık görünür; panel o
## oranda küçülür (1440p'de 0,75), yani her panel birimi tam bir ekran pikseli olur. %25'ten fazla küçültmek gerekiyorsa dokunulmaz.
static func dock_scale_for(screen_scale: float) -> float:
	if screen_scale <= 1.0:
		return 1.0
	var k: float = floorf(screen_scale + 0.001) / screen_scale
	return k if k > 0.749 else 1.0


## r, alt-orta noktaya göre ölçeksiz panel birimleriyle verilir; k panelin tamamını o noktaya doğru küçültür.
func _dock_place(c: Control, r: Rect2, k: float) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	c.offset_left = r.position.x * k
	c.offset_top = r.position.y * k
	c.offset_right = c.offset_left + r.size.x
	c.offset_bottom = c.offset_top + r.size.y
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2.ONE * k


func _dock_value_center() -> float:
	return (PixelBarScript.ICON_SPACE + DOCK_BAR_W) * 0.5


func _layout_player_dock() -> void:
	if MobileUIScript.enabled:
		_layout_mobile_hud()
		return
	var bar: Control = get_node_or_null("SkillBar")
	var cluster: Control = get_node_or_null("CharacterCluster")
	if bar == null or cluster == null or not is_instance_valid(dock_frame):
		return
	var k: float = dock_scale_for(get_viewport().get_final_transform().get_scale().y)
	var o := Vector2(-DOCK_SIZE.x * 0.5, -DOCK_BOTTOM_MARGIN - DOCK_SIZE.y)
	var c: Vector2 = o + DOCK_PAD
	_dock_place(dock_frame, Rect2(o, DOCK_SIZE).grow(-UIKit.DOCK_TRAY_GROW), k)
	_dock_place(cluster, Rect2(o, DOCK_SIZE), k)
	_dock_place(bar, Rect2(c, Vector2(DOCK_SMALL_X + DOCK_SMALL_PX, DOCK_SKILL_PX)), k)
	if is_instance_valid(dock_divider):
		_dock_place(dock_divider, Rect2(c + DOCK_DIVIDER_RECT.position, DOCK_DIVIDER_RECT.size), k)
	if is_instance_valid(dock_pet):
		_dock_place(dock_pet, Rect2(c + Vector2(DOCK_SMALL_X, DOCK_SMALL_PX), Vector2.ONE * DOCK_SMALL_PX), k)
	var low: Vector2 = DOCK_PAD + Vector2(0.0, DOCK_LOW_Y)
	_cluster_rect(cluster, "LevelBox", Rect2(low, DOCK_LEVEL_SIZE))
	_cluster_rect(cluster, "LevelLabel", Rect2(low, DOCK_LEVEL_SIZE))
	if dock_hp_bar:
		dock_hp_bar.position = low + Vector2(DOCK_BAR_X, 0.0)
		dock_hp_bar.size = Vector2(DOCK_BAR_W, DOCK_BAR_H)
	_layout_shield_row()
	if revive_hearts:
		if revive_hearts.has_method("set_dock_mode"):
			revive_hearts.set_dock_mode(true)
		_dock_place(revive_hearts, Rect2(Vector2(-o.x - DOCK_PAD.x - DOCK_HEARTS_SIZE.x, o.y - DOCK_HEARTS_OUT), DOCK_HEARTS_SIZE), k)


func _layout_shield_row() -> void:
	if dock_shield_bar == null:
		return
	var p: Vector2 = DOCK_PAD + Vector2(DOCK_BAR_X, DOCK_LOW_Y + DOCK_BAR_STEP)
	var w: float = DOCK_BAR_W
	if is_instance_valid(dock_shield_key) and dock_shield_key.visible:
		var kw: float = dock_shield_key.call("fit_width", DOCK_SHIELD_KEY_W)
		dock_shield_key.position = p + Vector2(DOCK_BAR_W - kw, 0.0)
		dock_shield_key.size = Vector2(kw, DOCK_BAR_H)
		w -= kw + 3.0
	dock_shield_bar.position = p
	dock_shield_bar.size = Vector2(w, DOCK_BAR_H)


func _refresh_shield_row() -> void:
	if not is_instance_valid(dock_shield_key) or player == null or not is_instance_valid(player):
		return
	var can: bool = ShieldEnchantDefs.can_toggle()
	var on: bool = bool(player.get("mana_shield_on"))
	var key: String = GameManager.get_action_hint_label("mana_shield").to_upper() if can else ""
	if key != str(dock_shield_key.get("key")) or can != dock_shield_key.visible:
		dock_shield_key.call("set_key", key)
		dock_shield_key.visible = can
		_layout_shield_row()
	dock_shield_key.call("set_down", not on)
	dock_shield_bar.call("set_dim", can and not on)
	var tip: String = ShieldEnchantDefs.hud_tip()
	if dock_shield_bar.tooltip_text != tip:
		dock_shield_bar.tooltip_text = tip


const MobileUIScript := preload("res://scripts/mobile_ui.gd")
var _mobile_inv_dim: ColorRect = null
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const GoldGainPopupScript := preload("res://scripts/gold_gain_popup.gd")
const TouchControlsScript := preload("res://scripts/touch_controls.gd")
const TouchScrollScript := preload("res://scripts/touch_scroll.gd")
const ROUND_FRAME: Texture2D = preload("res://assets/ui/kit/hud_skill_frame_round.png")
const ROUND_FRAME_SPIRIT: Texture2D = preload("res://assets/ui/kit/hud_skill_frame_spirit_round.png")
const ROUND_MASK_SHADER: Shader = preload("res://shaders/round_mask.gdshader")
const MOBILE_MARGIN := 12.0
const MOBILE_BOTTOM_MARGIN := 18.0
const MOBILE_SKILL_PX := 88.0
const MOBILE_SKILL_GAP := 12.0
const MOBILE_BAR_W := 250.0
const MOBILE_CLUSTER_H := 84.0
const MOBILE_RING_PX := 4.0
const MOBILE_PASSIVE_K := 0.62
const MOBILE_MINIMAP_K := 0.8
var touch_controls: Control = null
var mobile_pause_button: Button = null
var mobile_interact_button: Button = null
var mobile_party_toggle: Button = null
var mobile_chat_button: Button = null
var mobile_shield_button: Button = null
var mobile_stats_button: Button = null


func _mobile_edges() -> Rect2:
	var u: float = MobileUIScript.HUD_SCALE
	var safe: Rect2 = MobileUIScript.safe_margins(get_viewport())
	return Rect2(safe.position.x + MOBILE_MARGIN * u, safe.position.y + MOBILE_MARGIN * u,
			safe.size.x + MOBILE_MARGIN * u, safe.size.y + MOBILE_BOTTOM_MARGIN * u)


const PH_EDGE := 18.0
const PH_MAP := 300.0
const PH_MAP_INSET := 15.0
const PH_TEAM_W := 300.0
const PH_TAB := Vector2(40.0, 66.0)
const PH_BTN := 72.0
const PH_BAG := 68.0
const PH_RIGHT := 100.0
const PH_SKILL := 162.0
const PH_SKILL_X := 194.0
const PH_SKILL_Y := [541.0, 329.0, 117.0]
const PH_COL_GAP := 216.0
const PH_PASSIVE_K := 0.62
const PH_INTERACT := 108.0
const PH_INTERACT_Y := 390.0
const PH_SHIELD_Y := 266.0
const PH_STRIP_W := 508.0
const PH_PING_W := 110.0
const PH_STRIP_H := 60.0
const PH_STRIP_RIGHT := 186.0
const PH_JOY := Vector2(420.0, 208.0)
const PH_INTERACT_TEXT := {"shop": "Dükkan", "smith": "Demirci", "house": "Kapı"}
const GEAR_ICON_MAP: Array[String] = [
	"................",
	"......####......",
	".....######.....",
	"..##.######.##..",
	"..############..",
	"...##########...",
	".#####....#####.",
	".####......####.",
	".####......####.",
	".#####....#####.",
	"...##########...",
	"..############..",
	"..##.######.##..",
	".....######.....",
	"......####......",
	"................",
]
const BAG_ICON_MAP: Array[String] = [
	"................",
	"......####......",
	".....#....#.....",
	".....#....#.....",
	"...##########...",
	"..############..",
	".##############.",
	".######..######.",
	".#####....#####.",
	".######..######.",
	".##############.",
	".##############.",
	".##############.",
	"..############..",
	"................",
	"................",
]
const CHEV_L_ICON_MAP: Array[String] = [
	"................",
	"................",
	"........##......",
	".......###......",
	"......###.......",
	".....###........",
	"....###.........",
	"...###..........",
	"...###..........",
	"....###.........",
	".....###........",
	"......###.......",
	".......###......",
	"........##......",
	"................",
	"................",
]
const CHEV_R_ICON_MAP: Array[String] = [
	"................",
	"................",
	"......##........",
	"......###.......",
	".......###......",
	"........###.....",
	".........###....",
	"..........###...",
	"..........###...",
	".........###....",
	"........###.....",
	".......###......",
	"......###.......",
	"......##........",
	"................",
	"................",
]
const HOUSE_ICON_MAP: Array[String] = [
	"................",
	".......##.......",
	"......####......",
	".....######.....",
	"....########....",
	"...##########...",
	"..############..",
	"...##########...",
	"...###....###...",
	"...###....###...",
	"...###....###...",
	"...###....###...",
	"...###....###...",
	"...##########...",
	"................",
	"................",
]
const MobileQuickChatScript := preload("res://scripts/mobile_quick_chat.gd")
const MobilePartyColumnScript := preload("res://scripts/mobile_party_column.gd")
var _ph_map_frame: Panel = null
var _ph_map_edge: ColorRect = null
var _ph_strip: Panel = null
var _ph_ping: Label = null
var _ph_chat_badge: Control = null
var _ph_badge_label: Label = null
var _ph_unread: int = 0
var _ph_recent: Array = []
var _ph_interact_icon: TextureRect = null
var _ph_interact_plate: PanelContainer = null
var _ph_interact_label: Label = null
var _ph_interact_kind: String = "?"
var _ph_quick_chat: Control = null
var _ph_party_column: Control = null
var _ph_send_btn: Button = null
var _ph_ping_timer: float = 0.0


class PhDisc extends Control:
	var color: Color = Color("#271a11")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, size.x * 0.5 * 0.87, color, true, -1.0, false)


func _ph_bounds() -> Vector4:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = MobileUIScript.safe_margins(get_viewport())
	return Vector4(safe.position.x, safe.position.y, vp.x - safe.size.x, vp.y - safe.size.y)


func _ph_place(c: Control, r: Rect2) -> void:
	if not is_instance_valid(c):
		return
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2.ONE
	c.offset_left = roundf(r.position.x)
	c.offset_top = roundf(r.position.y)
	c.offset_right = roundf(r.end.x)
	c.offset_bottom = roundf(r.end.y)


func _ph_icon_fit(b: Control, px: float = 48.0) -> void:
	if not is_instance_valid(b):
		return
	var ic: Control = b.get_node_or_null("Icon") as Control
	if ic == null:
		return
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.offset_left = -px * 0.5
	ic.offset_right = px * 0.5
	ic.offset_top = -px * 0.5 - 2.0
	ic.offset_bottom = px * 0.5 - 2.0


func _ph_hide_cluster_bars() -> void:
	var cluster: Control = get_node_or_null("CharacterCluster")
	if cluster == null:
		return
	for c in cluster.get_children():
		if c is CanvasItem and not (String(c.name) in ["LevelBadge", "LevelLabel"]):
			(c as CanvasItem).visible = false


func _ph_build_frames() -> void:
	var minimap: Control = get_node_or_null("MinimapControl")
	_ph_map_frame = Panel.new()
	_ph_map_frame.name = "PhoneMapFrame"
	_ph_map_frame.add_theme_stylebox_override("panel", UIKit.panel_style("hud_plaque"))
	_ph_map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ph_map_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ph_map_frame)
	_ph_map_edge = ColorRect.new()
	_ph_map_edge.name = "PhoneMapEdge"
	_ph_map_edge.color = HudTheme.OUTLINE
	_ph_map_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ph_map_edge)
	if minimap:
		move_child(_ph_map_frame, minimap.get_index())
		move_child(_ph_map_edge, minimap.get_index())
		minimap.set("square", true)
	_ph_strip = Panel.new()
	_ph_strip.name = "PhoneTopStrip"
	_ph_strip.add_theme_stylebox_override("panel", UIKit.panel_style("hud_plaque"))
	_ph_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ph_strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ph_strip)
	move_child(_ph_strip, 0)
	var groove := Control.new()
	groove.name = "Groove"
	groove.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ph_strip.add_child(groove)
	for i in 2:
		var g := ColorRect.new()
		g.color = HudTheme.OUTLINE if i == 0 else HudTheme.RIM_HI
		g.position = Vector2(i * 3.0, 0.0)
		g.size = Vector2(3.0, 36.0)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		groove.add_child(g)
	_ph_ping = Label.new()
	_ph_ping.name = "PhonePing"
	_ph_ping.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ph_ping.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(_ph_ping, 24, HudTheme.DIM, 0)
	add_child(_ph_ping)
	var empty := StyleBoxEmpty.new()
	_gold_indicator_normal_style = empty
	_gold_indicator_hover_style = null
	gold_indicator.add_theme_stylebox_override("panel", empty)
	gold_indicator_label.add_theme_font_size_override("font_size", 32)
	var gm: MarginContainer = gold_indicator.get_node_or_null("GoldMargin") as MarginContainer
	_ensure_shard_indicator()
	var sm: MarginContainer = _shard_indicator.get_child(0) as MarginContainer if _shard_indicator.get_child_count() > 0 else null
	for m: MarginContainer in [gm, sm]:
		if m:
			for side: String in ["top", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 0)
			for side2: String in ["left", "right"]:
				m.add_theme_constant_override("margin_" + side2, 2)
	_shard_indicator.add_theme_stylebox_override("panel", empty)
	if _shard_label:
		_shard_label.add_theme_font_size_override("font_size", 32)
	envanter_toggle_button.text = ""
	UIKit.style_button(envanter_toggle_button, "hud", true)
	if envanter_toggle_button.get_node_or_null("Icon") == null:
		var bi := TextureRect.new()
		bi.name = "Icon"
		bi.texture = HudTrayKit.BAG_ICON
		bi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bi.stretch_mode = TextureRect.STRETCH_SCALE
		bi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		envanter_toggle_button.add_child(bi)


func _ph_build_interact() -> void:
	var b := Button.new()
	b.name = "MobileInteract"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.visible = false
	add_child(b)
	var disc := PhDisc.new()
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(disc)
	var ring := TextureRect.new()
	ring.texture = ROUND_FRAME
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_SCALE
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ring)
	_ph_interact_icon = TextureRect.new()
	_ph_interact_icon.name = "Icon"
	_ph_interact_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ph_interact_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ph_interact_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_ph_interact_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(_ph_interact_icon)
	_ph_icon_fit(b, 48.0)
	_ph_interact_icon.offset_top += 2.0
	_ph_interact_icon.offset_bottom += 2.0
	mobile_interact_button = b
	_ph_interact_plate = PanelContainer.new()
	_ph_interact_plate.name = "MobileInteractPlate"
	_ph_interact_plate.add_theme_stylebox_override("panel", UIKit.panel_style("hud_plaque"))
	_ph_interact_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ph_interact_plate.visible = false
	_ph_interact_label = Label.new()
	_ph_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ph_interact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(_ph_interact_label, 24, HudTheme.TEXT, 0)
	_ph_interact_plate.add_child(_ph_interact_label)
	add_child(_ph_interact_plate)


func _ph_build_chat_badge() -> void:
	var badge := ColorRect.new()
	badge.name = "UnreadBadge"
	badge.color = HudTheme.OUTLINE
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size = Vector2(30, 30)
	badge.position = Vector2(PH_BTN - 20.0, -10.0)
	for part: Array in [[Color("#a8403a"), Vector2(3, 3), Vector2(24, 24)], [Color("#cf6a58"), Vector2(3, 3), Vector2(24, 3)]]:
		var r := ColorRect.new()
		r.color = part[0]
		r.position = part[1]
		r.size = part[2]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(r)
	_ph_badge_label = Label.new()
	_ph_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ph_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ph_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ph_badge_label.position = Vector2(0, -2)
	_ph_badge_label.size = Vector2(30, 30)
	UIKit.style_label(_ph_badge_label, 24, HudTheme.TEXT, 0)
	badge.add_child(_ph_badge_label)
	badge.visible = false
	mobile_chat_button.add_child(badge)
	_ph_chat_badge = badge


func _ph_update_badge() -> void:
	if not is_instance_valid(_ph_chat_badge):
		return
	_ph_chat_badge.visible = _ph_unread > 0
	_ph_badge_label.text = str(mini(_ph_unread, 9)) if _ph_unread < 10 else "9+"


func _ph_toggle_quick_chat() -> void:
	if not is_instance_valid(_ph_quick_chat):
		_ph_quick_chat = MobileQuickChatScript.new()
		_ph_quick_chat.name = "MobileQuickChat"
		_ph_quick_chat.visible = false
		(_chat_layer if _chat_layer else self).add_child(_ph_quick_chat)
		_ph_quick_chat.connect("quick_message", func(t: String) -> void:
			_ph_quick_chat.visible = false
			_send_chat_message(t))
		_ph_quick_chat.connect("write_requested", func() -> void:
			_ph_quick_chat.visible = false
			_open_chat_input())
		_ph_quick_chat.connect("close_requested", func() -> void: _ph_quick_chat.visible = false)
	if _ph_quick_chat.visible:
		_ph_quick_chat.visible = false
	else:
		_close_chat_input()
		var b: Vector4 = _ph_bounds()
		_ph_quick_chat.position = Vector2(b.x + PH_EDGE + PH_MAP + 16.0, b.y + 110.0)
		_ph_quick_chat.call("set_recent", _ph_recent)
		_ph_quick_chat.visible = true
		_ph_unread = 0
		_ph_update_badge()
	UISound.play_click()


func _ph_interact_kind_now() -> String:
	for n in get_tree().get_nodes_in_group(&"interact_prompt"):
		if not (n is CanvasItem) or not (n as CanvasItem).is_visible_in_tree():
			continue
		var p: Node = n
		while p != null:
			var sc: Script = p.get_script() as Script
			if sc != null:
				var path: String = sc.resource_path
				if path.ends_with("traveling_merchant.gd"):
					return "shop"
				if path.ends_with("weapon_shop.gd"):
					return "smith"
				if path.ends_with("house_interior.gd"):
					return "house"
			p = p.get_parent()
	return ""


func _ph_ping_ms() -> int:
	if not NetworkManager.net_active(self) or not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		return -1
	var mp: MultiplayerPeer = multiplayer.multiplayer_peer
	if mp is ENetMultiplayerPeer:
		var peer: ENetPacketPeer = (mp as ENetMultiplayerPeer).get_peer(1)
		if peer != null:
			return int(peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return NetworkManager.host_rtt_ms()


var _ph_modal_timer: float = 0.0
var _ph_party_suppressed: bool = false


func _ph_modal_open() -> bool:
	if _mobile_hud_panel_open():
		return true
	for g: StringName in [&"reading_ui", &"gamepad_modal", &"phone_fullscreen"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion() and ReadingUiWatcherScript._is_shown(n):
				return true
	return false


func _ph_tick(delta: float) -> void:
	if is_instance_valid(_ph_interact_plate) and is_instance_valid(mobile_interact_button):
		var show: bool = mobile_interact_button.visible
		_ph_interact_plate.visible = show
		if show:
			var kind: String = _ph_interact_kind_now()
			if kind != _ph_interact_kind:
				_ph_interact_kind = kind
				_ph_interact_label.text = str(PH_INTERACT_TEXT.get(kind, "Kullan"))
				_ph_interact_icon.texture = _pixel_icon_texture(HOUSE_ICON_MAP if kind == "house" else BAG_ICON_MAP, HudTheme.PRICE)
			var br: Rect2 = mobile_interact_button.get_global_rect()
			var ps: Vector2 = _ph_interact_plate.get_combined_minimum_size()
			_ph_interact_plate.size = ps
			_ph_interact_plate.position = Vector2(roundf(br.get_center().x - ps.x * 0.5), roundf(br.end.y - 2.0))
	_ph_modal_timer -= delta
	if _ph_modal_timer <= 0.0:
		_ph_modal_timer = 0.1
		var modal: bool = _ph_modal_open()
		if modal != _ph_party_suppressed:
			_ph_party_suppressed = modal
			get_tree().call_group(&"party_panel", &"set_suppressed", "phone_modal", modal)
	_ph_ping_timer -= delta
	if _ph_ping_timer <= 0.0 and is_instance_valid(_ph_ping):
		_ph_ping_timer = 0.5
		var ms: int = _ph_ping_ms()
		_ph_ping.text = (Loc.t("%d ms") % ms) if ms >= 0 else ""


func _layout_mobile_top_right() -> void:
	if not is_instance_valid(_ph_strip):
		return
	var b: Vector4 = _ph_bounds()
	_ph_place(envanter_toggle_button, Rect2(b.z - PH_RIGHT - PH_BAG - 2.0, b.y + 108.0, PH_BAG, PH_BAG))
	_ph_icon_fit(envanter_toggle_button)
	var sw: float = PH_STRIP_W + (PH_PING_W if _ph_ping_ms() >= 0 else 0.0)
	var r := Rect2(b.z - PH_STRIP_RIGHT - sw, b.y + 26.0, sw, PH_STRIP_H)
	_ph_place(_ph_strip, r)
	var cy: float = r.position.y + 29.0
	var x: float = r.position.x + 16.0
	var cluster: Control = get_node_or_null("CharacterCluster")
	if cluster:
		_ph_place(cluster, Rect2(x, cy - 26.0, 52.0, 52.0))
		_cluster_rect(cluster, "LevelBadge", Rect2(0, 0, 52, 52))
		_cluster_rect(cluster, "LevelLabel", Rect2(0, 0, 52, 52))
	x += 52.0 + 18.0
	var groove: Control = _ph_strip.get_node_or_null("Groove") as Control
	if groove:
		groove.position = Vector2(roundf(x - r.position.x), 12.0)
	x += 6.0 + 18.0
	if revive_hearts:
		revive_hearts.set_anchors_preset(Control.PRESET_TOP_LEFT)
		revive_hearts.pivot_offset = Vector2.ZERO
		revive_hearts.scale = Vector2.ONE * 1.2
		revive_hearts.offset_left = x
		revive_hearts.offset_top = roundf(cy - 19.0)
		revive_hearts.offset_right = x + 90.0
		revive_hearts.offset_bottom = revive_hearts.offset_top + 32.0
	x += 108.0 + 20.0
	for pair: Array in [[gold_indicator, 150.0], [_shard_indicator, 110.0]]:
		var ind: Control = pair[0]
		if is_instance_valid(ind):
			ind.reset_size()
			var m: Vector2 = ind.get_combined_minimum_size()
			_ph_place(ind, Rect2(x, roundf(cy - m.y * 0.5), m.x, m.y))
			ind.visible = true
		x += float(pair[1])
	_ph_place(_ph_ping, Rect2(x, r.position.y + 2.0, maxf(0.0, r.end.x - x - 12.0), PH_STRIP_H - 4.0))


func _setup_mobile_hud() -> void:
	if not MobileUIScript.enabled or not is_inside_tree() or touch_controls != null:
		return
	if is_instance_valid(dock_frame):
		dock_frame.visible = false
	_ph_hide_cluster_bars()
	for icon in [skill_icon, skill2_icon, skill3_icon, spirit_icon, passive_icon]:
		if icon:
			_apply_mobile_skill_look(icon, icon == spirit_icon)
	touch_controls = TouchControlsScript.new()
	touch_controls.name = "TouchControls"
	touch_controls.extra_block = _mobile_hud_panel_open
	add_child(touch_controls)
	for pair in [[skill_icon, &"skill"], [skill2_icon, &"skill2"], [skill3_icon, &"skill3"], [spirit_icon, &"skill4"]]:
		if pair[0]:
			touch_controls.register_button(pair[0], pair[1])
	mobile_pause_button = _make_mobile_icon_button("MobilePause", GEAR_ICON_MAP)
	mobile_pause_button.visible = true
	touch_controls.register_button(mobile_pause_button, &"ui_cancel", false)
	touch_controls.pause_button = mobile_pause_button
	_ph_build_interact()
	touch_controls.register_button(mobile_interact_button, &"interact", true)
	touch_controls.interact_button = mobile_interact_button
	for act: StringName in [&"mobile_party_toggle", &"mobile_chat_open", &"mobile_party_stats"]:
		if not InputMap.has_action(act):
			InputMap.add_action(act)
	mobile_party_toggle = _make_mobile_icon_button("MobilePartyToggle", CHEV_L_ICON_MAP)
	touch_controls.register_button(mobile_party_toggle, &"mobile_party_toggle", false)
	mobile_chat_button = _make_mobile_icon_button("MobileChat", CHAT_ICON_MAP)
	touch_controls.register_button(mobile_chat_button, &"mobile_chat_open", false)
	_ph_build_chat_badge()
	mobile_shield_button = _make_mobile_icon_button("MobileManaShield", SHIELD_ICON_MAP)
	mobile_shield_button.visible = ShieldEnchantDefs.can_toggle()
	touch_controls.register_button(mobile_shield_button, &"mana_shield", false)
	mobile_stats_button = _make_mobile_button("MobileStats", "İstatistik")
	mobile_stats_button.visible = false
	touch_controls.register_button(mobile_stats_button, &"mobile_party_stats", false)
	touch_controls.joy_exclude = _mobile_joy_exclude
	_ph_build_frames()
	_ph_party_column = MobilePartyColumnScript.new()
	_ph_party_column.name = "PhonePartyColumn"
	_ph_party_column.visible = false
	add_child(_ph_party_column)
	_ability_layout_sig = ""
	_layout_ability_icons()
	_update_ability_bar_frame()
	_layout_shop_inventory_buttons()
	_fit_mobile_inventory_panels.call_deferred()
	if not get_viewport().size_changed.is_connected(_on_phone_viewport_resized):
		get_viewport().size_changed.connect(_on_phone_viewport_resized)
	if UISound.has_signal(&"touch_settings_changed") and not UISound.touch_settings_changed.is_connected(_on_touch_settings_changed):
		UISound.touch_settings_changed.connect(_on_touch_settings_changed)


func _on_touch_settings_changed() -> void:
	if not MobileUIScript.enabled or touch_controls == null:
		return
	_ability_layout_sig = ""
	_layout_mobile_ability_icons()


func _on_phone_viewport_resized() -> void:
	if not MobileUIScript.enabled or touch_controls == null:
		return
	_layout_mobile_hud.call_deferred()
	_layout_mobile_status_bar.call_deferred()
	_fit_mobile_inventory_panels.call_deferred()


func _fit_mobile_inventory_panels() -> void:
	var panels: Array[Control] = []
	for c in [stats_panel_instance, inventory_panel_instance]:
		if c is Control and is_instance_valid(c):
			panels.append(c)
	if panels.is_empty():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = MobileUIScript.safe_margins(get_viewport())
	var room: float = vp.x - safe.position.x - safe.size.x - 48.0
	var gap: float = 24.0
	var stats_w: float = clampf(roundf(room * 0.42), 760.0, 900.0)
	var inv_w: float = minf(1240.0, room - stats_w - gap)
	var x0: float = safe.position.x + roundf((vp.x - safe.position.x - safe.size.x - (stats_w + gap + inv_w)) * 0.5)
	var h: float = minf(1000.0, vp.y - 80.0)
	var y0: float = roundf((vp.y - h) * 0.5)
	var rail_w: float = 140.0
	x0 = safe.position.x + 24.0
	var full_w: float = vp.x - safe.position.x - safe.size.x - 48.0 - rail_w - gap
	stats_w = full_w
	inv_w = full_w
	if _mobile_inv_dim == null:
		_mobile_inv_dim = ColorRect.new()
		_mobile_inv_dim.name = "MobileInventoryDim"
		_mobile_inv_dim.color = Color(HudTheme.DEEP, 0.6)
		_mobile_inv_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		_mobile_inv_dim.visible = false
		_mobile_inv_dim.gui_input.connect(func(e: InputEvent) -> void:
			if (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed):
				if inventory_panel_instance.visible:
					_on_envanter_toggle())
		add_child(_mobile_inv_dim)
	var top_layer: Node = inventory_panel_instance.get_parent()
	for c in [_mobile_inv_dim, inventory_panel_instance, stats_panel_instance]:
		if c is Node and is_instance_valid(c) and top_layer != null:
			if c.get_parent() != top_layer:
				(c as Node).reparent(top_layer, false)
			top_layer.move_child(c, top_layer.get_child_count() - 1)
	var panel_rect := Rect2(x0 + rail_w + gap, y0, full_w, h)
	if stats_panel_instance.has_method("apply_mobile_layout"):
		stats_panel_instance.call("apply_mobile_layout", panel_rect)
	if inventory_panel_instance.has_method("apply_mobile_layout"):
		inventory_panel_instance.call("apply_mobile_layout", panel_rect)
	_ph_build_inv_rail(top_layer, Rect2(x0, y0, rail_w, h))
	if is_instance_valid(_ph_inv_rail) and _ph_inv_rail.get_parent() == top_layer and _mobile_inv_dim.get_parent() == top_layer:
		top_layer.move_child(_ph_inv_rail, _mobile_inv_dim.get_index() + 1)


func _mobile_hud_panel_open() -> bool:
	return (stats_panel_instance != null and stats_panel_instance.visible) \
			or (inventory_panel_instance != null and inventory_panel_instance.visible)


func _make_mobile_button(n: String, text: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 26)
	UIKit.style_button(b, "hud")
	add_child(b)
	return b


func _apply_mobile_skill_look(icon: Control, spirit: bool) -> void:
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: TextureRect = icon.get_node_or_null("BG") as TextureRect
	if bg:
		bg.texture = ROUND_FRAME_SPIRIT if spirit else ROUND_FRAME
		bg.modulate = Color.WHITE
	var key: CanvasItem = icon.get_node_or_null("KeyLabel") as CanvasItem
	if key:
		key.visible = false
	var sz: float = SPIRIT_ICON_BASE_SIZE
	icon.set("frame_border", sz * MOBILE_RING_PX / 54.0)
	var mat := ShaderMaterial.new()
	mat.shader = ROUND_MASK_SHADER
	mat.set_shader_parameter("merkez", Vector2(sz, sz) * 0.5)
	mat.set_shader_parameter("yaricap", sz * 0.5 - sz * MOBILE_RING_PX / 54.0 + 0.6)
	icon.material = mat


func _mobile_column() -> Array:
	var col: Array = []
	for icon in [skill_icon, skill2_icon, skill3_icon, spirit_icon, passive_icon]:
		if icon and icon.visible:
			col.append(icon)
	return col


func _mobile_skill_k() -> float:
	return MOBILE_SKILL_PX * MobileUIScript.HUD_SCALE / SPIRIT_ICON_BASE_SIZE


func _mobile_column_height(col: Array) -> float:
	var sz: float = SPIRIT_ICON_BASE_SIZE
	var gap: float = MOBILE_SKILL_GAP * MobileUIScript.HUD_SCALE / _mobile_skill_k()
	var h: float = 0.0
	for i in col.size():
		h += sz * (MOBILE_PASSIVE_K if col[i] == passive_icon else 1.0)
		if i > 0:
			h += gap
	return h


func _layout_mobile_ability_icons() -> bool:
	var sz: float = SPIRIT_ICON_BASE_SIZE
	var k: float = PH_SKILL / sz
	var dx: float = PH_COL_GAP / k
	var dy1: float = (float(PH_SKILL_Y[0]) - float(PH_SKILL_Y[1])) / k
	var dy2: float = (float(PH_SKILL_Y[0]) - float(PH_SKILL_Y[2])) / k
	var us: float = clampf(float(UISound.get("touch_button_scale_percent")) / 100.0, 0.8, 1.3)
	var slots: Array = [[skill3_icon, Vector2(dx, 0.0), us], [skill2_icon, Vector2(dx, dy1), us], [skill_icon, Vector2(dx, dy2), us],
			[spirit_icon, Vector2(0.0, dy2), us], [passive_icon, Vector2(0.0, 0.0), PH_PASSIVE_K]]
	var sig: String = "ph%d" % roundi(us * 100.0)
	for s: Array in slots:
		var c: Control = s[0]
		if c == null:
			continue
		var kk: float = float(s[2])
		var at: Vector2 = s[1]
		c.pivot_offset = Vector2.ZERO
		c.scale = Vector2.ONE * kk
		c.offset_left = at.x + sz * (1.0 - kk) * 0.5
		c.offset_top = at.y + sz * (1.0 - kk) * 0.5
		c.offset_right = c.offset_left + sz
		c.offset_bottom = c.offset_top + sz
		sig += "," + c.name + ("1" if c.visible else "0")
	if sig == _ability_layout_sig:
		return false
	_ability_layout_sig = sig
	return true


func _layout_mobile_hud() -> void:
	var bar: Control = get_node_or_null("SkillBar")
	if bar == null:
		return
	_ph_hide_cluster_bars()
	var b: Vector4 = _ph_bounds()
	var k: float = PH_SKILL / SPIRIT_ICON_BASE_SIZE
	var lx: float = b.z - PH_SKILL_X - PH_COL_GAP - PH_SKILL * 0.5
	var ty: float = b.w - float(PH_SKILL_Y[0]) - PH_SKILL * 0.5
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.pivot_offset = Vector2.ZERO
	bar.scale = Vector2.ONE * k
	bar.offset_left = roundf(lx)
	bar.offset_top = roundf(ty)
	bar.offset_right = bar.offset_left + (PH_COL_GAP + PH_SKILL) / k
	bar.offset_bottom = bar.offset_top + (float(PH_SKILL_Y[0]) - float(PH_SKILL_Y[2]) + PH_SKILL) / k
	_ability_layout_sig = ""
	_layout_mobile_ability_icons()
	var mm := Rect2(b.x + PH_EDGE, b.y + PH_EDGE, PH_MAP, PH_MAP)
	var inner: Rect2 = mm.grow(-PH_MAP_INSET)
	_ph_place(_ph_map_frame, mm)
	_ph_place(_ph_map_edge, inner.grow(3.0))
	var minimap: Control = get_node_or_null("MinimapControl")
	if minimap:
		minimap.set("square", true)
		var box: float = minimap.custom_minimum_size.x
		var s: float = inner.size.x / maxf(1.0, box - 4.0)
		minimap.set_anchors_preset(Control.PRESET_TOP_LEFT)
		minimap.pivot_offset = Vector2.ZERO
		minimap.scale = Vector2.ONE * s
		minimap.offset_left = inner.position.x - 2.0 * s
		minimap.offset_top = inner.position.y - 2.0 * s
		minimap.offset_right = minimap.offset_left + box
		minimap.offset_bottom = minimap.offset_top + box
	_ph_place(mobile_chat_button, Rect2(mm.end.x + 16.0, mm.position.y, PH_BTN, PH_BTN))
	_ph_icon_fit(mobile_chat_button)
	_ph_place(mobile_pause_button, Rect2(b.z - PH_RIGHT - PH_BTN, b.y + 20.0, PH_BTN, PH_BTN))
	_ph_icon_fit(mobile_pause_button)
	_layout_mobile_top_right()
	var ic := Vector2(b.z - PH_SKILL_X - PH_COL_GAP, b.w - PH_INTERACT_Y)
	_ph_place(mobile_interact_button, Rect2(ic - Vector2.ONE * PH_INTERACT * 0.5, Vector2.ONE * PH_INTERACT))
	var sc := Vector2(b.z - PH_SKILL_X - PH_COL_GAP, b.w - PH_SHIELD_Y)
	_ph_place(mobile_shield_button, Rect2(sc - Vector2.ONE * PH_BTN * 0.5, Vector2.ONE * PH_BTN))
	_ph_icon_fit(mobile_shield_button)
	if touch_controls:
		touch_controls.rest_center = Vector2(b.x + PH_JOY.x, b.w - PH_JOY.y)
	_fit_mobile_party()


const MOBILE_PARTY_SCALE := 0.8
const MOBILE_CHAT_K := 2.0
const MOBILE_CHAT_FONT := 16
const MOBILE_CHAT_W := 300.0
const MOBILE_CHAT_H := 138.0
const MOBILE_TOGGLE_SIZE := Vector2(56.0, 56.0)
const MOBILE_STATS_MIN_W := 76.0
const PARTY_ICON_MAP: Array[String] = [
	"................",
	"......####......",
	".....######.....",
	".##..######..##.",
	"####.######.####",
	"####.######.####",
	".##...####...##.",
	"................",
	".##...####...##.",
	"####.######.####",
	"####.######.####",
	"####.######.####",
	"####.######.####",
	".....######.....",
	".....######.....",
	"................",
]
const SHIELD_ICON_MAP: Array[String] = [
	"................",
	"..############..",
	"..############..",
	"..############..",
	"..############..",
	"..############..",
	"..############..",
	"..############..",
	"...##########...",
	"...##########...",
	"....########....",
	".....######.....",
	"......####......",
	".......##.......",
	"................",
	"................",
]
const CHAT_ICON_MAP: Array[String] = [
	"................",
	"................",
	"..############..",
	".##############.",
	".##############.",
	".##############.",
	".###..#..#..###.",
	".###..#..#..###.",
	".##############.",
	".##############.",
	"..############..",
	"....###.........",
	"....##..........",
	"....#...........",
	"................",
	"................",
]
var _mobile_party_h: float = -1.0
var _mobile_party_open: bool = true


func _toggle_mobile_party() -> void:
	_mobile_party_open = not _mobile_party_open
	var party: Node = get_node_or_null("PartyPanelLayer/PartyPanel")
	if party and party.has_method("set_collapsed"):
		party.call("set_collapsed", not _mobile_party_open)
	if is_instance_valid(mobile_party_toggle):
		var ic: TextureRect = mobile_party_toggle.get_node_or_null("Icon") as TextureRect
		if ic:
			ic.texture = _pixel_icon_texture(CHEV_L_ICON_MAP if _mobile_party_open else CHEV_R_ICON_MAP)
	UISound.play_click()
	_fit_mobile_party()


func _pixel_icon_texture(map: Array[String], ink: Color = HudTheme.TEXT) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == "#":
				img.set_pixel(x, y, ink)
	return ImageTexture.create_from_image(img)


func _make_mobile_icon_button(n: String, map: Array[String]) -> Button:
	var b: Button = _make_mobile_button(n, "")
	b.visible = false
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = _pixel_icon_texture(map)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 10.0
	icon.offset_top = 9.0
	icon.offset_right = -10.0
	icon.offset_bottom = -11.0
	b.add_child(icon)
	return b


func _mobile_joy_exclude() -> Array:
	var out: Array = []
	var party: Node = get_node_or_null("PartyPanelLayer/PartyPanel")
	if party and party.has_method("touch_blocking_controls"):
		out.append_array(party.call("touch_blocking_controls"))
	if _chat_input and _chat_input.visible:
		out.append(_chat_input)
	if is_instance_valid(_ph_send_btn) and _ph_send_btn.visible:
		out.append(_ph_send_btn)
	if is_instance_valid(_ph_quick_chat) and _ph_quick_chat.visible:
		out.append(_ph_quick_chat)
	if _chat_scroll and is_instance_valid(_chat_scroll) and TouchScrollScript._scrollable(_chat_scroll):
		out.append(_chat_scroll)
	return out


func _open_mobile_stats() -> void:
	var party: Node = get_node_or_null("PartyPanelLayer/PartyPanel")
	if party == null or not party.has_method("toggle_stats_popup"):
		return
	if not _mobile_party_open:
		_toggle_mobile_party()
	party.call("toggle_stats_popup", mobile_stats_button)


func _fit_mobile_party() -> void:
	var party: Control = get_node_or_null("PartyPanelLayer/PartyPanel") as Control
	if party == null:
		return
	var bg: Control = party.get_node_or_null("Background") as Control
	var b: Vector4 = _ph_bounds()
	var x0: float = b.x + PH_EDGE
	var top: float = b.y + PH_EDGE + PH_MAP + 16.0
	var w: float = bg.size.x if bg and bg.size.x > 0.0 else 270.0
	_mobile_party_h = bg.size.y if bg else 0.0
	var s: float = PH_TEAM_W / w
	var has_allies: bool = party.has_method("has_allies") and bool(party.call("has_allies"))
	var joy_top: float = b.w - PH_JOY.y - TouchControlsScript.JOY_RADIUS * MobileUIScript.HUD_SCALE - 24.0
	if party.has_method("set_footer_visible"):
		party.call("set_footer_visible", true)
	if party.has_method("set_footer_text"):
		party.call("set_footer_text", "İstatistik")
		party.call("set_footer_full_width", true)
	if party.has_method("set_max_list_height"):
		party.call("set_max_list_height", maxf(60.0, (joy_top - top) / s - 46.0))
	party.set_anchors_preset(Control.PRESET_TOP_LEFT)
	party.pivot_offset = Vector2.ZERO
	party.scale = Vector2.ONE * s
	party.offset_left = x0 + w * s
	party.offset_right = party.offset_left
	party.offset_top = top
	party.offset_bottom = top
	var open: bool = _mobile_party_open
	var tab := Rect2(x0 + PH_TEAM_W + 6.0, top, PH_TAB.x, PH_TAB.y) if open else Rect2(x0 + 76.0, top + 6.0, PH_TAB.x, 60.0)
	if is_instance_valid(mobile_party_toggle):
		mobile_party_toggle.visible = has_allies
		_ph_place(mobile_party_toggle, tab)
		_ph_icon_fit(mobile_party_toggle, 32.0)
	if is_instance_valid(_ph_party_column):
		_ph_party_column.visible = has_allies and not open
		_ph_place(_ph_party_column, Rect2(x0 + 9.0, top, 60.0, maxf(80.0, joy_top - top)))
	if is_instance_valid(mobile_chat_button):
		mobile_chat_button.visible = has_allies or NetworkManager.net_active(self)
	if is_instance_valid(mobile_stats_button):
		mobile_stats_button.visible = false
	var fx: float = (tab.end.x + 18.0) if has_allies else x0
	var chat_panel: Control = _chat_layer.get_node_or_null("ChatPanel") as Control if _chat_layer else null
	if chat_panel:
		chat_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		chat_panel.grow_vertical = Control.GROW_DIRECTION_END
		chat_panel.pivot_offset = Vector2.ZERO
		chat_panel.scale = Vector2.ONE * MOBILE_CHAT_K
		chat_panel.offset_left = fx
		chat_panel.offset_top = top + 10.0
		chat_panel.offset_right = fx + MOBILE_CHAT_W
		chat_panel.offset_bottom = top + 10.0 + MOBILE_CHAT_H


func _place_mobile_button(b: Button, preset: int, corner: Vector2, base: Vector2) -> void:
	var u: float = MobileUIScript.HUD_SCALE
	b.set_anchors_preset(preset)
	b.pivot_offset = Vector2.ZERO
	b.scale = Vector2.ONE * u
	b.offset_left = corner.x - base.x * u
	b.offset_right = b.offset_left + base.x
	b.offset_top = corner.y - base.y * u if preset == Control.PRESET_BOTTOM_RIGHT else corner.y
	b.offset_bottom = b.offset_top + base.y


var _perf_measure_on: bool = false
func _mobile_perf_text() -> String:
	var vp_rid: RID = get_viewport().get_viewport_rid()
	if not _perf_measure_on:
		RenderingServer.viewport_set_measure_render_time(vp_rid, true)
		_perf_measure_on = true
	var fps: float = Engine.get_frames_per_second()
	var frame_ms: float = 1000.0 / maxf(fps, 1.0)
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var enemies: int = get_tree().get_nodes_in_group("enemies").size()
	return Loc.t("FPS %d | kare %.1f ms | GPU %.1f ms | çizim %d | yaratık %d") % [int(fps), frame_ms, gpu_ms, draws, enemies]


func _layout_mobile_status_bar() -> void:
	if not is_instance_valid(status_bar):
		return
	if status_bar.get_parent() != self:
		status_bar.reparent(self, false)
	var b: Vector4 = _ph_bounds()
	var k: float = 1.2
	var w: float = 360.0
	var right: float = b.z - PH_STRIP_RIGHT
	status_bar.pivot_offset = Vector2.ZERO
	status_bar.scale = Vector2.ONE * k
	status_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status_bar.offset_left = roundf(right - w * k)
	status_bar.offset_right = status_bar.offset_left + w
	status_bar.offset_top = b.y + 26.0 + PH_STRIP_H + 10.0
	status_bar.offset_bottom = status_bar.offset_top + STATUS_ROW_HEIGHT
	if status_buff_row:
		status_buff_row.offset_left = 0.0
		status_buff_row.offset_right = w * 0.5 - STATUS_CENTER_GAP
		status_buff_row.offset_top = 0.0
		status_buff_row.offset_bottom = STATUS_ROW_HEIGHT
	if status_debuff_row:
		status_debuff_row.offset_left = w * 0.5 + STATUS_CENTER_GAP
		status_debuff_row.offset_right = w
		status_debuff_row.offset_top = 0.0
		status_debuff_row.offset_bottom = STATUS_ROW_HEIGHT


func _cluster_rect(cluster: Control, n: String, r: Rect2) -> void:
	var c: Control = cluster.get_node_or_null(n) as Control
	if c == null:
		return
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


func _create_status_bar() -> void:
	if not is_inside_tree():
		return
	var bar: Control = get_node_or_null("SkillBar")
	if not bar or bar.has_node("StatusBar"):
		return
	var root := Control.new()
	root.name = "StatusBar"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(root)
	status_bar = root

	var buffs := HBoxContainer.new()
	buffs.name = "BuffRow"
	buffs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buffs.add_theme_constant_override("separation", 4)
	buffs.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(buffs)
	status_buff_row = buffs

	var debuffs := HBoxContainer.new()
	debuffs.name = "DebuffRow"
	debuffs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debuffs.add_theme_constant_override("separation", 4)
	debuffs.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(debuffs)
	status_debuff_row = debuffs


const STATUS_ROW_HEIGHT := 42.0
const STATUS_CENTER_GAP := 4.0


func _update_status_bar_layout() -> void:
	if not is_instance_valid(status_bar):
		return
	if MobileUIScript.enabled and touch_controls != null:
		_layout_mobile_status_bar()
		return
	var w: float = DOCK_SMALL_X + DOCK_SMALL_PX
	var h: float = STATUS_ROW_HEIGHT * DOCK_STATUS_SCALE
	status_bar.pivot_offset = Vector2.ZERO
	status_bar.scale = Vector2.ONE * DOCK_STATUS_SCALE
	status_bar.offset_left = 0.0
	status_bar.offset_top = roundf(-DOCK_PAD.y - DOCK_STATUS_GAP - h - (DOCK_EAR_LIFT if _status_lifted else 0.0))
	w /= DOCK_STATUS_SCALE
	status_bar.offset_right = w
	status_bar.offset_bottom = status_bar.offset_top + STATUS_ROW_HEIGHT
	if status_buff_row:
		status_buff_row.offset_left = 0.0
		status_buff_row.offset_right = w * 0.5 - STATUS_CENTER_GAP
		status_buff_row.offset_top = 0.0
		status_buff_row.offset_bottom = STATUS_ROW_HEIGHT
	if status_debuff_row:
		status_debuff_row.offset_left = w * 0.5 + STATUS_CENTER_GAP
		status_debuff_row.offset_right = w
		status_debuff_row.offset_top = 0.0
		status_debuff_row.offset_bottom = STATUS_ROW_HEIGHT


func _update_status_bar() -> void:
	var lift: bool = is_instance_valid(evo_upgrade) and evo_upgrade.has_marks()
	if lift != _status_lifted:
		_status_lifted = lift
		_update_status_bar_layout()
	if not is_instance_valid(status_buff_row) or not is_instance_valid(status_debuff_row):
		return
	if not player or not is_instance_valid(player) or not player.has_method("get_status_effects"):
		_sync_status_row(status_buff_row, [])
		_sync_status_row(status_debuff_row, [])
		return
	var effects: Array = player.get_status_effects()
	var buffs: Array = []
	var debuffs: Array = []
	for e in effects:
		if bool(e.get("is_buff", true)):
			buffs.append(e)
		else:
			debuffs.append(e)
	_sync_status_row(status_buff_row, buffs)
	_sync_status_row(status_debuff_row, debuffs)


func _sync_status_row(row: HBoxContainer, effects: Array) -> void:
	var seen: Dictionary = {}
	for e in effects:
		var id: String = str(e.get("id", ""))
		if id.is_empty():
			continue
		seen[id] = true
		var badge: Control = row.get_node_or_null(id)
		if not is_instance_valid(badge):
			badge = StatusEffectBadgeScene.instantiate()
			badge.name = id
			row.add_child(badge)
		if badge.has_method("apply"):
			badge.call("apply", e)
	for child in row.get_children():
		if not seen.has(child.name):
			child.queue_free()


const BAR_FRAME_PATCH_LEFT := 40
const BAR_FRAME_PATCH_RIGHT := 12
const BAR_FRAME_HEIGHT := 44.0
const BAR_SLOT_TOP := 12.0
const BAR_SLOT_HEIGHT := 20.0
const BAR_FRAME_TOPS := [4.0, 52.0]
const BAR_VALUE_FONT_SIZE := 24
const BAR_FILL_ROUND := preload("res://assets/ui/kit/hud_bar_fill_round.png")
const BAR_UNDER_WIDE := preload("res://assets/ui/kit/hud_bar_under_wide.png")
const BAR_ROUND_MARGIN := 10


func _layout_bar_kit() -> void:
	var cluster: Node = get_node_or_null("CharacterCluster")
	if cluster == null:
		return
	var sets := [["HealthBar", "HealthBarFrame", "HealthValueLabel"], ["ShieldBar", "ShieldBarFrame", "ShieldValueLabel"]]
	for i in sets.size():
		var names: Array = sets[i]
		var bar: Control = cluster.get_node_or_null(names[0]) as Control
		var frame: NinePatchRect = cluster.get_node_or_null(names[1]) as NinePatchRect
		var lbl: Label = cluster.get_node_or_null(names[2]) as Label
		if bar == null or frame == null:
			continue
		var top: float = BAR_FRAME_TOPS[i]
		frame.patch_margin_left = BAR_FRAME_PATCH_LEFT
		frame.patch_margin_right = BAR_FRAME_PATCH_RIGHT
		frame.patch_margin_top = 0
		frame.patch_margin_bottom = 0
		frame.offset_top = top
		frame.offset_bottom = top + BAR_FRAME_HEIGHT
		bar.offset_left = frame.offset_left + BAR_FRAME_PATCH_LEFT
		bar.offset_right = frame.offset_right - BAR_FRAME_PATCH_RIGHT
		bar.offset_top = top + BAR_SLOT_TOP
		bar.offset_bottom = bar.offset_top + BAR_SLOT_HEIGHT
		var tpb := bar as TextureProgressBar
		if tpb != null:
			tpb.texture_progress = null
			tpb.texture_under = BAR_UNDER_WIDE
			tpb.nine_patch_stretch = true
			tpb.stretch_margin_left = 2
			tpb.stretch_margin_right = 2
			tpb.stretch_margin_top = 0
			tpb.stretch_margin_bottom = 0
			tpb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if not tpb.has_node("RoundFill"):
				var fill := NinePatchRect.new()
				fill.name = "RoundFill"
				fill.texture = BAR_FILL_ROUND
				fill.patch_margin_left = BAR_ROUND_MARGIN
				fill.patch_margin_right = BAR_ROUND_MARGIN
				fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tpb.add_child(fill)
				tpb.value_changed.connect(func(_v: float) -> void: _refresh_round_fill(tpb))
				tpb.resized.connect(func() -> void: _refresh_round_fill(tpb))
			_refresh_round_fill(tpb)
		if lbl:
			lbl.offset_left = bar.offset_left
			lbl.offset_right = bar.offset_right
			lbl.offset_top = bar.offset_top - 4.0
			lbl.offset_bottom = bar.offset_bottom + 4.0
			lbl.add_theme_font_size_override("font_size", BAR_VALUE_FONT_SIZE)
			lbl.add_theme_constant_override("outline_size", 6)


func _setup_portrait() -> void:
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	if def.has("portrait"):
		var tex: Texture2D = load(def["portrait"])
		if not MobileUIScript.enabled:
			var face: Texture2D = PortraitFaceScript.face(GameManager.selected_char_id, PortraitFaceScript.PANEL_N)
			if face:
				tex = face
		if tex:
			portrait.texture = tex
			_fit_portrait_pixel_perfect(tex)
	_add_portrait_backdrop()
	_add_portrait_theme_bg()
	level_label.add_theme_color_override("font_color", HudTheme.TEXT)
	level_label.add_theme_constant_override("outline_size", 0)


func _add_portrait_backdrop() -> void:
	var clip: Control = portrait.get_parent() as Control
	if clip == null or clip.has_node("PortraitBG"):
		return
	if not MobileUIScript.enabled:
		return
	var bg := TextureRect.new()
	bg.name = "PortraitBG"
	bg.texture = UIKit.tex("hud_avatar_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(bg)
	clip.move_child(bg, 0)


func _add_portrait_theme_bg() -> void:
	if MobileUIScript.enabled:
		return
	var clip: Control = portrait.get_parent() as Control
	if clip == null:
		return
	var tex: Texture2D = PortraitFaceScript.background(GameManager.selected_char_id, PortraitFaceScript.PANEL_N)
	var bg: TextureRect = clip.get_node_or_null("PortraitThemeBG") as TextureRect
	if tex == null:
		if bg:
			bg.queue_free()
		return
	if bg == null:
		bg = TextureRect.new()
		bg.name = "PortraitThemeBG"
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip.add_child(bg)
	clip.move_child(bg, portrait.get_index())
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bg.offset_left = portrait.offset_left
	bg.offset_top = portrait.offset_top
	bg.offset_right = portrait.offset_right
	bg.offset_bottom = portrait.offset_bottom


func _fit_portrait_pixel_perfect(tex: Texture2D) -> void:
	var clip_size := Vector2(72, 72)
	var k: float = 2.0 if tex.get_height() <= 48 else 1.0
	var draw_size: Vector2 = tex.get_size() * k
	portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pos: Vector2 = ((clip_size - draw_size) * 0.5).floor()
	portrait.offset_left = pos.x
	portrait.offset_top = pos.y
	portrait.offset_right = pos.x + draw_size.x
	portrait.offset_bottom = pos.y + draw_size.y


func _setup_revive_display() -> void:
	if revive_hearts and revive_hearts.has_method("set_revives"):
		var initial: int = GameManager.get_peer_revives(multiplayer.get_unique_id()) if NetworkManager.net_active(self) else GameManager.revives_remaining
		revive_hearts.set_revives(initial)
		GameManager.revives_updated.connect(revive_hearts.set_revives)


func open_shop_panel() -> void:
	if not GameManager.SHOP_ENABLED:
		return
	shop_panel.visible = true
	_position_shop_and_stats_panels()
	stats_panel_instance.visible = true


func close_shop_panel() -> void:
	shop_panel.visible = false
	stats_panel_instance.visible = false
	stats_panel_instance.scale = Vector2.ONE
	if shop_panel.has_signal("closed"):
		shop_panel.closed.emit()


const PREVIEW_PANEL_WIDTH := 316.0
const STATS_PANEL_SCALE := 0.7

func _position_shop_and_stats_panels() -> void:
	if not stats_panel_instance or not is_instance_valid(stats_panel_instance):
		return
	const GAP := 20.0
	stats_panel_instance.scale = Vector2(STATS_PANEL_SCALE, STATS_PANEL_SCALE)
	var vp_size: Vector2 = shop_panel.get_viewport_rect().size
	var shop_size: Vector2 = shop_panel.size
	var stats_size: Vector2 = stats_panel_instance.size * STATS_PANEL_SCALE
	var total_width: float = PREVIEW_PANEL_WIDTH + shop_size.x + GAP + stats_size.x
	var span_start_x: float = max(0.0, (vp_size.x - total_width) * 0.5)
	shop_panel.global_position = Vector2(span_start_x + PREVIEW_PANEL_WIDTH, (vp_size.y - shop_size.y) * 0.5)
	var stats_y: float = shop_panel.global_position.y + (shop_size.y - stats_size.y) * 0.5
	stats_panel_instance.global_position = Vector2(
		shop_panel.global_position.x + shop_size.x + GAP,
		clamp(stats_y, 0.0, max(0.0, vp_size.y - stats_size.y))
	)


func _on_shop_closed() -> void:
	shop_panel.visible = false
	stats_panel_instance.visible = false
	stats_panel_instance.scale = Vector2.ONE


func _on_shop_toggle() -> void:
	if shop_panel.visible:
		close_shop_panel()
	else:
		open_shop_panel()


func _on_gold_indicator_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_on_shop_toggle()


func _on_gold_indicator_mouse_entered() -> void:
	if _gold_indicator_hover_style:
		gold_indicator.add_theme_stylebox_override("panel", _gold_indicator_hover_style)


func _on_gold_indicator_mouse_exited() -> void:
	if _gold_indicator_normal_style:
		gold_indicator.add_theme_stylebox_override("panel", _gold_indicator_normal_style)


func _on_envanter_toggle() -> void:
	var now_visible: bool = not inventory_panel_instance.visible
	inventory_panel_instance.visible = now_visible
	stats_panel_instance.visible = now_visible and MobileUIScript.enabled
	if _mobile_inv_dim:
		_mobile_inv_dim.visible = now_visible
	if is_instance_valid(_ph_inv_rail):
		_ph_inv_rail.visible = now_visible
		_ph_set_inv_tab(0)


func _on_envanter_closed() -> void:
	stats_panel_instance.visible = false
	if _mobile_inv_dim:
		_mobile_inv_dim.visible = false
	if is_instance_valid(_ph_inv_rail):
		_ph_inv_rail.visible = false


const ShopDarkKit := preload("res://scripts/shop_dark_kit.gd")
const ReadingUiWatcherScript := preload("res://scripts/reading_ui_watcher.gd")
var _ph_inv_rail: Control = null
var _ph_inv_tabs: Array = []
var _ph_inv_kit = null


func _ph_build_inv_rail(layer: Node, r: Rect2) -> void:
	if is_instance_valid(_ph_inv_rail) or layer == null:
		if is_instance_valid(_ph_inv_rail):
			_ph_inv_rail.position = r.position
			_ph_inv_rail.size = r.size
		return
	_ph_inv_kit = ShopDarkKit.new(ShopDarkKit.PAL_NIGHT)
	var bg := PanelContainer.new()
	bg.name = "PhoneInventoryRail"
	bg.theme = _ph_inv_kit.theme()
	var sb = _ph_inv_kit.sb(_ph_inv_kit.c("panel"), _ph_inv_kit.c("line_hi"), 3, 10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	bg.add_theme_stylebox_override("panel", sb)
	bg.visible = inventory_panel_instance.visible
	var col: VBoxContainer = _ph_inv_kit.v(14)
	bg.add_child(col)
	var back: Button = _ph_inv_kit.rail_back(108.0)
	back.tooltip_text = "Kapat"
	back.pressed.connect(_on_envanter_toggle)
	col.add_child(back)
	_ph_inv_tabs.clear()
	for i in 2:
		var t: Button = _ph_inv_kit.rail_tab(["ÇANTA", "ÖZELLİK"][i], [ShopDarkKit.G_BAG, ShopDarkKit.G_STAR][i], i == 0, 108.0, 110.0)
		t.pressed.connect(_ph_set_inv_tab.bind(i))
		col.add_child(t)
		_ph_inv_tabs.append(t)
	layer.add_child(bg)
	bg.position = r.position
	bg.size = r.size
	_ph_inv_rail = bg
	UISound.connect_all_buttons(bg)


func _ph_set_inv_tab(i: int) -> void:
	for j in _ph_inv_tabs.size():
		_ph_inv_kit.set_rail_tab(_ph_inv_tabs[j], j == i)
	if inventory_panel_instance.visible:
		stats_panel_instance.visible = i == 1
	inventory_panel_instance.modulate.a = 0.0 if i == 1 else 1.0


func _refresh_round_fill(bar: TextureProgressBar) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var fill: NinePatchRect = bar.get_node_or_null("RoundFill") as NinePatchRect
	if fill == null:
		return
	var span: float = bar.max_value - bar.min_value
	var ratio: float = clampf((bar.value - bar.min_value) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var w: float = roundf(bar.size.x * ratio / 2.0) * 2.0
	fill.visible = w >= 2.0
	fill.position = Vector2.ZERO
	var min_w: float = float(BAR_ROUND_MARGIN * 2)
	fill.size = Vector2(maxf(w, min_w), bar.size.y)
	fill.scale = Vector2(w / min_w, w / min_w) if w < min_w else Vector2.ONE
	if w < min_w:
		fill.position = Vector2(0.0, bar.size.y * (1.0 - fill.scale.y) * 0.5)
	fill.modulate = bar.tint_progress


func get_own_bar_center() -> Vector2:
	for c: Control in [dock_hp_bar, dock_frame]:
		if is_instance_valid(c) and c.is_visible_in_tree():
			return c.get_global_transform_with_canvas() * (c.size * 0.5)
	return Vector2.INF


func update_health(current: float, max_value: float) -> void:
	health_bar.max_value = max(max_value, 0.001)
	health_bar.value = current
	health_value_label.text = "%d/%d" % [int(round(max(current, 0.0))), int(round(max_value))]

	var pct: float = clamp(current / max(max_value, 1.0), 0.0, 1.0)
	var health_color: Color = HudTheme.hp_color(pct)
	health_bar.tint_progress = health_color
	_refresh_round_fill(health_bar)
	if dock_hp_bar:
		dock_hp_bar.call("set_values", pct, health_value_label.text)


func update_xp(current: float, needed: float) -> void:
	if not xp_bar:
		return
	if xp_bar.has_method("set_xp"):
		xp_bar.set_xp(current, needed)


func update_level(level: int) -> void:
	level_label.text = str(level)
	if not MobileUIScript.enabled:
		level_label.add_theme_font_size_override("font_size", DOCK_LEVEL_FS)
		return
	level_label.add_theme_font_size_override("font_size", 32 if level < 100 else 16)


func update_stats(_speed: float, _damage: float, _fire_rate: float, _crit_chance: float, _crit_damage: float) -> void:
	pass


func _on_item_shield_changed(current: float, max_value: float) -> void:
	item_shield_bar.max_value = max(max_value, 0.001)
	item_shield_bar.value = current
	item_shield_bar.tint_progress = Color(0.24, 0.59, 0.91)
	_refresh_round_fill(item_shield_bar)
	if max_value > 0:
		shield_value_label.text = "%d/%d" % [int(round(max(current, 0.0))), int(round(max_value))]
	if dock_shield_bar:
		var sh_ratio: float = clampf(current / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
		var txt: String = shield_value_label.text if max_value > 0 else ""
		var armor: Vector2 = player.call("pembe_armor_values") if player != null and is_instance_valid(player) and player.has_method("pembe_armor_values") else Vector2.ZERO
		var split: float = -1.0
		if armor.x > 0.0:
			var sp: Vector2 = PembeMath.shield_bar_split(maxf(current, 0.0), maxf(max_value, 0.0), armor.x)
			sh_ratio = sp.x
			split = sp.y
			txt = (txt + " " if txt != "" else "") + "+%d" % int(ceil(armor.x))
		dock_shield_bar.call("set_split", split)
		dock_shield_bar.call("set_values", sh_ratio, txt)


func _unhandled_input(event: InputEvent) -> void:
	var ui_hidden: bool = UiHideScript.hidden
	if event.is_action_pressed("chat") and _chat_input and not _chat_input.visible:
		if ui_hidden:
			return
		_open_chat_input()
		get_viewport().set_input_as_handled()
		return
	if inventory_panel_instance == null or (_chat_input and _chat_input.visible):
		return
	var inv_open: bool = inventory_panel_instance.visible
	if event.is_action_pressed("inventory") and (inv_open or not (ui_hidden or get_tree().paused or GameManager.is_any_blocking_panel_open())):
		_on_envanter_toggle()
		get_viewport().set_input_as_handled()
	elif inv_open and event.is_action_pressed("ui_cancel"):
		GameManager.mark_ui_cancel_consumed()
		_on_envanter_toggle()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch) or not (event as InputEventScreenTouch).pressed:
		return
	var pos: Vector2 = (event as InputEventScreenTouch).position
	var on_chat_btn: bool = is_instance_valid(mobile_chat_button) and mobile_chat_button.visible \
			and mobile_chat_button.get_global_rect().has_point(pos)
	if is_instance_valid(_ph_quick_chat) and _ph_quick_chat.visible and not on_chat_btn \
			and not _ph_quick_chat.get_global_rect().has_point(pos):
		_ph_quick_chat.visible = false
	if _chat_input == null or not _chat_input.visible:
		return
	if _chat_input.get_global_rect().has_point(pos):
		return
	if is_instance_valid(_ph_send_btn) and _ph_send_btn.visible and _ph_send_btn.get_global_rect().has_point(pos):
		return
	if on_chat_btn:
		return
	_close_chat_input()


const CHAT_MAX_LOG_ENTRIES := 50
const ChatWindowScript := preload("res://scripts/chat_window.gd")

var _chat_layer: CanvasLayer = null
var _chat_log: VBoxContainer = null
var _chat_scroll: ScrollContainer = null
var _chat_view: Control = null
var _chat_input: LineEdit = null


func _create_chat_ui() -> void:
	_chat_layer = CanvasLayer.new()
	_chat_layer.name = "ChatLayer"
	_chat_layer.layer = 40
	UiHideScript.mark_layer(_chat_layer)
	add_child(_chat_layer)

	var panel := Control.new()
	panel.name = "ChatPanel"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 20.0
	panel.offset_right = 400.0
	panel.offset_top = -256.0
	panel.offset_bottom = -20.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_layer.add_child(panel)
	if not MobileUIScript.enabled:
		_create_desktop_chat(panel)
		return

	_chat_scroll = ScrollContainer.new()
	_chat_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chat_scroll.offset_bottom = -38.0
	_chat_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if MobileUIScript.enabled:
		_chat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	panel.add_child(_chat_scroll)

	_chat_log = VBoxContainer.new()
	_chat_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_log.add_theme_constant_override("separation", 2)
	_chat_scroll.add_child(_chat_log)

	_chat_input = LineEdit.new()
	_chat_input.name = "ChatInput"
	_chat_input.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chat_input.offset_top = -34.0
	_chat_input.placeholder_text = "Mesaj yazmak için Enter'a bas..."
	if MobileUIScript.enabled:
		_chat_input.placeholder_text = "Mesajını yaz..."
	_chat_input.max_length = 200
	_chat_input.visible = false
	_chat_input.theme = UIKit.theme()
	_chat_input.add_theme_stylebox_override("normal", UIKit.panel_style("inset_tight"))
	_chat_input.add_theme_font_size_override("font_size", 16)
	_chat_input.text_submitted.connect(_on_chat_input_submitted)
	_chat_input.focus_exited.connect(_close_chat_input)
	panel.add_child(_chat_input)
	if MobileUIScript.enabled:
		_ph_send_btn = Button.new()
		_ph_send_btn.name = "ChatSend"
		_ph_send_btn.text = "Gönder"
		_ph_send_btn.focus_mode = Control.FOCUS_NONE
		_ph_send_btn.visible = false
		UIKit.style_button(_ph_send_btn, "hud", false, 16)
		_ph_send_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_ph_send_btn.offset_left = -84.0
		_ph_send_btn.offset_top = -36.0
		_ph_send_btn.offset_right = 0.0
		_ph_send_btn.offset_bottom = 0.0
		_ph_send_btn.pressed.connect(func() -> void: _on_chat_input_submitted(_chat_input.text))
		panel.add_child(_ph_send_btn)
		_chat_input.offset_right = -90.0
	if MobileUIScript.enabled:
		_fit_mobile_party.call_deferred()


func _create_desktop_chat(panel: Control) -> void:
	panel.offset_left = 18.0
	panel.offset_right = 18.0 + ChatWindowScript.W
	panel.offset_bottom = -18.0
	panel.offset_top = -18.0 - ChatWindowScript.HEIGHT
	_chat_view = ChatWindowScript.new()
	_chat_view.name = "ChatWindow"
	_chat_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(_chat_view)
	_chat_input = LineEdit.new()
	_chat_input.name = "ChatInput"
	_chat_input.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chat_input.offset_top = -ChatWindowScript.INPUT_H
	_chat_input.placeholder_text = "Mesaj yazmak için Enter'a bas..."
	_chat_input.max_length = 200
	_chat_input.visible = false
	_chat_input.theme = UIKit.theme()
	var key_w: float = ceilf((ChatWindowScript.text_w("Enter") + 24.0) / 3.0) * 3.0
	var sb: StyleBoxTexture = HudTrayKit.well(15.0, 0.0)
	sb.content_margin_right = key_w + 18.0
	_chat_input.add_theme_stylebox_override("normal", sb)
	_chat_input.add_theme_stylebox_override("read_only", sb)
	_chat_input.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_chat_input.add_theme_font_override("font", ChatWindowScript.F)
	_chat_input.add_theme_font_size_override("font_size", ChatWindowScript.FS)
	_chat_input.add_theme_color_override("font_color", HudTheme.TEXT)
	_chat_input.add_theme_color_override("font_placeholder_color", HudTheme.DIM)
	_chat_input.add_theme_color_override("caret_color", HudTheme.ACCENT)
	_chat_input.add_theme_color_override("selection_color", Color(HudTheme.ACCENT, 0.35))
	_chat_input.add_theme_color_override("font_selected_color", HudTheme.TEXT)
	_chat_input.add_theme_constant_override("caret_width", 3)
	_chat_input.text_submitted.connect(_on_chat_input_submitted)
	_chat_input.focus_exited.connect(_close_chat_input)
	_chat_input.offset_right = 0.0 if ChatWindowScript.ChatEmoji.LIST.is_empty() else -(ChatWindowScript.SLOT + 6.0)
	panel.add_child(_chat_input)
	_chat_view.call("attach_input", _chat_input)
	var key := Label.new()
	key.name = "EnterKey"
	key.text = "Enter"
	key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.add_theme_stylebox_override("normal", HudTrayKit.plate("normal", 0.0, 0.0))
	key.add_theme_font_override("font", ChatWindowScript.F)
	key.add_theme_font_size_override("font_size", ChatWindowScript.FS)
	key.add_theme_color_override("font_color", HudTheme.TEXT)
	key.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	key.offset_left = -6.0 - key_w
	key.offset_right = -6.0
	key.offset_top = 6.0
	key.offset_bottom = -9.0
	_chat_input.add_child(key)


func _open_chat_input() -> void:
	if not _chat_input:
		return
	if _chat_view:
		_chat_view.call("set_typing", true)
	_chat_input.visible = true
	_chat_input.text = ""
	_refresh_chat_cover()
	_chat_input.grab_focus()
	if is_instance_valid(_ph_send_btn):
		_ph_send_btn.visible = true
	if is_instance_valid(player) and "is_chat_typing" in player:
		player.is_chat_typing = true


func _on_chat_input_submitted(text: String) -> void:
	_close_chat_input()
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return
	if trimmed.to_lower() == "baykusseverim" and GameManager.debug_allowed():
		_unlock_debug_mode()
		return
	_send_chat_message(trimmed)


func _close_chat_input() -> void:
	if not _chat_input:
		return
	if _chat_input.has_focus():
		_chat_input.release_focus()
	_chat_input.visible = false
	_chat_input.text = ""
	_refresh_chat_cover()
	if _chat_view:
		_chat_view.call("set_typing", false)
	if is_instance_valid(_ph_send_btn):
		_ph_send_btn.visible = false
	if is_instance_valid(player) and "is_chat_typing" in player:
		player.is_chat_typing = false


func _send_chat_message(text: String) -> void:
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_chat_message.rpc(multiplayer.get_unique_id(), NetworkManager.local_player_name, text)
	else:
		NetworkManager.broadcast_chat_message(0, NetworkManager.local_player_name, text)


const DebugMenuScript := preload("res://scripts/debug_menu.gd")
var _debug_button: Button = null
var _debug_menu: Control = null

func _setup_debug_mode() -> void:
	_debug_menu = Control.new()
	_debug_menu.name = "DebugMenu"
	_debug_menu.set_script(DebugMenuScript)
	add_child(_debug_menu)
	_debug_menu.visibility_changed.connect(_refresh_chat_cover)

	_debug_button = Button.new()
	_debug_button.name = "DebugButton"
	_debug_button.text = "DEBUG  F9"
	_debug_button.top_level = true
	_debug_button.focus_mode = Control.FOCUS_NONE
	_debug_button.custom_minimum_size = Vector2(150, 45)
	_debug_button.add_theme_font_size_override("font_size", 32)
	DebugMenuScript.DK.style_button(_debug_button, "ghost")
	_debug_button.visible = GameManager.debug_mode_unlocked
	_debug_button.pressed.connect(func() -> void: _debug_menu.call("toggle"))
	add_child(_debug_button)
	_position_debug_button()


func _refresh_chat_cover() -> void:
	if _chat_layer == null:
		return
	var panel: Control = _chat_layer.get_node_or_null("ChatPanel")
	if panel == null:
		return
	var typing: bool = _chat_input != null and _chat_input.visible
	panel.visible = typing or not (is_instance_valid(_debug_menu) and _debug_menu.visible)


func _position_debug_button() -> void:
	if not _debug_button:
		return
	if is_instance_valid(_left_console) and _left_console.visible:
		var sr: Rect2 = _left_console.get_global_rect()
		_debug_button.position = Vector2(sr.end.x + 9.0, sr.position.y)
		return
	var below_y: float = 330.0
	if gold_indicator and gold_indicator.visible:
		below_y = _left_stack_bottom() + 10.0
	var left_x: float = gold_indicator.get_global_rect().position.x if gold_indicator else 20.0
	_debug_button.position = Vector2(left_x, below_y)


func _unlock_debug_mode() -> void:
	var first: bool = not GameManager.debug_mode_unlocked
	GameManager.debug_mode_unlocked = true
	if _debug_button:
		_debug_button.visible = true
	if first:
		NetworkManager.announce_debug_action("DEBUG MODUNU AÇTI (her şey açık)")


func append_chat_system(title: String, text: String) -> void:
	if _chat_view:
		_chat_view.call("add_system", title, text)
	else:
		append_chat_message(title, text)


func append_chat_gift(from_name: String, from_col: Color, to_name: String, to_col: Color, amount: int) -> void:
	if _chat_view:
		_chat_view.call("add_gift", from_name, from_col, to_name, to_col, amount)
	else:
		append_chat_message("%s » %s" % [from_name, to_name], Loc.t("%d altın gönderdi") % amount)


func append_chat_message(sender_name: String, text: String, char_id: int = -1, color: Color = Color(0, 0, 0, 0)) -> void:
	if _chat_view:
		_chat_view.call("add_message", sender_name, text, char_id, color if color.a > 0.0 else HudTheme.ACCENT)
		return
	if not _chat_log:
		return
	var line: Control
	if MobileUIScript.enabled:
		var rl := RichTextLabel.new()
		rl.bbcode_enabled = true
		rl.fit_content = true
		rl.scroll_active = false
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_font_size_override("normal_font_size", MOBILE_CHAT_FONT)
		rl.add_theme_color_override("default_color", HudTheme.TEXT)
		rl.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
		rl.add_theme_constant_override("outline_size", 4)
		rl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		rl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rl.text = "[color=#%s]%s:[/color] %s" % [HudTheme.PRICE.to_html(false), sender_name.replace("[", "[lb]"),
			ChatWindowScript.ChatEmoji.to_bbcode(text.replace("[", "[lb]"), 18)]
		line = rl
		_ph_recent.append([sender_name, text])
		while _ph_recent.size() > 2:
			_ph_recent.pop_front()
		var window_open: bool = is_instance_valid(_ph_quick_chat) and _ph_quick_chat.visible
		if window_open:
			_ph_quick_chat.call("set_recent", _ph_recent)
		elif sender_name != NetworkManager.local_player_name:
			_ph_unread += 1
			_ph_update_badge()
	else:
		var lb := Label.new()
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		lb.text = "%s: %s" % [sender_name, text]
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.add_theme_font_size_override("font_size", 18)
		lb.add_theme_color_override("font_color", Color(0.93, 0.9, 0.85, 1.0))
		lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		lb.add_theme_constant_override("shadow_offset_x", 1)
		lb.add_theme_constant_override("shadow_offset_y", 1)
		line = lb
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_log.add_child(line)
	while _chat_log.get_child_count() > CHAT_MAX_LOG_ENTRIES:
		var oldest: Node = _chat_log.get_child(0)
		_chat_log.remove_child(oldest)
		oldest.queue_free()
	await get_tree().process_frame
	if _chat_scroll and is_instance_valid(_chat_scroll):
		_chat_scroll.scroll_vertical = int(_chat_scroll.get_v_scroll_bar().max_value)


var _shop_refresh_timer: float = 0.0


static func regen_label(per_sec: float) -> String:
	if per_sec < 0.0:
		return ""
	var v: float = snappedf(per_sec, 0.1)
	return ("+%d" % int(round(v))) if is_equal_approx(v, round(v)) else ("+%.1f" % v)


func _refresh_dock_regen() -> void:
	if player == null or not is_instance_valid(player) or not player.has_method("get_health_regen_per_sec"):
		return
	var hp_full: bool = float(player.get("health")) >= float(player.get("max_health")) - 0.001
	dock_hp_bar.call("set_regen", "" if hp_full else regen_label(float(player.call("get_health_regen_per_sec"))))
	if dock_shield_bar:
		var sh_full: bool = float(player.get("item_shield_hp")) >= float(player.get("item_shield_max")) - 0.001
		var sh_text: String = "" if sh_full else regen_label(float(player.call("get_shield_regen_per_sec")))
		dock_shield_bar.call("set_regen", sh_text)


func _process(delta: float) -> void:
	gold_indicator_label.text = str(GoldRewardFx.display_gold())
	if dock_hp_bar and Engine.get_process_frames() % 10 == 0:
		_refresh_dock_regen()
		_refresh_shield_row()
	elif is_instance_valid(dock_shield_key) and player != null and is_instance_valid(player) and dock_shield_key.visible \
			and bool(player.get("mana_shield_on")) == bool(dock_shield_key.get("down")):
		_refresh_shield_row()
	if is_instance_valid(mobile_shield_button) and Engine.get_process_frames() % 20 == 0:
		mobile_shield_button.visible = ShieldEnchantDefs.can_toggle()
	if MobileUIScript.enabled and Engine.get_process_frames() % 20 == 0:
		var bg: Control = get_node_or_null("PartyPanelLayer/PartyPanel/Background") as Control
		var pp: Node = get_node_or_null("PartyPanelLayer/PartyPanel")
		var allies_now: bool = pp != null and pp.has_method("has_allies") and bool(pp.call("has_allies"))
		if (bg and not is_equal_approx(bg.size.y, _mobile_party_h)) or (is_instance_valid(mobile_party_toggle) 				and mobile_party_toggle.visible != allies_now):
			_fit_mobile_party()
	if MobileUIScript.enabled and touch_controls != null:
		if Input.is_action_just_pressed(&"mobile_party_toggle"):
			_toggle_mobile_party()
		if Input.is_action_just_pressed(&"mobile_chat_open"):
			if _chat_input and _chat_input.visible:
				_close_chat_input()
			else:
				_ph_toggle_quick_chat()
		if Input.is_action_just_pressed(&"mobile_party_stats"):
			_open_mobile_stats()
		_ph_tick(delta)
	_position_debug_button()
	fps_label.visible = UISound.show_fps
	if UISound.show_fps:
		_fps_update_timer += delta
		if _fps_update_timer >= 0.2:
			_fps_update_timer = 0.0
			fps_label.text = _mobile_perf_text() if MobileUIScript.enabled else Loc.t("FPS: %d") % Engine.get_frames_per_second()
	_update_status_bar()
	_shop_refresh_timer += delta
	if _shop_refresh_timer > 0.4:
		_shop_refresh_timer = 0.0
		if shop_panel.has_method("_refresh"):
			shop_panel._refresh()

	if player and is_instance_valid(player) and player.has_method("get_skill_progress"):
		if player.has_method("is_skill_slot_unlocked"):
			var slot_icons: Array = [["skill", skill_icon], ["skill2", skill2_icon], ["skill3", skill3_icon]]
			for pair in slot_icons:
				var ic: Node = pair[1]
				if ic and is_instance_valid(ic) and ic.has_method("set_locked_level"):
					ic.set_locked_level(0 if player.is_skill_slot_unlocked(pair[0]) else player.get_skill_slot_unlock_level(pair[0]))
				if ic and is_instance_valid(ic) and player.has_method("is_skill_slot_sealed"):
					ic.self_modulate = SEALED_TINT if player.is_skill_slot_sealed(pair[0]) else Color.WHITE
				if ic and is_instance_valid(ic) and ic.has_method("set_evolution_progress") and player.has_method("get_evolution_progress"):
					var evo_prog: Vector2i = player.get_evolution_progress(pair[0])
					ic.set_evolution_progress(evo_prog.x, evo_prog.y, evo_prog.y > 0 and evo_prog.x >= evo_prog.y)
				if ic and is_instance_valid(ic) and ic.has_method("set_enchant_glow") and player.has_method("is_buyucu_slot_enchanted"):
					var glow_on: bool = player.is_buyucu_slot_enchanted(pair[0])
					ic.set_enchant_glow((0.5 if pair[0] == "skill" else 1.0) if glow_on else 0.0)
		var q_override: Dictionary = player.get_hud_skill_override("skill") if player.has_method("get_hud_skill_override") else {}
		_apply_hud_skill_override(skill_icon, q_override, "skill")
		var q_charges: Dictionary = {}
		if q_charges.is_empty() and q_override.is_empty() and player.has_method("get_korsan_leap_charge_state"):
			q_charges = player.get_korsan_leap_charge_state()
		if not q_override.is_empty():
			skill_icon.update_state(float(q_override["progress"]), false, float(q_override["remaining"]), 0.0)
		elif not q_charges.is_empty():
			var has_charge: bool = int(q_charges["charges"]) > 0
			skill_icon.update_state(1.0 if has_charge else float(q_charges["fraction"]), false, 0.0 if has_charge else float(q_charges["remaining"]), 0.0)
		else:
			skill_icon.update_state(player.get_skill_progress(), player.is_skill_active(), player.skill_timer, player.get_skill_active_fraction())
		if q_charges.is_empty() and player.has_method("get_necro_squad_charge_state"):
			q_charges = player.get_necro_squad_charge_state("skill")
		if q_charges.is_empty() and player.has_method("get_arashi_combo_state"):
			q_charges = player.get_arashi_combo_state()
		if skill_icon.has_method("set_charges"):
			if q_charges.is_empty() or int(q_charges["max"]) <= 1:
				skill_icon.set_charges(-1, 0, 0.0)
			else:
				skill_icon.set_charges(int(q_charges["charges"]), int(q_charges["max"]), float(q_charges["fraction"]))
		var e_charges: Dictionary = player.get_assasin_dash_charge_state() if player.has_method("get_assasin_dash_charge_state") else {}
		if e_charges.is_empty() and player.has_method("get_pembe_wall_charge_state"):
			e_charges = player.get_pembe_wall_charge_state()
		if skill2_icon.visible and player.has_method("get_skill2_progress"):
			var e_override: Dictionary = player.get_hud_skill_override("skill2") if player.has_method("get_hud_skill_override") else {}
			_apply_hud_skill_override(skill2_icon, e_override, "skill2")
			if not e_override.is_empty():
				skill2_icon.update_state(float(e_override["progress"]), false, float(e_override["remaining"]), 0.0)
			elif not e_charges.is_empty():
				var e_has_charge: bool = int(e_charges["charges"]) > 0
				skill2_icon.update_state(1.0 if e_has_charge else float(e_charges["fraction"]), false, 0.0 if e_has_charge else float(e_charges["remaining"]), 0.0)
			elif GameManager.selected_char_id == 4 and player.has_method("get_buyucu_variation_cooldown_remaining"):
				skill2_icon.skill_id = player.get_skill2_id()
				skill2_icon.name_override = player.get_buyucu_variation_name()
				skill2_icon.desc_override = player.get_buyucu_variation_desc()
				skill2_icon.short_override = player.get_buyucu_variation_short()
				var v_idx: int = player.buyucu_variation_set if "buyucu_variation_set" in player else 0
				var v_icons: Array = Characters.get_def(4).get("skill2_variation_icons", [])
				if v_idx >= 0 and v_idx < v_icons.size():
					var v_tex: Texture2D = _cached_texture(v_icons[v_idx])
					if v_tex:
						skill2_icon.custom_texture = v_tex
				skill2_icon.update_state(player.get_skill2_progress(), player.is_skill2_active(), player.get_buyucu_variation_cooldown_remaining(), player.get_skill2_active_fraction())
			else:
				skill2_icon.name_override = ""
				skill2_icon.desc_override = ""
				skill2_icon.short_override = ""
				skill2_icon.update_state(player.get_skill2_progress(), player.is_skill2_active(), player.skill2_timer, player.get_skill2_active_fraction())
		if e_charges.is_empty() and player.has_method("get_necro_squad_charge_state"):
			e_charges = player.get_necro_squad_charge_state("skill2")
		if skill2_icon.has_method("set_charges"):
			if "korsan_bomb_charges" in player and player.get_skill2_id() == 17:
				skill2_icon.set_charges(player.korsan_bomb_charges, player.get_korsan_max_bomb_charges(), player.get_korsan_bomb_charge_fraction())
			elif not e_charges.is_empty():
				skill2_icon.set_charges(int(e_charges["charges"]), int(e_charges["max"]), float(e_charges["fraction"]))
			else:
				skill2_icon.set_charges(-1, 0, 0.0)
		if passive_icon.has_method("set_stack_count"):
			if player.has_method("get_necro_souls") and GameManager.selected_char_id == 11:
				passive_icon.set_stack_count(player.get_necro_souls())
			elif GameManager.selected_char_id == 20 and player.has_method("get_ninja_kills"):
				passive_icon.set_stack_count(player.get_ninja_kills())
			elif player.has_method("get_cadi_passive_luck") and GameManager.selected_char_id == 15:
				passive_icon.set_stack_count(player.get_cadi_passive_luck())
			else:
				passive_icon.set_stack_count(-1)
		if GameManager.selected_char_id == 5 and player.has_method("get_assasin_decoy_cooldown"):
			var decoy_cd: Array = player.get_assasin_decoy_cooldown()
			passive_icon.update_state(float(decoy_cd[0]), false, float(decoy_cd[1]))
		if skill3_icon and skill3_icon.visible and player.has_method("get_skill3_progress"):
			if GameManager.selected_char_id == 4 and player.has_method("get_buyucu_variation_cooldown_remaining_r"):
				skill3_icon.skill_id = player.get_skill3_id()
				skill3_icon.name_override = player.get_buyucu_variation_name_r()
				skill3_icon.desc_override = player.get_buyucu_variation_desc_r()
				skill3_icon.short_override = player.get_buyucu_variation_short_r()
				var v_icons_r: Array = Characters.get_def(4).get("skill3_variation_icons", [])
				var v_local_idx_r: int = player.buyucu_variation_set if "buyucu_variation_set" in player else 0
				if v_local_idx_r >= 0 and v_local_idx_r < v_icons_r.size():
					var v_tex_r: Texture2D = _cached_texture(v_icons_r[v_local_idx_r])
					if v_tex_r:
						skill3_icon.custom_texture = v_tex_r
				skill3_icon.update_state(player.get_skill3_progress(), player.is_skill3_active(), player.get_buyucu_variation_cooldown_remaining_r(), player.get_skill3_active_fraction())
			elif GameManager.selected_char_id == 15 and player.has_method("get_cadi_r_hud_state"):
				var cadi_r: Dictionary = player.get_cadi_r_hud_state()
				skill3_icon.skill_id = player.get_skill3_id()
				skill3_icon.name_override = str(cadi_r.get("name", ""))
				skill3_icon.desc_override = str(cadi_r.get("desc", ""))
				skill3_icon.short_override = str(cadi_r.get("short_desc", ""))
				var cadi_tex: Texture2D = _cached_texture(str(cadi_r.get("icon", "")))
				if cadi_tex and skill3_icon.custom_texture != cadi_tex:
					skill3_icon.custom_texture = cadi_tex
				var cadi_has_charge: bool = int(cadi_r.get("charges", 0)) > 0
				skill3_icon.update_state(1.0 if cadi_has_charge else float(cadi_r.get("fraction", 0.0)), false, 0.0 if cadi_has_charge else float(cadi_r.get("remaining", 0.0)), 0.0)
				if skill3_icon.has_method("set_charges"):
					skill3_icon.set_charges(int(cadi_r.get("charges", 0)), int(cadi_r.get("max", 0)), float(cadi_r.get("fraction", 0.0)))
			else:
				skill3_icon.name_override = ""
				skill3_icon.desc_override = ""
				skill3_icon.short_override = ""
				skill3_icon.update_state(player.get_skill3_progress(), player.is_skill3_active(), player.skill3_timer, player.get_skill3_active_fraction())
		if spirit_icon and player.has_method("get_spirit_progress"):
			_place_spirit_icon()
			spirit_icon.update_state(player.get_spirit_progress(), player.is_spirit_active(), player.get_spirit_cooldown_remaining(), player.get_spirit_active_fraction())
