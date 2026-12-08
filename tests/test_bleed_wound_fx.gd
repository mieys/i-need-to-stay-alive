extends Node


const Wound := preload("res://scripts/bleed_wound_fx.gd")
const Anchors := preload("res://scripts/bleed_anchor_table.gd")
const Behavior := preload("res://scripts/enchant_behavior.gd")
const ScytheTrait := preload("res://scripts/weapon_traits/kanli_pence.gd")
const GOBLIN := "res://scenes/creatures/enemy_goblin1.tscn"
const SKELETON := "res://scenes/creatures/enemy_iskelet1.tscn"
const GOLEM := "res://scenes/creatures/enemy_golem1.tscn"
const CREATURES_DIR := "res://scenes/creatures/"


func _spawn(path: String, pos: Vector2 = Vector2(200.0, 200.0)) -> Node2D:
	var e: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	add_child(e)
	e.global_position = pos
	return e


func _run(fx: Node2D, secs: float) -> void:
	var t: float = 0.0
	while t < secs and is_instance_valid(fx) and not fx.is_queued_for_deletion():
		fx.call("_process", 1.0 / 60.0)
		t += 1.0 / 60.0


func test_every_creature_sheet_has_anchors() -> void:
	for f in DirAccess.get_files_at(CREATURES_DIR):
		if not f.ends_with(".tscn"):
			continue
		var e: Node = (load(CREATURES_DIR + f) as PackedScene).instantiate()
		var cell: int = int(e.get("cell_size"))
		for prop: String in ["walk_texture", "idle_texture", "attack_texture", "hurt_texture"]:
			var tex: Texture2D = e.get(prop) as Texture2D
			if tex == null or tex.resource_path.ends_with("/empty.png"):
				continue
			var raw: PackedByteArray = Wound._rows_for(tex, cell)
			assert(not raw.is_empty(), "%s %s tabloda yok: python tools/gen_bleed_anchors.py" % [f, prop])
			var frames: int = maxi(1, int(tex.get_width() / float(cell))) * 4
			assert(raw.size() == 1 + frames * Anchors.STRIDE, "%s %s kare sayısı eski: %d / %d" % [f, prop, raw.size(), frames])
			for i in frames:
				assert(raw[1 + i * Anchors.STRIDE] < cell and raw[2 + i * Anchors.STRIDE] < cell, "%s %s kare %d hücre dışında" % [f, prop, i])
		e.free()


func test_wound_sits_on_the_body_and_follows_the_frame() -> void:
	var e: Node2D = _spawn(GOBLIN)
	var fx: Node2D = Wound.show_on(e, 5, 4.0, 0)
	var spr: Sprite2D = e.get_node("Sprite2D")
	assert(fx != null and fx.get_parent() == spr, "yara sprite'ın çocuğu")
	assert(Wound.show_on(e, 5, 4.0, 0) == fx, "ikinci vuruş yeni düğüm açmaz")
	var seen: Dictionary = {}
	for i in spr.hframes * 4:
		spr.frame = i
		fx.call("_track")
		var a: Vector2 = fx.call("_anchor")
		seen[a] = true
		var up: float = -(a.y * spr.scale.y)
		assert(up > 2.0 and up < 24.0 and absf(a.x) < 12.0, "kare %d yarası gövdede değil: %s" % [i, a])
	assert(seen.size() > 1, "yara kareyle birlikte oynamalı")
	e.free()
	assert(Wound._by_host.is_empty(), "yaratık gidince kayıt kalmaz")


func test_cut_count_follows_the_stacks() -> void:
	assert(Wound.cuts_for(1) == 1 and Wound.cuts_for(2) == 1 and Wound.cuts_for(3) == 2 and Wound.cuts_for(4) == 2 and Wound.cuts_for(5) == 3 and Wound.cuts_for(8) == 3)
	var b: Node = ScytheTrait.new()
	assert(int(b.call("bleed_look", 1)) == 3, "tırpan iki kesik gösterir")
	b.free()


func test_spray_flies_and_leaves_nothing_on_the_ground() -> void:
	var e: Node2D = _spawn(GOBLIN)
	var fx: Node2D = Wound.show_on(e, 5, 4.0, 0, 0.5, false, true)
	fx.call("_spray")
	assert((fx.get("_drops") as Array).size() == 6 and Wound._live_drops == 6, "6 damla saçılır: %d" % Wound._live_drops)
	_run(fx, 1.2)
	assert((fx.get("_drops") as Array).is_empty() and (fx.get("_splashes") as Array).is_empty(), "yere inen damla kaybolur")
	assert(Wound._live_drops == 0, "damla bütçesi geri verilir: %d" % Wound._live_drops)
	fx.call("_spray")
	e.free()
	assert(Wound._live_drops == 0, "yaratık yarıda gidince bütçe sızmaz: %d" % Wound._live_drops)


func test_wound_closes_when_bleeding_ends() -> void:
	var e: Node2D = _spawn(GOBLIN)
	var fx: Node2D = Wound.show_on(e, 3, 1.0, 0)
	_run(fx, 0.9)
	assert(not fx.is_queued_for_deletion(), "kanama sürerken yara durur")
	_run(fx, 2.0)
	assert(fx.is_queued_for_deletion(), "süre bitince yara kapanır")
	e.free()


func test_two_sources_keep_the_stronger_wound() -> void:
	var e: Node2D = _spawn(GOBLIN)
	var fx: Node2D = Wound.show_on(e, 5, 4.0, 11)
	Wound.show_on(e, 1, 4.0, 22)
	assert(int(fx.get("_level")) == 3, "zayıf kaynak güçlüyü ezmez: %d" % int(fx.get("_level")))
	Wound.clear_on(e, 11)
	Wound.show_on(e, 1, 4.0, 22)
	assert(int(fx.get("_level")) == 1, "güçlü kaynak bitince zayıf kalır: %d" % int(fx.get("_level")))
	e.free()


func test_manual_source_pulses_only_with_damage() -> void:
	var e: Node2D = _spawn(GOBLIN)
	var fx: Node2D = Wound.show_on(e, 3, 4.0, 0, 0.5, false, true)
	_run(fx, 1.4)
	var s: float = fx.get("_since")
	assert(s > 1.4, "kendi saatiyle vurmaz: %f" % s)
	Wound.pulse_on(e, 3, 0)
	assert(float(fx.get("_since")) == 0.0, "hasar tikiyle vurur")
	e.free()
	var e2: Node2D = _spawn(GOBLIN)
	var fx2: Node2D = Wound.show_on(e2, 3, 4.0, 7, 0.5, true)
	_run(fx2, 0.6)
	assert(float(fx2.get("_since")) < 0.2, "uzak kaynak kendi saatiyle vurur: %f" % float(fx2.get("_since")))
	e2.free()


func test_weapon_dot_shows_and_clears_the_wound() -> void:
	var b: Node = Behavior.new()
	add_child(b)
	var e: Node2D = _spawn(GOBLIN)
	for i in 5:
		b.call("dot_add", e, 1.0, 4.0, 5)
	var fx: Node2D = Wound.of(e)
	assert(fx != null and int(fx.get("_level")) == 3, "5 yığın = 3 kesik")
	b.call("dot_clear", e)
	assert((fx.get("_sources") as Dictionary).is_empty(), "kanama patlayınca yara kapanır")
	b.free()
	e.free()


func test_network_message_shows_the_wound_on_other_players() -> void:
	var e: Node2D = _spawn(GOBLIN)
	e.set_meta("network_enemy_id", 987654)
	NetworkManager._enemies_by_net_id[987654] = e
	NetworkManager.apply_bleed_wounds(PackedInt32Array([987654]), PackedByteArray([5, 40, 5]), 42)
	var fx: Node2D = Wound.of(e)
	if get_tree().current_scene != null:
		assert(fx != null and int(fx.get("_level")) == 3 and (fx.get("_sources") as Dictionary).has(42), "mesaj yarayı açar")
		NetworkManager.apply_bleed_wounds(PackedInt32Array([987654]), PackedByteArray([0, 0, 5]), 42)
		assert((fx.get("_sources") as Dictionary).is_empty(), "0 yığın yarayı kapatır")
	NetworkManager.apply_bleed_wounds(PackedInt32Array([987654]), PackedByteArray([5]), 42)
	NetworkManager._enemies_by_net_id.erase(987654)
	e.free()


func test_blood_colour_follows_the_creature_and_big_bodies_get_big_cuts() -> void:
	var g: Node2D = _spawn(GOBLIN)
	var s: Node2D = _spawn(SKELETON)
	var big: Node2D = _spawn(GOLEM)
	var a: Node2D = Wound.show_on(g, 1, 2.0)
	var b: Node2D = Wound.show_on(s, 1, 2.0)
	var c: Node2D = Wound.show_on(big, 1, 2.0)
	assert(a.get("_ink") != b.get("_ink"), "iskelet kemik tozu renginde")
	assert(int(a.get("_big")) == 0 and int(c.get("_big")) == 1, "golemde uzun kesik")
	g.free()
	s.free()
	big.free()
