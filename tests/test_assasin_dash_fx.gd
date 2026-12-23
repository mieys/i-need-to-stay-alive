extends Node


const DashScene: PackedScene = preload("res://scenes/fx_assasin_dash.tscn")

var _spawned: Array[Node] = []


func _body(at: Vector2) -> Node2D:
	var b := Node2D.new()
	add_child(b)
	b.global_position = at
	b.scale = Vector2(0.5, 0.5)
	_spawned.append(b)
	return b


func _fx(body: Node2D, a: Vector2, b: Vector2) -> Node2D:
	var fx: Node2D = DashScene.instantiate()
	fx.set("from", a)
	fx.set("to", b)
	body.add_child(fx)
	return fx


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_tail_follows_body_then_wraps_and_clears() -> void:
	var a := Vector2(100, 50)
	var b := a + Vector2(124.8, 0)
	var body := _body(a)
	var fx := _fx(body, a, b)
	fx.set_process(false)
	assert((fx.get("_sprites") as Array).size() == 2, "arka + ön katman")
	assert(fx.call("_head") <= 0.01, "gövde kıpırdamadan kuyruk uzamamalı")
	body.global_position = a.lerp(b, 0.5)
	fx.call("_process", 0.12)
	var half: float = fx.call("_head")
	assert(absf(half - (fx.get("_len") * 0.5 - 4.0)) < 1.0, "baş gövdeyi izlemeli (%s)" % half)
	assert(fx.get("_arrived") == false, "yolda varmış sayılmamalı")
	body.global_position = b
	fx.call("_process", 0.12)
	assert(fx.get("_arrived") == true, "varınca dolanma başlar")
	fx.call("_process", 0.16)
	assert(fx.call("_head") > fx.get("_len") + 50.0, "kuyruk gövdenin önünden dolanmalı")
	body.global_position = b + Vector2(0, 8)
	fx.call("_process", 0.01)
	assert((fx.get("_drift") as Vector2).y > 5.0, "yürüyen Felix'i izlemeli")
	fx.call("_process", 0.6)
	assert(not (fx.get("_sprites")[0] as Sprite2D).visible, "bitince görünmez")
	_cleanup()


func test_strand_table_reads_as_floats() -> void:
	var table: Array[PackedFloat32Array] = (load("res://scripts/fx_assasin_dash.gd") as GDScript).get("_strands")
	assert(table.size() == 5, "beş tel")
	for r: PackedFloat32Array in table:
		assert(r.size() == 5 and r[2] > 0.2 and r[3] > 0.2, "tel ölçüsü sıfır okunmamalı")


func test_late_remote_body_still_finishes() -> void:
	var a := Vector2.ZERO
	var body := _body(a)
	var fx := _fx(body, a, Vector2(0, -124.8))
	fx.set_process(false)
	fx.call("_process", 0.4)
	assert(fx.get("_arrived") == false and is_equal_approx(fx.get("_clock"), 0.24), "geciken kukla beklenir")
	fx.call("_process", 0.2)
	assert(fx.get("_arrived") == true, "sınır dolunca biter")
	_cleanup()


func test_blocked_or_missing_path_is_silent() -> void:
	var body := _body(Vector2.ZERO)
	var short := _fx(body, Vector2.ZERO, Vector2(2, 0))
	var none: Node2D = DashScene.instantiate()
	body.add_child(none)
	assert(short.get("_vp") == null and none.get("_vp") == null, "yol yoksa çizim yok")
	_cleanup()


func test_dash_has_no_generic_burst() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	var i: int = src.find("func _assasin_dash2_execute")
	var body: String = src.substr(i, src.find("\nfunc ", i + 10) - i)
	assert(not body.contains("_spawn_burst"), "hamle başında genel patlama olmamalı")
	assert(body.contains("\"from\": start_pos"), "yol diğer oyunculara da gitmeli")
