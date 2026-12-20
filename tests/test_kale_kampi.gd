extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Camp: GDScript = preload("res://scripts/kale_kampi.gd")
const Tower: GDScript = preload("res://scripts/ally_tower.gd")
const Stands: GDScript = preload("res://scripts/weapon_stands.gd")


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
	assert(prof.has("kamp") and (prof["bizim_kuleler"] as Array).size() == 4 and (prof["kuleler"] as Array).size() == 4)
	assert((prof["mesaleler"] as Array).size() >= 25)
	assert(not MapProfiles.get_profile("dort_kose").has("kamp"))
	for t: Vector2 in prof["bizim_kuleler"]:
		assert(t.x < 1800.0, "bizim kuleler solda: %s" % t)


func test_worker_paths_go_through_gate_and_stay_clear() -> void:
	var m: Node = _camp()
	var map: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	var walls: TileMapLayer = map.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var gate: Vector2 = Meta.KAMP["kapi"]
	assert(int(m.call("max_workers")) == 6)
	for i in 6:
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
	m.kaynak = 1000
	var spent: int = 0
	for i in 4:
		spent += Camp.worker_cost(2 + i)
		assert(m.call("host_request", Camp.ACT_WORKER))
	assert(m.workers.size() == 6 and m.kaynak == 1000 - spent and spent == 20 + 30 + 40 + 50, "%d" % spent)
	assert(not m.call("host_request", Camp.ACT_WORKER) and m.kaynak == 1000 - spent, "çadır sınırı; dolunca para gitmez")
	assert(not m.call("host_request", 99))
	m.free()


func test_selling_splits_equally() -> void:
	assert(Camp.share_of(40, 1) == 40 and Camp.share_of(40, 4) == 10 and Camp.share_of(1, 4) == 1 and Camp.share_of(0, 2) == 0)
	var m: Node = _camp()
	var gold: int = GameManager.gold
	m.kaynak = 50
	assert(m.call("host_request", Camp.ACT_SELL) and m.kaynak == 30 and GameManager.gold == gold + 40)
	assert(m.call("host_request", Camp.ACT_SELL_ALL) and m.kaynak == 0 and GameManager.gold == gold + 100)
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
	assert(get_tree().get_nodes_in_group(Tower.GROUP).size() == before + 4)
	assert(m.call("spot_near", Meta.KAMP["uretici"] - Camp.FEET) == "uretici" and m.call("spot_near", Meta.KAMP["araba"] + Vector2(0, 14) - Camp.FEET) == "araba")
	assert(str(m.call("spot_near", Meta.KAMP["cadirlar"][1] + Vector2(0, 10) - Camp.FEET)) == "cadir1" and m.call("spot_near", Vector2(2000, 1000)) == "")
	m.free()
	await get_tree().process_frame
	assert(get_tree().get_nodes_in_group(Tower.GROUP).size() == before, "kamp silinince kuleler de gider")


class SlotPlayer extends CharacterBody2D:
	var owned_weapon_nodes: Array = []
	var _talon_mirror_copies: Array = []
	var slots: int = 3
	var power: float = 0.0
	var lift: float = 0.0

	class Gun extends Node2D:
		var boss: Node = null
		func set_mount_power(v: float) -> void:
			boss.power = v
		func set_icon_offset(v: Vector2) -> void:
			boss.lift = v.y

	func get_max_owned_weapons() -> int:
		return slots

	func give(key: String) -> void:
		var n := Node2D.new()
		add_child(n)
		owned_weapon_nodes.append(n)
		GameManager.owned_weapons.append({"key": key, "level": 1})

	func take_weapon_for_stand(index: int) -> Dictionary:
		if index >= owned_weapon_nodes.size():
			return {}
		(owned_weapon_nodes.pop_at(index) as Node).queue_free()
		return GameManager.owned_weapons.pop_at(index)

	func return_weapon_from_stand(entry: Dictionary) -> bool:
		if owned_weapon_nodes.size() >= slots:
			return false
		give(str(entry["key"]))
		return true

	func make_stand_weapon(_entry: Dictionary, anchor: Node2D) -> Node:
		var w := Gun.new()
		w.boss = self
		anchor.add_child(w)
		return w

	func release_stand_weapon(w: Node) -> void:
		w.queue_free()


func test_ally_tower_carries_player_weapon() -> void:
	var old: Array = GameManager.owned_weapons.duplicate()
	GameManager.owned_weapons.clear()
	var p := SlotPlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.give("yay")
	p.give("tabanca")
	var mgr: Node = Stands.get_mgr(get_tree(), true)
	var t: Node2D = Tower.new()
	t.call("setup", 7)
	t.position = Vector2(70000, 70000)
	add_child(t)
	await get_tree().process_frame
	var id: int = Tower.SLOT_BASE + 7
	assert(mgr.stands.has(id) and not t.has_method("play_shot"), "kulede top yok, silah yuvası var")
	assert(mgr.nearest_stand(t.position + Vector2(0, 40)) == id and mgr.nearest_stand(t.position + Vector2(0, 90)) == -1)
	assert(mgr.request_weapon(id, p, 0) == "" and str(mgr.stands[id]["w_key"]) == "yay" and p.owned_weapon_nodes.size() == 1)
	assert(p.power == Tower.LEVEL_POWER[0] and is_equal_approx(p.lift * 0.5, Tower.LEVEL_WEAPON_Y[0]), "silah güvertede")
	assert(mgr.request_weapon(id, p, 0) == Stands.R_TAKEN_TOWER)
	var look: Texture2D = t.get("_body").texture
	t.call("upgrade")
	assert(p.power == Tower.LEVEL_POWER[1] and is_equal_approx(p.lift * 0.5, Tower.LEVEL_WEAPON_Y[1]), "yükseltme silahı güçlendirir")
	assert(t.get("_body").texture != look, "seviye görünüşü değişir")
	p.slots = 1
	t.call("set_health_value", 0.0)
	assert(str(mgr.stands[id]["w_key"]) == "" and mgr.slot_closed(id), "yıkılınca silah düşer")
	assert(p.owned_weapon_nodes.size() == 1 and mgr._waiting.size() == 1, "yuva doluysa silah bekler, kaybolmaz")
	assert(mgr.request_weapon(id, p, 0) == Stands.R_RUIN and mgr.nearest_stand(t.position) == -1, "yıkık kuleye konmaz")
	p.slots = 3
	mgr._waiting_left = 0.0
	mgr._give_waiting(0.1)
	assert(p.owned_weapon_nodes.size() == 2 and mgr._waiting.is_empty() and str(GameManager.owned_weapons[1]["key"]) == "yay", "yuva boşalınca geri gelir")
	t.call("restore")
	assert(not mgr.slot_closed(id) and int(t.get("level")) == 1)
	mgr.apply_snapshot([[Tower.SLOT_BASE + 8, 0, "yay", 1]])
	assert(mgr._late.has(Tower.SLOT_BASE + 8), "henüz kurulmamış kulenin silahı bekletilir")
	t.free()
	assert(not mgr.stands.has(id), "kule gidince yuva kalkar")
	mgr.free()
	p.free()
	GameManager.owned_weapons = old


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
