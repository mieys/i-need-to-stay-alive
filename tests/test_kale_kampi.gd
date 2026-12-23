extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Camp: GDScript = preload("res://scripts/kale_kampi.gd")
const Tower: GDScript = preload("res://scripts/ally_tower.gd")


func _camp(build: bool = false) -> Node:
	var m: Node = Camp.new()
	m.set("info", Meta.KAMP)
	get_tree().current_scene.add_child(m)
	m.set_process(false)
	if build:
		m.call("build", get_tree().current_scene, Meta.MESALELER, Meta.BIZIM_KULELER)
	for i in Camp.START_WORKERS:
		m.call("add_worker", 0.0)
	return m


func test_profile_only_in_castle_map() -> void:
	var prof: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	assert(prof.has("kamp") and (prof["bizim_kuleler"] as Array).size() == 2 and (prof["kuleler"] as Array).size() == 3)
	assert((prof["mesaleler"] as Array).size() >= 25)
	assert(not MapProfiles.get_profile("dort_kose").has("kamp"))
	for t: Vector2 in prof["bizim_kuleler"]:
		assert(t.x < 1800.0, "bizim kuleler solda: %s" % t)


func test_worker_paths_go_through_gate_and_stay_clear() -> void:
	var m: Node = _camp()
	var map: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	var walls: TileMapLayer = map.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var gate: Vector2 = Meta.KAMP["kapi"]
	assert(int(m.call("max_workers")) == 16)
	for i in 16:
		for path: PackedVector2Array in m.call("paths_for", i):
			var crossed: bool = false
			for k in range(1, path.size()):
				for s in 24:
					var at: Vector2 = path[k - 1].lerp(path[k], float(s) / 23.0)
					if absf(at.x - gate.x) < 6.0:
						assert(absf(at.y - gate.y) < 20.0, "kapıdan geçer: %s" % at)
						crossed = true
					if at.x > gate.x + 12.0:
						assert(walls.get_cell_source_id(Vector2i(at / 16.0)) == -1, "işçi %d engelin içinden: %s" % [i, at])
			assert(crossed, "orman kapısından geçmeli")
	map.free()
	m.free()


func test_workers_deliver_over_time() -> void:
	var m: Node = _camp()
	var w: Node2D = m.workers[0]
	var first: float = float(w.call("first_trip")) + w.CHOP_SECONDS + w.path_length(w.back_path) / w.SPEED
	assert(first > 15.0 and first < 60.0, "ilk sefer %.1f sn" % first)
	var t: float = 0.0
	while t < first + 2.0 * float(w.call("cycle_length")) + 0.5:
		m.call("tick", 0.1)
		t += 0.1
	assert(int(w.call("deliveries_at", w.t)) == 3, "üç teslim")
	assert(m.kaynak >= 3 * Camp.DELIVERY and m.kaynak <= 8 * Camp.DELIVERY, "kaynak %d" % m.kaynak)
	var seen: Dictionary = {}
	for k in 400:
		var pose: Dictionary = w.call("pose_at", float(k) * 0.2)
		seen["%s%s" % [pose["clip"], pose["log"]]] = true
	assert(seen.has("walkfalse") and seen.has("carrytrue") and seen.has("chopfalse") and seen.has("idlefalse"), str(seen.keys()))
	m.free()


func test_buying_costs_resource_and_tents_cap_it() -> void:
	var m: Node = _camp()
	assert(not m.call("host_request", Camp.ACT_WORKER), "kaynaksız olmaz")
	m.kaynak = 2000
	var spent: int = 0
	for i in 14:
		spent += Camp.worker_cost(2 + i)
		assert(m.call("host_request", Camp.ACT_WORKER))
	assert(m.workers.size() == 16 and m.kaynak == 2000 - spent and spent == 1190, "%d" % spent)
	assert(not m.call("host_request", Camp.ACT_WORKER) and m.kaynak == 2000 - spent, "işçi sınırı; dolunca para gitmez")
	var trees: int = (Meta.KAMP["agaclar"] as Array).size()
	for i in m.workers.size():
		assert(bool(m.workers[i].get("fells")) == (i < trees), "ağacı yalnız ilk işçisi devirir: %d" % i)
	assert(not m.call("host_request", 99))
	m.free()


func test_selling_splits_equally() -> void:
	assert(Camp.share_of(40, 1) == 40 and Camp.share_of(40, 4) == 10 and Camp.share_of(1, 4) == 1 and Camp.share_of(0, 2) == 0)
	var m: Node = _camp()
	var gold: int = GameManager.gold
	m.kaynak = 50
	assert(m.call("host_request", Camp.ACT_SELL) and m.kaynak == 30 and GameManager.gold == gold + 40)
	assert(m.call("host_request", Camp.ACT_SELL) and m.call("host_request", Camp.ACT_SELL) and m.kaynak == 0 and GameManager.gold == gold + 100)
	assert(not m.call("host_request", Camp.ACT_SELL), "boş depo satılmaz")
	GameManager.gold = gold
	m.free()


func test_state_roundtrip_and_bad_packets() -> void:
	var a: Node = _camp()
	var b: Node = _camp()
	a.kaynak = 77
	a.call("add_worker", 12.0)
	b.call("apply_state", a.call("state"))
	assert(b.kaynak == 77 and b.workers.size() == 3 and is_equal_approx(b.workers[2].t, 12.0))
	var big := PackedFloat32Array()
	big.resize(40)
	b.call("apply_state", big)
	b.call("apply_state", PackedFloat32Array())
	assert(b.kaynak == 77 and b.workers.size() == 3, "bozuk paket yok sayılır")
	a.free()
	b.free()


func test_camp_props_clean_up() -> void:
	var before: int = get_tree().get_nodes_in_group(Tower.GROUP).size()
	var m: Node = _camp(true)
	assert(get_tree().get_nodes_in_group(Tower.GROUP).size() == before + 2)
	for t: Node in get_tree().get_nodes_in_group(Tower.GROUP):
		assert((t.get("_archers") as Array).size() == 2, "kuleyi okçular savunur")
	assert(get_tree().get_first_node_in_group("weapon_stands_mgr") == null, "kuleye silah konmaz")
	for spot: Vector2 in [Meta.KAMP["uretici"], Meta.KAMP["depo"], Meta.KAMP["araba"]] + (Meta.KAMP["cadirlar"] as Array):
		assert(m.call("in_reach", spot + Vector2(0, 14) - Camp.FEET), "menü burada da açılır: %s" % spot)
	assert(not m.call("in_reach", Meta.KAMP["patika"][1] - Camp.FEET) and not m.call("in_reach", Vector2(1248, 1112)), "yolda ve işçi patikasında açılmaz")
	m.free()
	await get_tree().process_frame
	assert(get_tree().get_nodes_in_group(Tower.GROUP).size() == before, "kamp silinince kuleler de gider")


func test_every_character_can_chop() -> void:
	var n: int = 0
	for f: String in DirAccess.get_files_at("res://assets/characters"):
		if not f.ends_with("_frames.tres"):
			continue
		var sf: SpriteFrames = load("res://assets/characters/" + f) as SpriteFrames
		if sf != null and sf.has_animation("chop_down"):
			n += 1
			for d: String in ["left", "right", "up"]:
				assert(sf.has_animation("chop_" + d), f)
	assert(n >= 18, "16 karakter + 2 işçi: %d" % n)


func test_axe_sound_only_on_hit_frame() -> void:
	var Ses: GDScript = load("res://scripts/kale_ses.gd")
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://assets/characters/isci_erkek_frames.tres")
	for dir: String in ["down", "left", "right", "up"]:
		sprite.animation = StringName("chop_" + dir)
		for f in 4:
			sprite.frame = f
			assert(bool(Ses.call("is_hit_frame", sprite)) == (f == 3), "%s kare %d" % [dir, f])
	sprite.animation = &"walk_down"
	sprite.frame = 3
	assert(not bool(Ses.call("is_hit_frame", sprite)), "yürürken balta sesi yok")
	sprite.free()


func test_worker_tree_falls_and_logs_arrive_before_carry() -> void:
	var Fx: GDScript = load("res://scripts/tree_fall_fx.gd")
	var Worker: GDScript = load("res://scripts/kale_isci.gd")
	assert(float(Fx.END) <= float(Worker.FALL_LEAD), "kütükler taşıma başlamadan kucakta")
	assert(float(Worker.CHOP_SECONDS) - float(Worker.FALL_LEAD) >= 2.0, "devrilmeden önce birkaç balta vuruşu")
	var m: Node = _camp()
	var w: Node2D = (m.get("workers") as Array)[0]
	var fall_at: float = float(w.call("first_trip")) + float(Worker.CHOP_SECONDS) - float(Worker.FALL_LEAD)
	assert(float(w.call("tree_age", fall_at - 0.1)) < 0.0, "keserken ağaç ayakta")
	assert(float(w.call("tree_age", fall_at + 0.2)) >= 0.0, "devriliyor")
	assert(str((w.call("pose_at", fall_at + 0.2) as Dictionary)["clip"]) == "idle", "devrilirken baltayı bırakır")
	var next_walk: float = float(w.call("first_trip")) + float(Worker.CHOP_SECONDS) \
		+ float(Worker.path_length(w.get("back_path"))) / float(Worker.SPEED) + float(Worker.DROP_SECONDS)
	assert(float(w.call("tree_age", next_walk + 0.1)) < 0.0, "işçi dönerken ağaç yeniden ayakta")
	m.free()


func test_every_worker_tree_is_found_and_felled() -> void:
	var Fx: GDScript = load("res://scripts/tree_fall_fx.gd")
	var map: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	map.name = "Harita"
	add_child(map)
	var root: Node = get_tree().current_scene
	for at: Vector2 in Meta.KAMP["agaclar"]:
		var stamp: Dictionary = Fx.find_stamp(map, at)
		assert(not stamp.is_empty() and (stamp["tiles"] as Array).size() >= 10, "işçi ağacı bulundu: %s" % at)
		var fx: Node2D = Fx.make(root, map, stamp["layer"], stamp["tiles"])
		assert(fx != null, "devrilme görseli kuruldu: %s" % at)
		fx.call("fell", -1, null, Vector2.ZERO)
		var crown: Node2D = fx.get("_crown")
		var upright: Vector2 = crown.position
		for i in 60:
			fx.call("_process", 0.05)
		assert(crown.position == upright, "devrilirken boyu uzamaz: %s -> %s" % [upright, crown.position])
		for i in 80:
			fx.call("_process", 0.05)
		assert(float(fx.get("age")) >= float(Fx.END))
		fx.call("clear")
		fx.free()
	map.free()


func test_repair_fixes_towers_and_house() -> void:
	var m: Node = _camp(true)
	var towers: Array = get_tree().get_nodes_in_group(Tower.GROUP)
	var old_live: HouseSiege = HouseSiege.live
	var house := HouseSiege.new()
	add_child(house)
	house.set_process(false)
	HouseSiege.live = house
	m.kaynak = 100
	assert(not m.call("host_request", Camp.ACT_REPAIR) and not m.options()[2]["ok"], "hasar yokken harcanmaz")
	towers[0].call("set_health_value", 2000.0)
	house.hp = 250.0
	assert(m.call("host_request", Camp.ACT_REPAIR) and m.kaynak == 100 - 20 - 5, "%d" % m.kaynak)
	assert(float(towers[0].get("health")) == 4000.0 and house.hp == HouseSiege.MAX_HP, "kule ve ev birlikte tamir olur")
	towers[0].call("set_health_value", 1000.0)
	m.kaynak = 10
	assert(m.call("host_request", Camp.ACT_REPAIR) and m.kaynak == 0 and float(towers[0].get("health")) == 2000.0, "yetmezse eldeki kadar")
	towers[1].call("set_health_value", 0.0)
	m.kaynak = Camp.REBUILD_COST - 1
	towers[0].call("restore")
	assert(not m.call("host_request", Camp.ACT_REPAIR), "yıkık kule yarım kurulmaz")
	m.kaynak = Camp.REBUILD_COST
	assert(m.call("host_request", Camp.ACT_REPAIR) and m.kaynak == 0 and towers[1].get("is_dead") == false, "yeniden kurulur")
	HouseSiege.live = old_live
	house.free()
	m.free()
	await get_tree().process_frame


class FakeScreen extends "res://scripts/level_up_screen.gd":
	var rolled: int = 0

	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func test_base_menu_takes_number_keys_from_level_cards() -> void:
	var m: Node = _camp()
	var menu: CanvasLayer = m.get("_menu")
	var screen: Node = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	screen.set_script(FakeScreen)
	screen.set("side_panel", true)
	add_child(screen)
	var picked: Array = [0]
	var card := Button.new()
	screen.add_child(card)
	screen.set("cards", [card] as Array[Button])
	card.pressed.connect(func() -> void: picked[0] += 1)
	m.kaynak = 100
	menu.visible = true
	menu.call("refresh", m.kaynak, m.options())
	screen.call("_unhandled_input", _key(KEY_1))
	assert(picked[0] == 0, "menü açıkken 1 kart seçmez")
	menu.call("_input", _key(KEY_1))
	assert(m.workers.size() == 3 and m.kaynak == 80, "1: işçi")
	menu.visible = false
	menu.call("_input", _key(KEY_1))
	assert(m.workers.size() == 3, "kapalı menü tuş almaz")
	screen.call("_unhandled_input", _key(KEY_1))
	assert(picked[0] == 1, "menü kapanınca kart yine seçilir")
	screen.free()
	m.free()


func test_menu_cards_grow_so_text_never_spills() -> void:
	var m: Node = _camp()
	var menu: CanvasLayer = m.get("_menu")
	menu.visible = true
	var rows: Array = m.options()
	menu.call("refresh", 100, rows)
	await get_tree().process_frame
	var normal: float = menu.buttons[1].size.x
	rows[1]["title"] = "Upgrade soldiers upgrade soldiers"
	menu.call("refresh", 100, rows)
	await get_tree().process_frame
	await get_tree().process_frame
	for i in menu.buttons.size():
		var b: Button = menu.buttons[i]
		var body: Control = b.get_child(0)
		assert(body.get_combined_minimum_size().x <= b.size.x + 0.5, "kart %d taşıyor: %f > %f" % [i + 1, body.get_combined_minimum_size().x, b.size.x])
	assert(menu.buttons[1].size.x > normal and is_equal_approx(menu.buttons[0].size.x, menu.buttons[1].size.x), "kartlar birlikte genişler")
	m.free()


func test_space_does_not_reroll_while_giving_shield() -> void:
	var screen: Node = (load("res://scenes/level_up_screen.tscn") as PackedScene).instantiate()
	screen.set_script(FakeScreen)
	screen.set("side_panel", true)
	add_child(screen)
	var rolled: Array = [0]
	var die := Button.new()
	screen.add_child(die)
	screen.set("reroll_button", die)
	die.pressed.connect(func() -> void: rolled[0] += 1)
	GameManager.hold_interact()
	screen.call("_input", _key(KEY_SPACE))
	assert(rolled[0] == 0, "kalkan verirken karıştırmaz")
	GameManager.set("_interact_busy_until", 0)
	var hint := Label.new()
	hint.add_to_group(&"interact_prompt")
	add_child(hint)
	screen.call("_input", _key(KEY_SPACE))
	assert(rolled[0] == 0, "Space ipucu görünürken karıştırmaz")
	hint.free()
	screen.call("_input", _key(KEY_SPACE))
	assert(rolled[0] == 1, "ipucu yokken karıştırır")
	screen.free()


func test_upgrade_raises_weakest_then_front_tower() -> void:
	var m: Node = _camp(true)
	var towers: Array = get_tree().get_nodes_in_group(Tower.GROUP)
	towers.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x > b.global_position.x)
	m.kaynak = 59
	assert(not m.call("host_request", Camp.ACT_UPGRADE) and not m.options()[4]["ok"], "yetmeyen Kaynak")
	var wood: Texture2D = (towers[0].get("_body") as Sprite2D).texture
	var foe := Node2D.new()
	foe.set_script(FakeFoe)
	foe.set("max_health", 5000.0)
	var hit: float = Tower.shot_damage(foe, 1)
	m.kaynak = 1000
	assert(m.call("host_request", Camp.ACT_UPGRADE) and m.kaynak == 940 and int(towers[0].get("level")) == 2 and int(towers[1].get("level")) == 1, "eşitken öndeki kule")
	assert(float(towers[0].get("health")) == 5500.0 and (towers[0].get("_body") as Sprite2D).texture != wood, "can ve görünüş yükselir")
	assert(m.call("host_request", Camp.ACT_UPGRADE) and int(towers[1].get("level")) == 2, "sonra geride kalan")
	var n: int = 2
	while m.call("host_request", Camp.ACT_UPGRADE):
		n += 1
	assert(n == towers.size() * 2 and not m.options()[4]["ok"] and m.options()[4].has("note"), "son seviye: %d" % n)
	assert(Tower.shot_damage(foe, 3) > Tower.shot_damage(foe, 2) and Tower.shot_damage(foe, 2) > hit, "oklar güçlenir")
	foe.free()
	m.free()


class FakeFoe extends Node2D:
	var max_health: float = 100.0
