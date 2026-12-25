extends Control
const Loc := preload("res://scripts/localization.gd")

const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")

@export var skill_id: int = 1
@export var custom_texture: Texture2D = null

var progress: float = 1.0
var is_active: bool = false
var remaining_seconds: float = 0.0
var active_fraction: float = 0.0
var _pulse_time: float = 0.0

var name_override: String = ""
var desc_override: String = ""
var short_override: String = ""
var cooldown_override: float = -1.0

var tooltip_panel: PanelContainer = null
const DamageStats := preload("res://scripts/damage_stats.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const COOLDOWN_ICON := preload("res://assets/ui/stat_icons/cooldown_reduction.png")
const TOOLTIP_WIDTH := 516.0
const TOOLTIP_ICON := 48.0
const READY_FLASH_TIME := 0.35
var _ready_flash: float = 0.0
var _tooltip_shift: bool = false
const DETAIL_REFRESH := 0.5
var _detail_label: RichTextLabel = null
var _detail_slot: String = ""
var _detail_ink: Dictionary = {}
var _detail_t: float = 0.0


func _detail_bbcode() -> String:
	return "[color=#%s]%s[/color]\n%s" % [HudTheme.ACCENT.to_html(false), tr("BU OYUNDA"), DamageStats.tooltip_bbcode(_detail_slot, _detail_ink)]


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(_layout_stack_badge)
	_layout_stack_badge()

func _process(delta: float) -> void:
	if tooltip_panel and is_instance_valid(tooltip_panel) and tooltip_panel.visible:
		if Input.is_key_pressed(KEY_SHIFT) != _tooltip_shift:
			_on_mouse_entered()
			return
		if _detail_label != null and is_instance_valid(_detail_label):
			_detail_t -= delta
			if _detail_t <= 0.0:
				_detail_t = DETAIL_REFRESH
				_detail_label.text = _detail_bbcode()
		_update_tooltip_position()
	if is_active:
		_pulse_time += delta
	if _enchant_glow > 0.0:
		_enchant_glow_t += delta
		queue_redraw()
	if _ready_flash > 0.0:
		_ready_flash = maxf(0.0, _ready_flash - delta / READY_FLASH_TIME)
		queue_redraw()

func _exit_tree() -> void:
	if tooltip_panel and is_instance_valid(tooltip_panel):
		tooltip_panel.queue_free()
		tooltip_panel = null

func _gui_input(event: InputEvent) -> void:
	if name != "SpiritIcon" or GameManager.selected_spiritual != SpiritualSkillsScript.PARA:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("try_spirit_click"):
		accept_event()
		p.call("try_spirit_click")


func _on_mouse_entered() -> void:
	var rebuilding: bool = tooltip_panel != null and is_instance_valid(tooltip_panel)
	if rebuilding:
		tooltip_panel.queue_free()

	var hud_layer: Node = get_parent().get_parent()
	if not hud_layer:
		return

	var char_id: int = GameManager.selected_char_id
	var def: Dictionary = Characters.get_def(char_id)
	var player: Node = null
	if is_inside_tree() and get_tree() != null:
		player = get_tree().get_first_node_in_group("player")

	var title: String = ""
	var desc: String = ""
	var keybind_text: String = ""
	var kind_fallback: String = "YETENEK"
	var cd_now: float = -1.0
	var cd_base: float = -1.0
	var cd_note: String = ""
	_tooltip_shift = Input.is_key_pressed(KEY_SHIFT)

	if name == "PassiveIcon":
		desc = tr(def.get("passive", "Pasif yetenek açıklaması bulunmuyor.") as String)
		var pn: Array = _split_passive_name(desc)
		title = str(def.get("passive_name", pn[0] if pn[0] != "" else def.get("name", "Pasif Yetenek")))
		desc = pn[1]
		if not _tooltip_shift:
			var sp: Array = _split_passive_name(tr(Characters.short_desc(def, "passive")))
			desc = sp[1]
		keybind_text = ""
		kind_fallback = "PASİF"
	elif name == "SkillIcon":
		title = def.get("skill_name", "Aktif Yetenek") as String
		if not name_override.is_empty():
			title = name_override
		desc = def.get("skill_desc", "Aktif yetenek açıklaması bulunmuyor.") as String
		if not _tooltip_shift:
			desc = Characters.short_desc(def, "skill")
		if not desc_override.is_empty():
			desc = desc_override if _tooltip_shift or short_override.is_empty() else short_override
		keybind_text = GameManager.get_action_hint_label("skill")

		var base_cd: float = 20.0
		var current_cd: float = 20.0
		var skill_id_val: int = def.get("skill", 1) as int

		if player and is_instance_valid(player) and "SKILL_TIMING" in player:
			var timing: Dictionary = (player.call("_skill_timing_for", skill_id_val) if player.has_method("_skill_timing_for") \
				else player.SKILL_TIMING.get(skill_id_val, {"cooldown": 20.0})) as Dictionary
			base_cd = timing["cooldown"] as float
			current_cd = player._skill_cooldown as float
		if cooldown_override >= 0.0:
			base_cd = cooldown_override
			var cdr_q: float = float(player.get_cooldown_reduction()) if player and is_instance_valid(player) and "cooldown_reduction_percent" in player else 0.0
			current_cd = base_cd * (1.0 - cdr_q)
		cd_now = current_cd
		cd_base = base_cd
	elif name == "SpiritIcon":
		var spirit_def: Dictionary = SpiritualSkillsScript.get_def(GameManager.selected_spiritual)
		title = str(spirit_def.get("name", "Ruhani Yetenek"))
		desc = str(spirit_def.get("desc", "")) if _tooltip_shift else SpiritualSkillsScript.short_desc(GameManager.selected_spiritual)
		kind_fallback = "RUHANİ"
		if bool(spirit_def.get("active", false)):
			keybind_text = GameManager.get_action_hint_label("skill4")
			cd_now = float(spirit_def.get("cooldown", 0.0))
			cd_base = cd_now
			cd_note = "azaltılamaz"
	elif name == "Skill3Icon":
		title = def.get("skill3_name", "3. Yetenek") as String
		if not name_override.is_empty():
			title = name_override
		desc = def.get("skill3_desc", "3. yetenek açıklaması bulunmuyor.") as String
		if not _tooltip_shift:
			desc = Characters.short_desc(def, "skill3")
		if not desc_override.is_empty():
			desc = desc_override if _tooltip_shift or short_override.is_empty() else short_override
		keybind_text = GameManager.get_action_hint_label("skill3")
		kind_fallback = "ULTİ"

		var base_cd3: float = 15.0
		var current_cd3: float = 15.0
		var skill3_id_val: int = def.get("skill3", 0) as int
		if player and is_instance_valid(player) and player.has_method("get_skill3_id"):
			skill3_id_val = player.get_skill3_id()
		if player and is_instance_valid(player) and "SKILL3_TIMING" in player:
			var timing3: Dictionary = player.SKILL3_TIMING.get(skill3_id_val, player.SKILL2_TIMING.get(skill3_id_val, {"cooldown": 15.0})) as Dictionary
			if player.SKILL3_TIMING.has(skill3_id_val) and player.has_method("_skill3_timing_for"):
				timing3 = player.call("_skill3_timing_for", skill3_id_val) as Dictionary
			base_cd3 = timing3["cooldown"] as float
			var cdr3: float = float(player.get_cooldown_reduction()) if "cooldown_reduction_percent" in player else 0.0
			current_cd3 = base_cd3 * (1.0 - cdr3)
		else:
			current_cd3 = base_cd3
		if base_cd3 > 0.0:
			cd_now = current_cd3
			cd_base = base_cd3
	else:
		title = def.get("skill2_name", "Temel Yetenek") as String
		if not name_override.is_empty():
			title = name_override
		desc = def.get("skill2_desc", "Temel yetenek açıklaması bulunmuyor.") as String
		if not _tooltip_shift:
			desc = Characters.short_desc(def, "skill2")
		if not desc_override.is_empty():
			desc = desc_override if _tooltip_shift or short_override.is_empty() else short_override
		keybind_text = GameManager.get_action_hint_label("skill2")
		kind_fallback = "TEMEL"

		var base_cd: float = 15.0
		var current_cd: float = 15.0
		var skill2_id_val: int = def.get("skill2", 0) as int
		if player and is_instance_valid(player) and player.has_method("get_skill2_id"):
			skill2_id_val = player.get_skill2_id()

		if player and is_instance_valid(player) and "SKILL2_TIMING" in player:
			var timing: Dictionary = (player.call("_skill2_timing_for", skill2_id_val) if player.has_method("_skill2_timing_for") \
				else player.SKILL2_TIMING.get(skill2_id_val, {"cooldown": 15.0})) as Dictionary
			base_cd = timing["cooldown"] as float
			var cdr: float = float(player.get_cooldown_reduction()) if "cooldown_reduction_percent" in player else 0.0
			current_cd = base_cd * (1.0 - cdr)
		if cooldown_override >= 0.0:
			base_cd = cooldown_override
			var cdr_e: float = float(player.get_cooldown_reduction()) if player and is_instance_valid(player) and "cooldown_reduction_percent" in player else 0.0
			current_cd = base_cd * (1.0 - cdr_e)
		cd_now = current_cd
		cd_base = base_cd

	desc = Loc.pct(tr(desc))
	title = tr(title)
	var parts: Array = _split_kind(desc)
	var kind: String = str(parts[0]) if str(parts[0]) != "" else kind_fallback
	desc = _strip_cooldown_note(str(parts[2]))

	tooltip_panel = HudTooltip.make_panel(TOOLTIP_WIDTH)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var icon_well: PanelContainer = PanelContainer.new()
	icon_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_well.add_theme_stylebox_override("panel", HudTooltip.well_style(3.0, 3.0))
	icon_well.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(icon_well)
	var mini_icon: Control = (get_script() as GDScript).new()
	mini_icon.custom_minimum_size = Vector2(TOOLTIP_ICON, TOOLTIP_ICON)
	mini_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_icon.set("frame_border", 0.0)
	mini_icon.set("skill_id", skill_id)
	mini_icon.set("custom_texture", custom_texture)
	icon_well.add_child(mini_icon)

	var head_col: VBoxContainer = VBoxContainer.new()
	head_col.add_theme_constant_override("separation", 3)
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(head_col)

	var lbl_title: Label = HudTooltip.make_label(title.to_upper(), UIKit.FS_BODY, HudTheme.ACCENT)
	lbl_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_col.add_child(lbl_title)

	var sub: HBoxContainer = HBoxContainer.new()
	sub.add_theme_constant_override("separation", 9)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_col.add_child(sub)
	sub.add_child(HudTooltip.make_tag(kind))
	var show_cd: bool = keybind_text != ""
	if cd_now >= 0.0:
		var cd_icon: TextureRect = TextureRect.new()
		cd_icon.texture = COOLDOWN_ICON
		cd_icon.custom_minimum_size = Vector2(24, 24)
		cd_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cd_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cd_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cd_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.add_child(cd_icon)
	if show_cd:
		var lbl_cd: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT, false)
		lbl_cd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl_cd.text = _cooldown_bbcode(cd_now, cd_base, cd_note)
		sub.add_child(lbl_cd)

	if keybind_text != "":
		var key: PanelContainer = HudTooltip.make_keycap(keybind_text)
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		header.add_child(key)

	if locked_level > 0:
		vbox.add_child(HudTooltip.make_label(tr("Seviye %d'de açılır") % locked_level, MenuKit.FS_SMALL, HudTheme.BAD))

	vbox.add_child(HudTooltip.make_divider())

	var lbl_desc: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT)
	lbl_desc.text = _format_lol_style(desc)
	vbox.add_child(lbl_desc)

	var evo_text: String = _evolution_tooltip_text(player)
	if evo_text != "":
		var evo_well: PanelContainer = HudTooltip.make_well()
		vbox.add_child(evo_well)
		var lbl_evo: RichTextLabel = HudTooltip.make_rich(MenuKit.FS_SMALL, HudTheme.TEXT)
		lbl_evo.text = evo_text
		evo_well.add_child(lbl_evo)

	var slot: String = str(DamageStats.ICON_SLOT.get(String(name), "e"))
	_detail_label = null
	if _tooltip_shift or slot == DamageStats.SLOT_P or slot == DamageStats.SLOT_F:
		var ink: Dictionary = HudTheme.INK.duplicate()
		ink["cooldown"] = "#" + HudTheme.DIM.to_html(false)
		var stats_well: PanelContainer = HudTooltip.make_well()
		vbox.add_child(stats_well)
		var lbl_detail: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT)
		_detail_slot = slot
		_detail_ink = ink
		lbl_detail.text = _detail_bbcode()
		stats_well.add_child(lbl_detail)
		_detail_label = lbl_detail
		_detail_t = DETAIL_REFRESH
	if not _tooltip_shift:
		var lbl_hint: RichTextLabel = HudTooltip.make_rich(MenuKit.FS_SMALL, HudTheme.DIM)
		var pf: bool = slot == DamageStats.SLOT_P or slot == DamageStats.SLOT_F
		var hint_fmt: String = tr("%s basılı tut: ayrıntılı açıklama") if pf else tr("%s basılı tut: ayrıntı ve bu oyundaki etkisi")
		lbl_hint.text = hint_fmt % ("[color=#%s]Shift[/color]" % HudTheme.TEXT.to_html(false))
		vbox.add_child(lbl_hint)

	hud_layer.add_child(tooltip_panel)
	_update_tooltip_position()
	if not rebuilding:
		UiAnim.reveal(tooltip_panel, 0.0, 0.12)

func _on_mouse_exited() -> void:
	_detail_label = null
	if tooltip_panel and is_instance_valid(tooltip_panel):
		tooltip_panel.queue_free()
		tooltip_panel = null

func _update_tooltip_position() -> void:
	if tooltip_panel and is_instance_valid(tooltip_panel):
		HudTooltip.place_above(tooltip_panel, self)

func _strip_cooldown_note(desc: String) -> String:
	var regex: RegEx = RegEx.new()
	if regex.compile("\\s*\\(\\d+(?:[.,]\\d+)?\\s*(?:sn bekleme|s cooldown|s Abklingzeit|s de enfriamiento|s de recharge|s di ricarica|s de recarga|s odnowienia|с перезарядки|秒冷却)\\)") != OK:
		return desc
	return regex.sub(desc, "", true).strip_edges()


static func _split_kind(desc: String) -> Array:
	var re := RegEx.new()
	re.compile("^\\s*((?:\\d+\\.\\s*)?(?:\\p{Lu}+|技能|基础|终极|被动|伤害|附魔|进化|特性|成就))\\s*(?:\\(([^)]*)\\))?\\s*:\\s*")
	var m: RegExMatch = re.search(desc)
	if m == null or m.get_string(1).length() <= 1:
		return ["", "", desc]
	var body: String = desc.substr(m.get_end())
	if m.get_string(2) != "":
		body = "(%s) %s" % [m.get_string(2), body]
	return [m.get_string(1), m.get_string(2), body]


static func _split_passive_name(desc: String) -> Array:
	var i: int = desc.find(": ")
	if i <= 0 or i > 28:
		return ["", desc]
	var head: String = desc.substr(0, i)
	if head == head.to_upper():
		return ["", desc]
	var re := RegEx.new()
	re.compile("[0-9(),%]")
	if re.search(head) != null:
		return ["", desc]
	return [head, desc.substr(i + 2)]


func _cooldown_bbcode(now: float, base: float, note: String) -> String:
	if now < 0.0:
		return "[color=#%s]%s[/color]" % [HudTheme.DIM.to_html(false), tr("Bekleme yok")]
	var out: String = "[color=%s]%s[/color]" % [HudTheme.INK["cooldown"], tr("%s sn") % _format_cd_number(now)]
	if base > 0.0 and absf(base - now) > 0.05:
		out += " [color=#%s][s]%s[/s][/color]" % [HudTheme.DIM.to_html(false), tr("%s sn") % _format_cd_number(base)]
	if note != "":
		out += " [color=#%s]%s[/color]" % [HudTheme.DIM.to_html(false), note]
	return out


func _format_cd_number(v: float) -> String:
	if abs(v - round(v)) < 0.05:
		return str(int(round(v)))
	return "%.1f" % v


func _format_lol_style(text: String) -> String:
	var ink: Dictionary = HudTheme.INK
	for kw: Array in [[tr("ULTİ"), "damage"], [tr("TEMEL"), "shield"], [tr("PASİF"), "passive"]]:
		var w: String = str(kw[0])
		text = text.replace(w, "[color=%s][b]%s[/b][/color]" % [ink[kw[1]], w])
	for kw: Array in [[tr("hasar"), "damage"], [tr("Hasar"), "damage"], [tr("can"), "health"], [tr("Can"), "health"], [tr("kalkan"), "shield"], [tr("Kalkan"), "shield"]]:
		var w: String = str(kw[0])
		text = text.replace(w, "[color=%s]%s[/color]" % [ink[kw[1]], w])
	for pair: Array in [[tr("mana"), tr("kalkan")], [tr("Mana"), tr("Kalkan")]]:
		var m: String = str(pair[0])
		var k: String = str(pair[1])
		text = text.replace("%s [color=%s]%s[/color]" % [m, ink["shield"], k], "[color=%s]%s %s[/color]" % [ink["shield"], m, k])
	for kw: Array in [[tr("zırh"), "shield_pen"], [tr("Zırh"), "shield_pen"], [tr("silah hızı"), "attack_speed"], [tr("bekleme"), "cooldown"]]:
		var w: String = str(kw[0])
		text = text.replace(w, "[color=%s]%s[/color]" % [ink[kw[1]], w])

	var regex: RegEx = RegEx.new()
	var err: Error = regex.compile("(\\[[^\\]]*\\]|%?\\d+(?:\\.\\d+)?(?:\\s*saniye|\\s*sn|\\s*sn\\.|\\s*sn)?|\\b\\d+\\b)")
	if err == OK:
		var result: String = ""
		var last_pos: int = 0
		for m in regex.search_all(text):
			result += text.substr(last_pos, m.get_start() - last_pos)
			var match_str: String = m.get_string()
			if match_str.begins_with("["):
				result += match_str
			else:
				result += "[color=%s]" % ink["value"] + match_str + "[/color]"
			last_pos = m.get_end()
		result += text.substr(last_pos)
		text = result

	return text

@onready var cooldown_label: Label = get_node_or_null("Cooldown")


var locked_level: int = 0
var _lock_label: Label = null

func set_locked_level(lv: int) -> void:
	if lv == locked_level:
		return
	locked_level = lv
	if lv > 0 and _lock_label == null:
		_lock_label = Label.new()
		_lock_label.name = "LockLabel"
		_lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lock_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_lock_label.offset_bottom = -frame_border * 0.5
		UIKit.style_label(_lock_label, 32 if slot_mode else 24, Color(1.0, 0.86, 0.55), 4)
		add_child(_lock_label)
	var key_label: Node = get_node_or_null("KeyLabel")
	if key_label is CanvasItem and not slot_mode:
		(key_label as CanvasItem).visible = lv <= 0
	_refresh_key_plate()
	if _lock_label:
		_lock_label.visible = lv > 0
		_lock_label.text = str(lv)
	_update_cooldown_label()
	queue_redraw()


func update_state(p_progress: float, p_active: bool, p_remaining: float = 0.0, p_active_fraction: float = 0.0) -> void:
	if progress < 1.0 and p_progress >= 1.0 and not p_active and locked_level <= 0 and UiAnim.is_enabled():
		_ready_flash = 1.0
		UiAnim.pop(self)
	progress = p_progress
	is_active = p_active
	remaining_seconds = p_remaining
	active_fraction = p_active_fraction
	_refresh_key_plate()
	_update_cooldown_label()
	queue_redraw()


@onready var stack_badge: Label = get_node_or_null("StackBadge")

var _last_stack_count: int = -2

func set_stack_count(n: int) -> void:
	if stack_badge == null:
		return
	if n == _last_stack_count and stack_badge.visible == (n >= 0):
		return
	_last_stack_count = n
	if n < 0:
		stack_badge.visible = false
		return
	stack_badge.text = str(n)
	stack_badge.visible = true
	_layout_stack_badge()


const STACK_BADGE_MARGIN := 11.0
const STACK_BADGE_MARGIN_SMALL := 8.0
const STACK_BADGE_MIN_FONT := 10
var _badge_base_font_size: int = -1

func _layout_stack_badge() -> void:
	if stack_badge == null or not is_instance_valid(stack_badge):
		return
	stack_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	stack_badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	stack_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stack_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin: float = STACK_BADGE_MARGIN if size.x >= 44.0 else STACK_BADGE_MARGIN_SMALL
	if _badge_base_font_size < 0:
		_badge_base_font_size = stack_badge.get_theme_font_size("font_size")
	var fit_width: float = size.x - 2.0 * margin
	var font: Font = stack_badge.get_theme_font("font")
	var font_size: int = _badge_base_font_size
	while font_size > STACK_BADGE_MIN_FONT and font != null \
			and font.get_string_size(stack_badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > fit_width:
		font_size -= 2
	stack_badge.add_theme_font_size_override("font_size", font_size)
	var badge_size: Vector2 = Vector2.ZERO
	if font != null:
		badge_size = Vector2(ceilf(font.get_string_size(stack_badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x), ceilf(font.get_height(font_size)))
	else:
		badge_size = stack_badge.get_combined_minimum_size()
	stack_badge.size = badge_size
	stack_badge.position = Vector2(size.x - margin - badge_size.x, margin)
	stack_badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	stack_badge.add_theme_color_override("font_outline_color", PIP_OUTLINE)
	stack_badge.add_theme_constant_override("outline_size", 4)
	queue_redraw()


var _charge_count: int = -1
var _charge_max: int = 0
var _charge_fraction: float = 0.0

func set_charges(count: int, max_count: int, fraction: float) -> void:
	if count == _charge_count and max_count == _charge_max and is_equal_approx(fraction, _charge_fraction):
		return
	_charge_count = count
	_charge_max = max_count
	_charge_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


func _update_cooldown_label() -> void:
	if cooldown_label == null:
		return
	if locked_level > 0:
		cooldown_label.visible = false
		return
	if not is_active and progress < 1.0 and remaining_seconds > 0.05:
		cooldown_label.text = str(int(ceil(remaining_seconds)))
		cooldown_label.visible = true
	else:
		cooldown_label.visible = false


var frame_border: float = 6.667
const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")
const KeyPlateScript := preload("res://scripts/hud_key_plate.gd")
const SLOT_CD_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const SLOT_CD_FS := 27
const SLOT_TEX_PX := 3.0
const SLOT_VEIL := Color(0.06, 0.04, 0.02, 0.4)
const SLOT_VEIL_FULL := Color(0.06, 0.04, 0.02, 0.45)
const KEY_PLATE_H := 30.0
var slot_mode: bool = false
var slot_edge: Color = HudTheme.PICK_HOVER
var slot_edge_wait: Color = HudTheme.RIM_LO
var slot_art_px: float = 2.0
var key_plate: Control = null


func setup_slot(edge: Color, edge_wait: Color, art_px: float, with_key: bool) -> void:
	slot_mode = true
	slot_edge = edge
	slot_edge_wait = edge_wait
	slot_art_px = art_px
	frame_border = HudTrayFrame.SLOT_INSET
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if cooldown_label:
		cooldown_label.add_theme_font_override("font", SLOT_CD_FONT)
		cooldown_label.add_theme_font_size_override("font_size", SLOT_CD_FS)
		cooldown_label.add_theme_color_override("font_color", HudTheme.TEXT)
		cooldown_label.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
		cooldown_label.add_theme_constant_override("outline_size", 9)
	var old: CanvasItem = get_node_or_null("KeyLabel") as CanvasItem
	if old:
		old.visible = false
	if with_key and key_plate == null:
		key_plate = KeyPlateScript.new()
		key_plate.name = "KeyPlate"
		add_child(key_plate)
	_refresh_key_plate()
	queue_redraw()


func set_key_hint(t: String, shown: bool) -> void:
	if key_plate == null:
		return
	key_plate.call("set_key", t)
	key_plate.self_modulate.a = 1.0 if shown else 0.0
	var w: float = key_plate.call("fit_width")
	key_plate.position = Vector2(roundf((size.x - w) * 0.5), size.y - KEY_PLATE_H * 0.5)
	key_plate.size = Vector2(w, KEY_PLATE_H)


func _slot_waiting() -> bool:
	return locked_level > 0 or (progress < 1.0 and not is_active)


func _refresh_key_plate() -> void:
	if key_plate == null:
		return
	key_plate.visible = locked_level <= 0
	key_plate.call("set_down", _slot_waiting())


func _draw() -> void:
	if not slot_mode:
		_draw_body()
		return
	var r := Rect2(Vector2.ZERO, size)
	HudTrayFrame.draw_slot(self, r, slot_edge_wait if _slot_waiting() else slot_edge)
	_draw_body()
	HudTrayFrame.draw_slot_shade(self, r)


func _draw_body() -> void:
	var outer := Rect2(Vector2.ZERO, size)
	var inner := outer.grow(-frame_border)

	draw_rect(inner, Color(0.12, 0.09, 0.07), true)

	_draw_icon(inner)

	if locked_level > 0:
		_draw_lock(inner)
		return

	if progress < 1.0 and not is_active:
		_draw_cooldown_veil(inner, progress)
	if _ready_flash > 0.0:
		draw_rect(inner, Color(1.0, 0.96, 0.82, 0.42 * _ready_flash), true)

	if is_active:
		var pulse_alpha: float = 0.15 + 0.20 * (0.5 + 0.5 * sin(_pulse_time * 4.0))
		draw_rect(inner, Color(1.0, 1.0, 1.0, pulse_alpha), true)

		var bar_h: float = 4.0
		var bar_rect := Rect2(inner.position.x, inner.position.y + inner.size.y - bar_h, inner.size.x, bar_h)
		draw_rect(bar_rect, Color(0.1, 0.08, 0.05, 0.9), true)
		var fill_w: float = bar_rect.size.x * clamp(active_fraction, 0.0, 1.0)
		if fill_w > 0.0:
			draw_rect(Rect2(bar_rect.position, Vector2(fill_w, bar_h)), Color(1.0, 0.95, 0.5, 1.0), true)


	_draw_enchant_glow(inner)
	_draw_charge_pips(inner)
	_draw_evolution_pips(inner)
	_draw_badge_plate()


func _draw_lock(inner: Rect2) -> void:
	draw_rect(inner, Color(0.04, 0.03, 0.02, 0.72), true)
	var px: float = maxf(1.0, round(inner.size.x / 22.0))
	var c := Vector2(inner.position.x + inner.size.x * 0.5, inner.position.y + inner.size.y * 0.36)
	var body := Rect2(c + Vector2(-4.0, -1.0) * px, Vector2(8.0, 6.0) * px)
	var outline := Color(0.08, 0.05, 0.03, 1.0)
	var gold := Color(0.93, 0.74, 0.3, 1.0)
	var gold_d := Color(0.7, 0.5, 0.18, 1.0)
	draw_rect(Rect2(c + Vector2(-4.0, -6.0) * px, Vector2(8.0, 6.0) * px), outline, true)
	draw_rect(Rect2(c + Vector2(-3.0, -5.0) * px, Vector2(6.0, 5.0) * px), gold_d, true)
	draw_rect(Rect2(c + Vector2(-2.0, -4.0) * px, Vector2(4.0, 4.0) * px), outline, true)
	draw_rect(Rect2(c + Vector2(-1.0, -3.0) * px, Vector2(2.0, 3.0) * px), Color(0.04, 0.03, 0.02, 1.0), true)
	draw_rect(body.grow(px), outline, true)
	draw_rect(body, gold, true)
	draw_rect(Rect2(body.position + Vector2(0.0, body.size.y - px), Vector2(body.size.x, px)), gold_d, true)
	draw_rect(Rect2(c + Vector2(-0.5, 1.0) * px, Vector2(1.0, 2.0) * px), outline, true)


const PIP_OUTLINE := Color(0.08, 0.05, 0.03, 1.0)
const PIP_EMPTY := Color(0.24, 0.17, 0.11, 1.0)
const PIP_GOLD := Color(0.93, 0.74, 0.3, 1.0)
const PIP_GOLD_HI := Color(1.0, 0.93, 0.62, 1.0)
const PIP_FILLING := Color(0.72, 0.55, 0.24, 1.0)

func _draw_charge_pips(inner: Rect2) -> void:
	if _charge_count < 0 or _charge_max <= 0:
		return
	var u: float = maxf(1.0, round(inner.size.x / 22.0))
	var origin: Vector2 = inner.position + Vector2(u, u)
	var step: float = 3.0 if 1.0 + 3.0 * _charge_max <= 20.0 else 2.0
	var plate := Rect2(origin, Vector2(1.0 + step * _charge_max, 4.0) * u)
	draw_rect(plate, PIP_OUTLINE, true)
	for i in range(_charge_max):
		var pip := Rect2(origin + Vector2(1.0 + step * i, 1.0) * u, Vector2(step - 1.0, 2.0) * u)
		if i < _charge_count:
			draw_rect(pip, PIP_GOLD, true)
			draw_rect(Rect2(pip.position, Vector2(u, u)), PIP_GOLD_HI, true)
		else:
			draw_rect(pip, PIP_EMPTY, true)
			if i == _charge_count and _charge_fraction > 0.0:
				var h: float = round(pip.size.y * _charge_fraction)
				if h > 0.0:
					draw_rect(Rect2(pip.position + Vector2(0.0, pip.size.y - h), Vector2(pip.size.x, h)), PIP_FILLING, true)


func _draw_badge_plate() -> void:
	if stack_badge == null or not stack_badge.visible:
		return
	var r: Rect2 = Rect2(stack_badge.position, stack_badge.size).grow_individual(3.0, 0.0, 3.0, 0.0)
	draw_rect(r, Color(PIP_OUTLINE.r, PIP_OUTLINE.g, PIP_OUTLINE.b, 0.82), true)


func _draw_rect_perimeter_partial(rect: Rect2, fraction: float, color: Color, width: float) -> void:
	var f: float = clamp(fraction, 0.0, 1.0)
	if f <= 0.0:
		return
	var p0: Vector2 = rect.position
	var p1: Vector2 = rect.position + Vector2(rect.size.x, 0.0)
	var p2: Vector2 = rect.position + rect.size
	var p3: Vector2 = rect.position + Vector2(0.0, rect.size.y)
	var pts: PackedVector2Array = PackedVector2Array([p0, p1, p2, p3, p0])

	var total_len: float = 2.0 * (rect.size.x + rect.size.y)
	var target_len: float = total_len * f
	var drawn: float = 0.0

	for i in range(4):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_len: float = a.distance_to(b)
		if drawn + seg_len <= target_len:
			draw_line(a, b, color, width, false)
			drawn += seg_len
		else:
			var remain: float = target_len - drawn
			if remain > 0.0:
				var t: float = remain / seg_len
				draw_line(a, a.lerp(b, t), color, width, false)
			break


func _draw_cooldown_veil(inner: Rect2, p: float) -> void:
	var covered_h: float = inner.size.y * (1.0 - p)
	if covered_h <= 0.5:
		return
	if slot_mode:
		var h: float = roundf(covered_h / HudTrayFrame.SLOT_PX) * HudTrayFrame.SLOT_PX
		draw_rect(inner, SLOT_VEIL, true)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, h)), SLOT_VEIL_FULL, true)
		if h > HudTrayFrame.SLOT_PX and h < inner.size.y:
			draw_rect(Rect2(inner.position + Vector2(0.0, h - HudTrayFrame.SLOT_PX), Vector2(inner.size.x, HudTrayFrame.SLOT_PX)), Color(HudTheme.TEXT, 0.5), true)
		return
	var veil := Rect2(inner.position, Vector2(inner.size.x, covered_h))

	draw_rect(veil, Color(1.0, 1.0, 1.0, 0.10), true)
	draw_rect(veil, Color(0.05, 0.05, 0.08, 0.55), true)

	var streaks := 5
	for i in range(streaks):
		var ty: float = veil.position.y + veil.size.y * (float(i) + 0.5) / streaks
		draw_line(Vector2(inner.position.x, ty), Vector2(inner.position.x + inner.size.x, ty), Color(1.0, 1.0, 1.0, 0.05), 2.0)

	var edge_y: float = inner.position.y + covered_h
	draw_line(Vector2(inner.position.x, edge_y), Vector2(inner.position.x + inner.size.x, edge_y), Color(1.0, 1.0, 1.0, 0.5), 1.5)


func _draw_icon(inner: Rect2) -> void:
	if custom_texture:
		_draw_custom_texture(inner)
		return
	var c: Vector2 = inner.position + inner.size * 0.5
	var s: float = min(inner.size.x, inner.size.y) * 0.5 * 0.62
	match skill_id:
		1:
			_icon_heal(c, s)
		2:
			_icon_rage(c, s)
		3:
			_icon_fast_fire(c, s)
		4:
			_icon_shield(c, s)
		5:
			_icon_invisibility(c, s)
		6:
			_icon_haste(c, s)
		15:
			_icon_giant_growth(c, s)
		16:
			_icon_thorns(c, s)


static func slot_icon_rect(inner: Rect2, art: Vector2, art_px: float) -> Rect2:
	var fit: float = minf(art_px, minf(inner.size.x / art.x, inner.size.y / art.y))
	var dst: Vector2 = (art * fit).round()
	return Rect2((inner.position + (inner.size - dst) * 0.5).round(), dst)


func _draw_custom_texture(inner: Rect2) -> void:
	var tex_size: Vector2 = custom_texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	if slot_mode:
		var tpx: float = SLOT_TEX_PX if tex_size.x >= SLOT_TEX_PX * 32.0 else 1.0
		var art: Vector2 = (tex_size / tpx).floor()
		var dst: Rect2 = slot_icon_rect(inner, art, slot_art_px)
		draw_texture_rect(custom_texture, dst, false)
		return
	var scale_factor: float = min(inner.size.x / tex_size.x, inner.size.y / tex_size.y)
	var draw_size: Vector2 = tex_size * scale_factor
	var draw_pos: Vector2 = inner.position + (inner.size - draw_size) * 0.5
	draw_texture_rect(custom_texture, Rect2(draw_pos, draw_size), false)


func _icon_heal(c: Vector2, s: float) -> void:
	var col := Color(0.95, 0.3, 0.35)
	draw_circle(c + Vector2(-s * 0.35, -s * 0.25), s * 0.42, col)
	draw_circle(c + Vector2(s * 0.35, -s * 0.25), s * 0.42, col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.75, -s * 0.05), c + Vector2(s * 0.75, -s * 0.05), c + Vector2(0, s * 0.85)
	]), col)


func _icon_rage(c: Vector2, s: float) -> void:
	var col := Color(1.0, 0.45, 0.15)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -s), c + Vector2(s * 0.6, s * 0.2), c + Vector2(0, s * 0.9), c + Vector2(-s * 0.6, s * 0.2)
	]), col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -s * 0.35), c + Vector2(s * 0.28, s * 0.35), c + Vector2(0, s * 0.7), c + Vector2(-s * 0.28, s * 0.35)
	]), Color(1.0, 0.85, 0.3))


func _icon_fast_fire(c: Vector2, s: float) -> void:
	var col := Color(1.0, 0.9, 0.2)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.15 * s, -s), c + Vector2(-0.5 * s, 0.1 * s), c + Vector2(0, 0.1 * s),
		c + Vector2(-0.15 * s, s), c + Vector2(0.5 * s, -0.15 * s), c + Vector2(0, -0.15 * s)
	]), col)


func _icon_shield(c: Vector2, s: float) -> void:
	var col := Color(0.35, 0.65, 1.0)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.7, -s * 0.6), c + Vector2(s * 0.7, -s * 0.6), c + Vector2(s * 0.7, s * 0.1),
		c + Vector2(0, s * 0.95), c + Vector2(-s * 0.7, s * 0.1)
	]), col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.4, -s * 0.35), c + Vector2(s * 0.4, -s * 0.35), c + Vector2(s * 0.4, s * 0.0),
		c + Vector2(0, s * 0.55), c + Vector2(-s * 0.4, s * 0.0)
	]), Color(0.6, 0.85, 1.0))


func _icon_invisibility(c: Vector2, s: float) -> void:
	var col := Color(0.65, 0.5, 0.95)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s, 0), c + Vector2(0, -s * 0.65), c + Vector2(s, 0), c + Vector2(0, s * 0.65)
	]), col)
	draw_circle(c, s * 0.32, Color(0.2, 0.15, 0.3))
	draw_line(c + Vector2(-s * 1.05, -s * 0.75), c + Vector2(s * 1.05, s * 0.75), Color(0.9, 0.85, 1.0), 3.0)


func _icon_haste(c: Vector2, s: float) -> void:
	var col := Color(0.4, 0.85, 1.0)
	for i in range(3):
		var off: float = (i - 1) * s * 0.45
		draw_line(c + Vector2(-s * 0.8, off - s * 0.25), c + Vector2(s * 0.5, off), col, 3.0)
		draw_line(c + Vector2(s * 0.5, off), c + Vector2(s * 0.1, off + s * 0.3), col, 3.0)


func _icon_giant_growth(c: Vector2, s: float) -> void:
	var col := Color(1.0, 0.6, 0.1)
	draw_arc(c, s * 0.85, 0, TAU, 24, col, 4.0)
	draw_arc(c, s * 0.5, 0, TAU, 20, Color(1.0, 0.8, 0.4), 3.0)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -s * 0.4), c + Vector2(s * 0.22, -s * 0.05), c + Vector2(-s * 0.22, -s * 0.05)
	]), Color(1.0, 0.9, 0.6))


func _icon_thorns(c: Vector2, s: float) -> void:
	var shield_col := Color(0.55, 0.6, 0.68)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.55, -s * 0.5), c + Vector2(s * 0.55, -s * 0.5), c + Vector2(s * 0.55, s * 0.1),
		c + Vector2(0, s * 0.85), c + Vector2(-s * 0.55, s * 0.1)
	]), shield_col)
	var spike_col := Color(0.85, 0.15, 0.15)
	var angles := [-0.9, -0.45, 0.0, 0.45, 0.9]
	for a in angles:
		var dir: Vector2 = Vector2(sin(a), -cos(a))
		var base: Vector2 = c + dir * s * 0.55
		var tip: Vector2 = c + dir * s * 1.05
		var side: Vector2 = Vector2(-dir.y, dir.x) * s * 0.14
		draw_colored_polygon(PackedVector2Array([base - side, base + side, tip]), spike_col)


func _evolution_slot() -> String:
	match String(name):
		"SkillIcon":
			return "skill"
		"Skill2Icon":
			return "skill2"
		"Skill3Icon":
			return "skill3"
	return ""


func _evolution_tooltip_text(player: Node) -> String:
	var slot: String = _evolution_slot()
	if slot == "" or player == null or not is_instance_valid(player) or not ("skill_evolutions" in player):
		return ""
	var char_id: int = GameManager.selected_char_id
	var owned_list: Array = SkillEvolutionsScript.owned_in_slot(char_id, slot, player.skill_evolutions)
	if owned_list.is_empty():
		return ""
	var total: int = SkillEvolutionsScript.slot_list(char_id, slot, not NetworkManager.net_active(self)).size()
	var out: String = "[color=#%s][b]%s[/b][/color]" % [EVO_PIP_COLOR.to_html(false), tr("EVRİMLER (%d/%d)") % [owned_list.size(), total]]
	for e in owned_list:
		var col: Color = EVO_PIP_FINAL if bool(e.get("final", false)) else EVO_PIP_COLOR
		out += "\n[color=#%s]%s:[/color] %s" % [col.to_html(false), tr(str(e.get("name", ""))), Loc.pct(tr(str(e.get("desc", ""))))]
	return out


const SkillEvolutionsScript := preload("res://scripts/skill_evolutions.gd")
const EVO_PIP_COLOR := Color(0.78, 0.55, 1.0, 1.0)
const EVO_PIP_HI := Color(0.93, 0.82, 1.0, 1.0)
const EVO_PIP_FINAL := Color(1.0, 0.78, 0.35, 1.0)
var _evo_owned: int = 0
var _evo_total: int = 0
var _evo_final_owned: bool = false


func set_evolution_progress(owned: int, total: int, final_owned: bool = false) -> void:
	if owned == _evo_owned and total == _evo_total and final_owned == _evo_final_owned:
		return
	_evo_owned = owned
	_evo_total = total
	_evo_final_owned = final_owned
	queue_redraw()


func _draw_evolution_pips(inner: Rect2) -> void:
	if _evo_owned <= 0 or _evo_total <= 0:
		return
	var u: float = maxf(1.0, round(inner.size.x / 22.0))
	var w: float = (1.0 + 3.0 * _evo_total) * u
	var origin := Vector2(inner.end.x - w - u, inner.end.y - 5.0 * u)
	draw_rect(Rect2(origin, Vector2(w, 4.0 * u)), PIP_OUTLINE, true)
	for i in range(_evo_total):
		var pip := Rect2(origin + Vector2(1.0 + 3.0 * i, 1.0) * u, Vector2(2.0, 2.0) * u)
		if i < _evo_owned:
			var is_final_pip: bool = _evo_final_owned and i == _evo_total - 1
			draw_rect(pip, EVO_PIP_FINAL if is_final_pip else EVO_PIP_COLOR, true)
			draw_rect(Rect2(pip.position, Vector2(u, u)), EVO_PIP_HI, true)
		else:
			draw_rect(pip, PIP_EMPTY, true)


const ENCHANT_GLOW_GOLD := Color(1.0, 0.84, 0.42, 1.0)
const ENCHANT_GLOW_VIOLET := Color(0.78, 0.5, 1.0, 1.0)
const ENCHANT_GLOW_SPARK := Color(1.0, 0.97, 0.82, 1.0)
const ENCHANT_GLOW_PULSE_SPEED := 5.0
const ENCHANT_GLOW_SPARK_SPEED := 0.45
var _enchant_glow: float = 0.0
var _enchant_glow_t: float = 0.0


func set_enchant_glow(level: float) -> void:
	if is_equal_approx(level, _enchant_glow):
		return
	_enchant_glow = level
	queue_redraw()


func _draw_enchant_glow(inner: Rect2) -> void:
	if _enchant_glow <= 0.0:
		return
	var u: float = maxf(1.0, round(inner.size.x / 22.0))
	var pulse: float = 0.55 + 0.45 * sin(_enchant_glow_t * ENCHANT_GLOW_PULSE_SPEED)
	var a: float = _enchant_glow
	draw_rect(inner, Color(1.0, 0.86, 0.5, 0.12 * pulse * a), true)
	var gold: Color = ENCHANT_GLOW_GOLD
	gold.a = (0.55 + 0.45 * pulse) * a
	_draw_pixel_border(inner, u, gold)
	var violet: Color = ENCHANT_GLOW_VIOLET
	violet.a = 0.6 * pulse * a
	_draw_pixel_border(inner.grow(-u), u, violet)
	var spark: Color = ENCHANT_GLOW_SPARK
	spark.a = a
	var arm: Color = gold
	arm.a = 0.8 * a
	for k in range(2):
		var f: float = fmod(_enchant_glow_t * ENCHANT_GLOW_SPARK_SPEED + 0.5 * float(k), 1.0)
		var p: Vector2 = _perimeter_point(inner.grow(-u * 0.5), f)
		p = inner.position + ((p - inner.position) / u).floor() * u
		draw_rect(Rect2(p - Vector2(u, u), Vector2(2.0 * u, 2.0 * u)), spark, true)
		draw_rect(Rect2(p + Vector2(-2.0 * u, -0.5 * u), Vector2(u, u)), arm, true)
		draw_rect(Rect2(p + Vector2(u, -0.5 * u), Vector2(u, u)), arm, true)
		draw_rect(Rect2(p + Vector2(-0.5 * u, -2.0 * u), Vector2(u, u)), arm, true)
		draw_rect(Rect2(p + Vector2(-0.5 * u, u), Vector2(u, u)), arm, true)


func _draw_pixel_border(r: Rect2, w: float, col: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), col, true)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), col, true)
	draw_rect(Rect2(Vector2(r.position.x, r.position.y + w), Vector2(w, r.size.y - 2.0 * w)), col, true)
	draw_rect(Rect2(Vector2(r.end.x - w, r.position.y + w), Vector2(w, r.size.y - 2.0 * w)), col, true)


func _perimeter_point(r: Rect2, f: float) -> Vector2:
	var per: float = 2.0 * (r.size.x + r.size.y)
	var d: float = fposmod(f, 1.0) * per
	if d < r.size.x:
		return r.position + Vector2(d, 0.0)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	d -= r.size.x
	return Vector2(r.position.x, r.end.y - d)
