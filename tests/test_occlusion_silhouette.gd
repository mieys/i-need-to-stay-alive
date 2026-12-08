extends Node

## ÖRTÜ SİLÜETİ (occlusion_silhouette.gd, 2026-12-03): bina/ağaç ya da önündeki yaratık oyuncunun gövdesini örtünce üstte (z 4) silüet belirir; arkadaki /
## uzaktaki şey sayılmaz; görünmezken gösterilmez. Harita kalıbı test_depth_occluders.gd'den (Bina A: x 83-115, y 71-183, kök 183).

const DepthScript := preload("res://scripts/depth_occluders.gd")
const SilScript := preload("res://scripts/occlusion_silhouette.gd")
const DepthTest := preload("res://tests/test_depth_occluders.gd")

var _spawned: Array = []


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _player(feet: Vector2) -> Node2D:
	var p := Node2D.new()
	p.add_to_group("player")
	var a := AnimatedSprite2D.new()
	a.name = "AnimatedSprite2D"
	var img := Image.create(20, 30, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.5, 0.9, 1.0))
	var sf := SpriteFrames.new()
	sf.add_frame("default", ImageTexture.create_from_image(img))
	a.sprite_frames = sf
	a.animation = "default"
	p.add_child(a)
	_track(p)
	add_child(p)
	p.global_position = feet - Vector2(0.0, DepthScript.FEET_OFFSET)
	return p


func _creature(pos: Vector2) -> Node2D:
	var e := Node2D.new()
	e.add_to_group("enemies")
	var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.2, 0.2, 1.0))
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = ImageTexture.create_from_image(img)
	spr.offset = Vector2(0.0, -24.0) ## resmin altı = ayak
	e.add_child(spr)
	_track(e)
	add_child(e)
	e.global_position = pos
	return e


func _world() -> Array:
	var helper: Node = _track(DepthTest.new())
	var harita: Node2D = _track(helper._make_map()) as Node2D
	add_child(harita)
	var dep: Node = DepthScript.new()
	dep.setup(harita)
	_track(dep)
	var sil: Node = _track(SilScript.new())
	add_child(sil)
	return [dep, sil]


func _run(sil: Node, frames: int = 20) -> void:
	for i in range(frames):
		sil._process(0.05)


func _power(p: Node2D) -> float:
	var s: Sprite2D = p.get_node_or_null(SilScript.NODE_NAME) as Sprite2D
	if s == null or not s.visible:
		return 0.0
	return float((s.material as ShaderMaterial).get_shader_parameter("guc"))


func test_static_helpers() -> void:
	assert(not SilScript.want_on(0.5, false) and SilScript.want_on(0.51, false), "yarıdan FAZLASI örtülünce açılır")
	assert(SilScript.want_on(0.45, true) and not SilScript.want_on(0.35, true), "histerezis: sınırda titremez")


func test_behind_building_shows_silhouette_in_front_does_not() -> void:
	var w: Array = _world()
	var dep: Node = w[0]
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(99, 160)) ## ayak 160 < kök 183: binanın arkasında, gövde tamamen binanın opak alanında
	assert(sil.cover_of(p, [dep], get_tree()) > 0.85, "bina gövdeyi örtüyor (baş tepesi çatının 3 px üstünde): %f" % sil.cover_of(p, [dep], get_tree()))
	_run(sil)
	assert(_power(p) > 0.99, "arkadayken silüet tam güçte: %f" % _power(p))
	var s: Sprite2D = p.get_node(SilScript.NODE_NAME)
	assert(not s.z_as_relative and s.z_index > DepthScript.FRONT_Z, "silüet ön kopyaların üstünde")
	assert(s.texture != null, "geçerli kare kopyalandı")
	p.global_position = Vector2(99, 230) - Vector2(0.0, DepthScript.FEET_OFFSET) ## binanın önünde
	_run(sil)
	assert(_power(p) == 0.0, "önündeyken silüet yok")
	_cleanup()


func test_partial_cover_does_not_activate() -> void:
	var w: Array = _world()
	var dep: Node = w[0]
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(99, 160))
	p.global_position.x = 115.0 + 4.0 ## gövde 20 px geniş (109-129): yalnız 6 px'i binanın (sağ kenar 115) arkasında
	var c: float = sil.cover_of(p, [dep], get_tree())
	assert(c > 0.1 and c < 0.5, "kısmi örtü: %f" % c)
	_run(sil)
	assert(_power(p) == 0.0, "yarıdan azı örtülüyken silüet yok")
	p.global_position.x = 115.0 - 4.0 ## 14 px'i arkada
	_run(sil)
	assert(_power(p) > 0.99, "yarıdan fazlası örtülünce silüet var")
	_cleanup()


func test_stacked_creatures_are_not_double_counted() -> void:
	var w: Array = _world()
	var dep: Node = w[0]
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(600, 400))
	var one: Node2D = _creature(Vector2(620, 412)) ## 32 px geniş (604-636): gövdenin (590-610) yalnız sağ 6 px'i
	var c1: float = sil.cover_of(p, [dep], get_tree())
	assert(c1 > 0.1 and c1 < 0.5, "tek yaratık kısmi örter: %f" % c1)
	for i in range(5):
		_creature(one.global_position)
	assert(is_equal_approx(sil.cover_of(p, [dep], get_tree()), c1), "aynı yeri örten yaratıklar bir kez sayılır")
	_run(sil)
	assert(_power(p) == 0.0)
	_cleanup()


func test_other_players_never_trigger() -> void:
	var w: Array = _world()
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(600, 400))
	var other: Node2D = _player(Vector2(600, 403))
	other.remove_from_group("player")
	other.add_to_group("remote_players")
	var decoy: Node2D = _creature(Vector2(600, 412))
	decoy.remove_from_group("enemies")
	decoy.add_to_group("player_allies")
	decoy.add_to_group("player_decoys")
	_run(sil)
	assert(_power(p) == 0.0 and _power(other) == 0.0, "oyuncular (ve oyuncu görünümlü gölge kopya) birbirini örtünce silüet yok")
	_cleanup()


func test_creature_in_front_shows_behind_does_not() -> void:
	var w: Array = _world()
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(600, 400)) ## açık arazi
	_run(sil)
	assert(_power(p) == 0.0, "açıkta silüet yok")
	var c: Node2D = _creature(Vector2(600, 412)) ## ayağı oyuncunun 12 px önünde, gövdesi oyuncuyu kaplıyor
	_run(sil)
	assert(_power(p) > 0.99, "önündeki yaratık örtünce silüet: %f" % _power(p))
	c.global_position = Vector2(600, 390) ## arkasına geçti (oyuncu onun üstünde çizilir)
	_run(sil)
	assert(_power(p) == 0.0, "arkadaki yaratık sayılmaz")
	_cleanup()


func test_invisible_player_gets_no_silhouette() -> void:
	var w: Array = _world()
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(99, 160))
	p.modulate.a = 0.35 ## Assasin görünmezliği (kök modulate)
	_run(sil)
	assert(_power(p) == 0.0, "görünmez oyuncunun silüeti çizilmez (gizlenmeyi açık etmesin)")
	_cleanup()


## 2026-12-04 hata: ölen karakter listeden düşünce silüet son ayakta karesiyle cesedin üstünde asılı kalıyordu.
func test_dead_player_silhouette_hides() -> void:
	var w: Array = _world()
	var sil: Node = w[1]
	var p: Node2D = _player(Vector2(99, 160))
	var gs := GDScript.new()
	gs.source_code = "extends Node2D\nvar is_dead: bool = false\n"
	gs.reload()
	p.set_script(gs)
	_run(sil)
	assert(_power(p) > 0.99, "ölmeden önce binanın arkasında silüet var")
	p.set("is_dead", true)
	sil._process(0.05)
	assert(_power(p) == 0.0, "ölünce silüet hemen kaybolur")
	_cleanup()


## Gerçek harita: örtü tablosu kurulumu (ilk sorguda, bir kez) kısa sürmeli ve sorgu ucuz olmalı.
func test_real_map_cover_table_cost() -> void:
	var main := Node2D.new()
	main.name = "Main"
	_track(main)
	add_child(main)
	var harita: Node = (load("res://scenes/harita_baked.tscn") as PackedScene).instantiate()
	harita.name = "Harita"
	main.add_child(harita)
	var tree_sway: Node = preload("res://scripts/tree_sway.gd").new()
	tree_sway.setup(harita)
	var dep: Node = DepthScript.new()
	dep.setup(harita)
	var t0: int = Time.get_ticks_usec()
	var pts := PackedVector2Array()
	for i in range(60):
		pts.append(Vector2(1.0 + float(i % 6) * 3.5, 1.0 + float(i / 6) * 3.0))
	var hit := PackedByteArray()
	hit.resize(60)
	dep.front_cover_points(pts, Rect2(0, 0, 20, 30), 30.0, hit)
	var build_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var cells: int = 0
	for k in dep._cover_src:
		cells += (dep._cover_src[k] as Array).size()
	t0 = Time.get_ticks_usec()
	for i in range(1000):
		var o := Vector2(float(i % 50) * 37.0, float(i / 50) * 41.0)
		var h := PackedByteArray()
		h.resize(60)
		dep.front_cover_points(Transform2D(0.0, o) * pts, Rect2(o, Vector2(20.0, 30.0)), o.y + 30.0, h)
	var q_us: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("ORTU_SILUET kurulum %.1f ms, %d girdi, sorgu %.2f us" % [build_ms, cells, q_us])
	assert(cells > 100, "gerçek haritada örtü girdisi var")
	assert(build_ms < 400.0, "kurulum %.1f ms" % build_ms)
	assert(q_us < 120.0, "sorgu %.2f us" % q_us)
	dep.free()
	tree_sway.free()
	_cleanup()
