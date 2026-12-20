extends Node

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Camp: GDScript = preload("res://scripts/kale_kampi.gd")
const Tower: GDScript = preload("res://scripts/ally_tower.gd")
const Stands: GDScript = preload("res://scripts/weapon_stands.gd")
const Panel_: GDScript = preload("res://scripts/komuta_paneli.gd")
const Army: GDScript = preload("res://scripts/kale_ordu.gd")


class FakePlayer extends CharacterBody2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var is_chat_typing: bool = false
	var health: float = 100.0
	var max_health: float = 100.0
	var owned_weapon_nodes: Array = []
	var _talon_mirror_copies: Array = []

	func heal(amount: float, _boost: bool = true, _src: StringName = &"") -> void:
		health = minf(max_health, health + amount)

	func is_indoors_now() -> bool:
		return is_indoors

	func get_max_owned_weapons() -> int:
		return 6

	func give(key: String) -> void:
		var n := Node2D.new()
		add_child(n)
		owned_weapon_nodes.append(n)
		GameManager.owned_weapons.append({"key": key, "level": 1})

	func take_weapon_for_stand(index: int) -> Dictionary:
		if index < 0 or index >= owned_weapon_nodes.size():
			return {}
		var entry: Dictionary = GameManager.owned_weapons[index]
		(owned_weapon_nodes[index] as Node).queue_free()
		owned_weapon_nodes.remove_at(index)
		GameManager.owned_weapons.remove_at(index)
		return entry

	func return_weapon_from_stand(entry: Dictionary) -> bool:
		give(str(entry["key"]))
		return true

	func make_stand_weapon(_entry: Dictionary, anchor: Node2D) -> Node:
		var w := Node2D.new()
		anchor.add_child(w)
		return w

	func release_stand_weapon(w: Node) -> void:
		w.queue_free()


func test_counter_interaction_and_panel_controls_outside() -> void:
	var old_map: String = GameManager.selected_map
	var old_weapons: Array = GameManager.owned_weapons.duplicate()
	GameManager.selected_map = MapProfiles.KALE_ID
	GameManager.owned_weapons.clear()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.give("tabanca")
	var house: Node2D = HouseInteriorScript.new()
	add_child(house)
	var camp: Node = Camp.new()
	camp.set("info", Meta.KAMP)
	get_tree().current_scene.add_child(camp)
	camp.set_process(false)
	camp.call("add_worker", 0.0)
	var army: Node = Army.new()
	army.set("lanes", [PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]), PackedVector2Array([Vector2(0, 9), Vector2(10, 9)])])
	get_tree().current_scene.add_child(army)
	army.set_physics_process(false)
	var mgr: Node = Stands.get_mgr(get_tree(), true)
	var towers: Array[Node2D] = []
	for i in Meta.BIZIM_KULELER.size():
		var t: Node2D = Tower.new()
		t.call("setup", i)
		add_child(t)
		t.set_physics_process(false)
		t.global_position = Meta.BIZIM_KULELER[i]
		towers.append(t)
	await get_tree().process_frame
	towers[1].set("health", float(towers[1].get("max_health")) * 0.5)

	var desk: Vector2 = HouseInteriorScript.INTERIOR_OFFSET + Vector2(481.0, 180.0) - Vector2(0.0, HouseInteriorScript.PLAYER_FEET_OFFSET)
	p.global_position = desk
	assert(house.near_command_desk(), "tezgâhın önünde açılır")
	p.global_position = desk - Vector2(200.0, 0.0)
	assert(not house.near_command_desk(), "uzakta açılmaz")
	p.global_position = desk
	p.is_indoors = true

	var panel: Node = house.open_command_panel()
	assert(GameManager.is_any_blocking_panel_open(), "yetenek tuşları kapalı")
	assert(not house.near_command_desk(), "panel açıkken ipucu yok")
	assert(house.open_command_panel() == panel, "iki kez açılmaz")

	(panel.find_child("SekmeKamp", true, false) as Button).pressed.emit()
	assert(panel.page == 1 and not panel.get("harita").visible, "kamp sekmesi")
	camp.set("kaynak", 100)
	panel.call("refresh")
	var cost: int = Camp.worker_cost((camp.get("workers") as Array).size())
	var hire: Button = panel.find_child("IsciAl", true, false)
	assert(not hire.disabled)
	hire.pressed.emit()
	assert((camp.get("workers") as Array).size() == 2 and int(camp.get("kaynak")) == 100 - cost, "uzaktan işçi alınır")
	var before: int = int(camp.get("kaynak"))
	(panel.find_child("Sat", true, false) as Button).pressed.emit()
	assert(int(camp.get("kaynak")) == before - Camp.SELL_PACK, "uzaktan satış")
	(panel.find_child("HepsiniSat", true, false) as Button).pressed.emit()
	assert(int(camp.get("kaynak")) == 0)
	panel.call("refresh")
	assert(hire.disabled and (panel.find_child("Sat", true, false) as Button).disabled, "Kaynak yokken kapalı")

	panel.call("choose_lane", 2)
	camp.set("kaynak", 60)
	panel.call("refresh")
	(panel.find_child("MangaAl", true, false) as Button).pressed.emit()
	assert(int(camp.get("kaynak")) == 0 and army.alive_count() == 4 and int(army.get("next_lane")) == 0, "seçili yola manga")
	for u: Variant in army.units.values():
		assert(int(u.lane) == 1, "güney yolu")
	assert((panel.find_child("Durum", true, false) as Label).text != "", "geri bildirim yazılır")

	(panel.find_child("SekmeKule", true, false) as Button).pressed.emit()
	var map: Node = panel.get("harita")
	assert(map.visible, "kule haritası açılır")
	(map.find_child("Kule1", true, false) as Button).pressed.emit()
	assert(map.focus == 1, "tıklanan kule yönetilir")
	assert(is_equal_approx(map.get("_bar").get("_ratio"), 0.5), "kule barı yarı dolu")
	camp.set("kaynak", 500)
	var fix: Button = panel.find_child("Tamir", true, false)
	var up: Button = panel.find_child("Yukselt", true, false)
	panel.call("refresh")
	assert(not fix.disabled and towers[1].call("fix_cost") == 20, "yarı canlı kule 20 Kaynak")
	fix.pressed.emit()
	assert(float(towers[1].get("health")) == 4000.0 and int(camp.get("kaynak")) == 480, "tamir")
	panel.call("refresh")
	assert(fix.disabled, "sağlam kule tamir edilmez")
	up.pressed.emit()
	assert(int(towers[1].get("level")) == 2 and float(towers[1].get("max_health")) == 5500.0 and float(towers[1].get("health")) == 5500.0, "Sv2")
	up.pressed.emit()
	assert(int(towers[1].get("level")) == 3 and int(camp.get("kaynak")) == 480 - 60 - 100, "Sv3")
	panel.call("refresh")
	assert(up.disabled, "en üst seviye")

	towers[1].call("set_health_value", 0.0)
	panel.call("refresh")
	assert(towers[1].get("is_dead") == true and int(towers[1].get("level")) == 1, "yıkılan kule seviyesini kaybeder")
	assert(not towers[1].is_in_group("move_blockers") and up.disabled and towers[1].call("fix_cost") == 80)
	camp.set("kaynak", 79)
	panel.call("refresh")
	assert(fix.disabled, "yetmeyen Kaynak")
	camp.set("kaynak", 80)
	panel.call("refresh")
	fix.pressed.emit()
	assert(towers[1].get("is_dead") == false and float(towers[1].get("health")) == 4000.0 and int(camp.get("kaynak")) == 0, "yeniden kuruldu")
	assert(towers[1].is_in_group("move_blockers"))

	assert(map.find_child("Stand1", true, false) == null, "yerdeki standlar kalktı")
	var mark: Button = map.find_child("Kule0", true, false)
	var other: Button = map.find_child("Kule1", true, false)
	assert(mark != null and other != null, "kuleler haritada")
	assert((mark.get_node("Govde") as TextureRect).texture != null, "kule görseli")
	var slot_id: int = Tower.SLOT_BASE
	var drag: Dictionary = {"slot": 0}
	assert(mark._can_drop_data(Vector2.ZERO, drag), "boş kuleye bırakılır")
	mark._drop_data(Vector2.ZERO, drag)
	map.refresh()
	assert(str(mgr.stands[slot_id]["w_key"]) == "tabanca" and p.owned_weapon_nodes.is_empty(), "sürüklenen silah kuleye kondu")
	assert((mark.get_node("Silah") as TextureRect).texture != null, "haritada silah görünür")
	assert(not mark._can_drop_data(Vector2.ZERO, drag), "dolu kuleye bırakılmaz")
	var tray: Node = map.find_child("Canta", true, false)
	assert(tray._can_drop_data(Vector2.ZERO, {"take": slot_id}))
	tray._drop_data(Vector2.ZERO, {"take": slot_id})
	map.refresh()
	assert(str(mgr.stands[slot_id]["w_key"]) == "" and p.owned_weapon_nodes.size() == 1, "geri sürüklenince ele döner")
	(map.find_child("Yuva0", true, false) as Button).pressed.emit()
	other.pressed.emit()
	map.refresh()
	assert(str(mgr.stands[slot_id + 1]["w_key"]) == "tabanca", "tıkla seç, tıkla koy")
	other.pressed.emit()
	assert(str(mgr.stands[slot_id + 1]["w_key"]) == "tabanca", "tıklamak silahı almaz")
	(panel.find_child("SilahiAl", true, false) as Button).pressed.emit()
	assert(str(mgr.stands[slot_id + 1]["w_key"]) == "" and p.owned_weapon_nodes.size() == 1, "Silahı al düğmesi")
	towers[0].call("set_health_value", 0.0)
	map.refresh()
	assert(not mark._can_drop_data(Vector2.ZERO, drag), "yıkık kuleye konmaz")

	assert(Panel_.tower_names(Meta.BIZIM_KULELER) == ["Kuzey yol, arka kule", "Güney yol, arka kule", "Kuzey yol, ön kule", "Güney yol, ön kule"],
			str(Panel_.tower_names(Meta.BIZIM_KULELER)))

	panel.call("close")
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not GameManager.is_any_blocking_panel_open(), "kapanınca yetenekler açılır")

	var second: Node = house.open_command_panel()
	p.is_indoors = false
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not is_instance_valid(second), "dışarı çıkınca kapanır")

	for t in towers:
		t.queue_free()
	army.free()
	mgr.free()
	camp.free()
	house.free()
	p.free()
	GameManager.owned_weapons = old_weapons
	GameManager.selected_map = old_map
