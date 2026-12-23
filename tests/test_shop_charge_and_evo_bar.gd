extends Node

const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const ShopConsoleScript := preload("res://scripts/hud_shop_console.gd")
const EvoUpgradeScript := preload("res://scripts/hud_evo_upgrade.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const CHAR := 16


class FakeMain extends Node:
	var enabled: bool = true
	var is_ready: bool = false
	var left: float = 133.0
	var requests: int = 0

	func shop_enabled() -> bool:
		return enabled

	func shop_ready() -> bool:
		return is_ready

	func shop_charge_left() -> float:
		return left

	func shop_charge_ratio() -> float:
		return left / 180.0

	func request_shop_stop() -> bool:
		requests += 1
		return is_ready


class FakeEvoPlayer extends Node2D:
	const SE := preload("res://scripts/skill_evolutions.gd")
	var evo_points: int = 0
	var skill_evolutions: Dictionary = {}
	var is_dead: bool = false
	var is_chat_typing: bool = false

	func next_evolution(slot: String) -> Dictionary:
		return SE.next_in_slot(GameManager.selected_char_id, slot, skill_evolutions, GameManager.team_level)

	func can_upgrade_evolution(slot: String) -> bool:
		return evo_points > 0 and not next_evolution(slot).is_empty()

	func upgrade_evolution(slot: String) -> bool:
		if not can_upgrade_evolution(slot):
			return false
		var nxt: Dictionary = next_evolution(slot)
		evo_points -= 1
		skill_evolutions[str(nxt["id"])] = true
		return true

	func evo_ctrl_held() -> bool:
		return false


func test_next_evolution_follows_list_order_and_final_last() -> void:
	var q: Array = SkillEvolutions.slot_list(CHAR, "skill")
	var owned: Dictionary = {}
	for i in range(q.size()):
		var nxt: Dictionary = SkillEvolutions.next_in_slot(CHAR, "skill", owned, 99)
		assert(str(nxt.get("id", "")) == str(q[i]["id"]) and int(nxt["index"]) == i + 1 and int(nxt["count"]) == q.size(),
			"Q evrimi sabit sırada: %d. adım %s" % [i + 1, nxt])
		owned[str(nxt["id"])] = true
	assert(bool(q[q.size() - 1].get("final", false)), "listenin sonu final")
	assert(SkillEvolutions.next_in_slot(CHAR, "skill", owned, 99).is_empty(), "hepsi alınınca sıradaki yok")
	var unlock: int = Characters.skill_unlock_level(CHAR, "skill3")
	if unlock > 1:
		assert(SkillEvolutions.next_in_slot(CHAR, "skill3", {}, unlock - 1).is_empty(), "kilitli R evrilmez")
	assert(not SkillEvolutions.next_in_slot(CHAR, "skill3", {}, maxi(unlock, 1)).is_empty(), "açılmış R evrilir")


func test_shop_console_shows_timer_key_and_chests() -> void:
	var old_scene: Node = get_tree().current_scene
	var saved_tiers: Array = GameManager.pending_chest_tiers.duplicate()
	var saved_elite: int = GameManager.pending_elite_chests
	GameManager.pending_chest_tiers = []
	GameManager.pending_elite_chests = 0
	var fake := FakeMain.new()
	get_tree().root.add_child(fake)
	get_tree().current_scene = fake
	var layer := CanvasLayer.new()
	add_child(layer)
	var c: Panel = ShopConsoleScript.new()
	layer.add_child(c)
	await get_tree().process_frame
	var cell: Control = c.get("_cell")
	var plate: Control = cell.get("plate")
	assert(c.visible and str(plate.get("key")) == "2:13" and bool(plate.get("numeric")), "dolarken plakada süre yazar: %s" % plate.get("key"))
	assert(is_equal_approx(float(cell.get("veil_px")), roundf(66.0 * 133.0 / 180.0 / 3.0) * 3.0), "perde kalan süre kadar: %s" % cell.get("veil_px"))
	var normal: Control = c.find_child("Chests", true, false)
	var elite: Control = c.find_child("EliteChests", true, false)
	assert(normal.visible and (normal.find_child("Count", true, false) as Label).text == "0", "sandık yokken de 0 yazar")
	assert(elite.visible and (elite.find_child("Count", true, false) as Label).text == "0", "elit sandık yokken de 0 yazar")
	assert(c.size == ShopConsoleScript.SIZE, "konsol boyu sabit")
	assert(normal.size == ShopConsoleScript.WELL_CHEST.size and elite.size == ShopConsoleScript.WELL_ELITE.size, "sandık kuyuları tam boyunda: %s %s" % [normal.size, elite.size])
	GameManager.pending_chest_tiers = [1, 2]
	GameManager.pending_elite_chests = 1
	await get_tree().process_frame
	assert(normal.visible and (normal.find_child("Count", true, false) as Label).text == "2", "normal sandık sayısı")
	assert(elite.visible and (elite.find_child("Count", true, false) as Label).text == "1", "elit sandık sayısı")
	assert(c.size == ShopConsoleScript.SIZE and normal.size == ShopConsoleScript.WELL_CHEST.size, "sandık gelince boy değişmez")
	fake.is_ready = true
	fake.left = 0.0
	await get_tree().process_frame
	assert(str(plate.get("key")) == GameManager.get_action_hint_label("shop") and not bool(plate.get("numeric")), "hazırken plakada tuş yazar: %s" % plate.get("key"))
	assert(float(cell.get("veil_px")) < 0.0 and float(cell.get("glow")) >= 0.0, "hazırken perde kalkar, kutu parlar")
	(c.find_child("ShopPlate", true, false) as Button).pressed.emit()
	assert(fake.requests == 1, "düğme dükkanı ister")
	assert(ShopConsoleScript.format_time(180.0) == "3:00" and ShopConsoleScript.format_time(0.2) == "0:01", "süre biçimi")
	fake.enabled = false
	await get_tree().process_frame
	assert(not c.visible, "telefonda / kapalıyken konsol gizli")
	layer.free()
	get_tree().current_scene = old_scene
	fake.free()
	GameManager.pending_chest_tiers = saved_tiers
	GameManager.pending_elite_chests = saved_elite


func test_evo_marks_above_skills_click_and_ctrl_key() -> void:
	var saved_char: int = GameManager.selected_char_id
	var saved_level: int = GameManager.team_level
	GameManager.selected_char_id = CHAR
	GameManager.team_level = 30
	var p := FakeEvoPlayer.new()
	p.add_to_group("player")
	add_child(p)
	var layer := CanvasLayer.new()
	add_child(layer)
	var icons: Dictionary = {}
	var x: float = 700.0
	for slot: String in SkillEvolutions.SLOTS:
		var ic := Control.new()
		ic.position = Vector2(x, 950.0)
		ic.size = Vector2(60.0, 60.0)
		layer.add_child(ic)
		icons[slot] = ic
		x += 70.0
	var w: Control = EvoUpgradeScript.new()
	w.setup(icons)
	layer.add_child(w)
	await get_tree().process_frame
	var marks: Dictionary = w.get("_marks")
	for slot: String in SkillEvolutions.SLOTS:
		assert(not (marks[slot] as Control).visible, "puan yokken ok yok: %s" % slot)
	p.evo_points = 1
	await get_tree().process_frame
	await get_tree().process_frame
	for slot: String in SkillEvolutions.SLOTS:
		var m: Control = marks[slot]
		var r: Rect2 = (icons[slot] as Control).get_global_rect()
		var mr: Rect2 = m.get_global_rect()
		assert(m.visible and mr.end.y <= r.position.y + 4.0, "kulak skillin üstünde: %s %s" % [slot, mr])
		assert(absf(mr.get_center().x - r.get_center().x) <= 1.0, "kulak ortalı: %s" % slot)
		assert(m.scale == Vector2.ONE and mr.size == EvoUpgradeScript.EAR, "yuva boyu ne olursa olsun kulak tam pikselde: %s %s" % [slot, mr])
	assert(w.call("upgrade", "skill"), "tıklama/yükseltme çalışır")
	assert(p.skill_evolutions.has(str(SkillEvolutions.slot_list(CHAR, "skill")[0]["id"])) and p.evo_points == 0, "ilk Q evrimi alındı")
	await get_tree().process_frame
	for slot: String in SkillEvolutions.SLOTS:
		assert(not (marks[slot] as Control).visible, "puan bitince oklar kalkar: %s" % slot)
	p.evo_points = 1
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	ev.keycode = KEY_E
	ev.ctrl_pressed = true
	ev.pressed = true
	w.call("_unhandled_input", ev)
	assert(p.skill_evolutions.has(str(SkillEvolutions.slot_list(CHAR, "skill2")[0]["id"])), "Ctrl+E ikinci yeteneği evriltir")
	var q: Array = SkillEvolutions.slot_list(CHAR, "skill")
	for e: Dictionary in q:
		if not bool(e.get("final", false)):
			p.skill_evolutions[str(e["id"])] = true
	p.evo_points = 1
	await get_tree().process_frame
	assert(((marks["skill"] as Control).get_node("Arrow") as TextureRect).texture == EvoUpgradeScript.ARROW_FINAL, "sıradaki final ise mor ok")
	assert(((marks["skill2"] as Control).get_node("Arrow") as TextureRect).texture == EvoUpgradeScript.ARROW, "normal evrim mavi ok")
	var fin_sb: StyleBoxFlat = (marks["skill"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
	var base_sb: StyleBoxFlat = (marks["skill2"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
	assert(fin_sb.border_color == HudTheme.EVO_BAR_FINAL_EDGE and fin_sb.bg_color == HudTheme.EVO_BAR_FINAL_FILL, "final kulak mor çerçeve + mor zemin")
	assert(base_sb.border_color == HudTheme.EVO_BAR_BASIC_EDGE and base_sb.bg_color == HudTheme.EVO_BAR_BASIC_FILL, "temel kulak mavi çerçeve + mavi zemin")
	assert(base_sb.border_width_bottom == 0, "kulağın altı açık (panele bağlı)")
	w.call("_open_tip", "skill")
	var tip: Control = w.get("_tip")
	assert(tip != null and is_instance_valid(tip), "üstüne gelince ipucu açılır")
	var texts: Array = tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert(texts.any(func(t: String) -> bool: return t.find(tr("FİNAL EVRİM")) >= 0), "ipucunda final etiketi: %s" % [texts])
	w.call("_close_tip")
	layer.free()
	p.free()
	GameManager.selected_char_id = saved_char
	GameManager.team_level = saved_level
