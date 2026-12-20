extends Node

## ZİNDAN BİÇİMLİ HARİTALAR (madde 444/449; madde 463'den beri ana haritada zindan YOK - eski üç zindanın testleri bu haritalara taşındı):
## seçilebilir üç haritanın (Batık Nekropol / Taşkın Hisar / Lağım Ağı) pişmiş verisi + dünya kaydı + kaçış kuralı + yönetici etkileşimleri.
##  - veri: boyut ana haritanın (256x256) ~%70'i, doğuş, sunak, avcı, kaynak, sandık, tuzak, sakinler, ışık;
##  - KAÇIŞ: tüm yürünür hücreler doğuşa bağlı; tek bir kapı (ya da bir kolun indirdiği kapı grubu) kapanınca hiçbir oda doğuştan kopmuyor;
##  - dünya kaydı + AYAK KURALI (dungeon_world.gd, madde 460): hareket ayaktan (kök = ayak - FEET_SHIFT), görüş/mermi kaymaz, nesne yalnız hareket,
##    saklanma hücresi = çalılık kuralı, yol ızgarasında hareket hücresi bir satır yukarı (MOVE_SHIFT), sis yerinde, kapı aç/kapa;
##  - DungeonManager (harita kipi): kapı kapanır ve süresi dolunca açılır, kaynak toplama (ikinci kez yok), sunak alımı kart statı verir ve bedeli artar.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const DungeonDefsScript := preload("res://scripts/dungeon/dungeon_defs.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const DungeonDataScript := preload("res://scripts/dungeon/dungeon_data.gd")
const DungeonManagerScript := preload("res://scripts/dungeon/dungeon_manager.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const MAPS: Array[String] = ["batik_nekropol", "taskin_hisar", "lagim_agi"]
const MAP_CELLS := 256 * 256

var _main: Node2D = null


class FakePlayer extends Node2D:
	var in_dungeon: String = ""
	var is_dead: bool = false
	var is_chat_typing: bool = false
	var max_health: float = 100.0
	var upgrades: Array = []

	func apply_upgrade(id: String, tier: int = 1) -> void:
		upgrades.append([id, tier])


func _skip() -> bool:
	return OS.get_environment("HARITA") != "" ## ortam değişkeni harita seçimini ezer (geliştirme)


func _data(id: String) -> Resource:
	return load(str(MapProfiles.get_profile(id)["veri"]))


func _reset_caches() -> void:
	GameManager._terrain_su_layer = null
	GameManager._terrain_ev_layer = null
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	GameManager._map_world_rect_searched = false
	TerrainCollisionScript.reset()
	DungeonWorldScript.reset()
	EnemyPathingScript.reset()


## Seçili haritayı sahte bir Main'e kurar (MapProfiles.install: pişmiş sahne + görünmez duvar katmanı), sahneyi current_scene yapar.
func _load_map(id: String) -> void:
	GameManager.selected_map = id
	_main = Node2D.new()
	_main.name = "TestMain"
	var h := Node2D.new()
	h.name = "Harita"
	_main.add_child(h)
	assert(MapProfiles.install(_main), "harita kurulmadı: " + id)
	get_tree().root.add_child(_main)
	get_tree().current_scene = _main
	_reset_caches()


func _unload_map() -> void:
	if is_instance_valid(_main):
		_main.free()
	_main = null
	get_tree().current_scene = null
	_reset_caches()
	GameManager.selected_map = "ana"


static func _count(data: Resource, typ: String) -> int:
	return data.objects_of(typ).size()


## Kaçış kuralı: yürünür = boş / saklanma / (açık) kapı. Hızlı: yürünür maskesi bayt dizisi, BFS dizinle.
static func _walk_mask(data: Resource) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(data.cells.size())
	for i in range(data.cells.size()):
		var c: int = data.cells[i]
		m[i] = 1 if (c == DungeonDataScript.CELL_EMPTY or c == DungeonDataScript.CELL_HIDE or c == DungeonDataScript.CELL_GATE) else 0
	return m


static func _bfs(w: int, mask: PackedByteArray, sources: PackedInt32Array) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(mask.size())
	var q := PackedInt32Array()
	q.resize(mask.size())
	var tail: int = 0
	for i: int in sources:
		if mask[i] != 0 and seen[i] == 0:
			seen[i] = 1
			q[tail] = i
			tail += 1
	var head: int = 0
	while head < tail:
		var i: int = q[head]
		head += 1
		var x: int = i % w
		for j: int in [i + 1 if x + 1 < w else -1, i - 1 if x > 0 else -1, i + w, i - w]:
			if j >= 0 and j < mask.size() and mask[j] != 0 and seen[j] == 0:
				seen[j] = 1
				q[tail] = j
				tail += 1
	return seen


static func _rect_idx(r: Rect2, w: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(int(r.position.y / 16.0), int(r.end.y / 16.0)):
		for x in range(int(r.position.x / 16.0), int(r.end.x / 16.0)):
			out.append(y * w + x)
	return out


func _grid_idx(c: Vector2i) -> int:
	return (c.y - EnemyPathingScript._origin.y) * EnemyPathingScript._size.x + (c.x - EnemyPathingScript._origin.x)


## Ana harita: zindan yok (madde 463) - kayıt boş, DungeonManager kurulmaz.
func test_main_map_has_no_dungeons() -> void:
	if _skip():
		return
	GameManager.selected_map = "ana"
	assert(not MapProfiles.feature("zindan_etkilesim"), "ana haritada DungeonManager kurulmamalı")
	DungeonWorldScript.test_origin_px = Vector2.ZERO
	DungeonWorldScript.reset()
	assert(DungeonWorldScript.ensure())
	assert(DungeonWorldScript.dungeons().is_empty() and DungeonWorldScript.map_entry().is_empty(), "ana haritada zindan kaydı var")
	assert(not DungeonWorldScript.feet_rule_at(Vector2(100, 100)), "ana haritada ayak kuralı olmamalı")
	assert(DungeonWorldScript.region_rects().is_empty(), "C++ bölge dikdörtgeni kalmış")
	DungeonWorldScript.test_origin_px = null
	DungeonWorldScript.reset()


func test_cpp_region_rects() -> void:
	if not ClassDB.class_exists("EnemyWorld"):
		return
	var w: Node = ClassDB.instantiate("EnemyWorld")
	assert(w.has_method("set_region_rects"), "C++ kütüphanesi eski (bölge yok) - yeniden derle")
	w.call("set_region_rects", PackedFloat32Array([100.0, 100.0, 50.0, 50.0, 300.0, 0.0, 20.0, 20.0]))
	assert(int(w.call("get_region_of", Vector2(120, 120))) == 1, "bölge 1")
	assert(int(w.call("get_region_of", Vector2(305, 5))) == 2, "bölge 2")
	assert(int(w.call("get_region_of", Vector2(10, 10))) == 0, "ana harita")
	w.free()


## TUZAKLAR (madde 492): eskiden 3,6 sn'de bir, %14 can. Artık her tür en çok 2,6 sn'de bir, en az %25 can; ejder alevi 8 hücre.
func test_trap_timing_is_frequent_and_dangerous() -> void:
	var mgr: Node = DungeonManagerScript.new()
	for tur: String in ["diken", "ejder", "giyotin"]:
		var tm: Dictionary = DungeonManagerScript.trap_timing(tur)
		assert(float(tm["cycle"]) <= 2.6)
		assert(float(tm["player"]) >= 0.25)
		assert(float(tm["creature"]) >= 0.5)
		var rise: Array = tm["rise"]
		assert(float(rise[0]) < float(rise[1]) and float(rise[1]) < float(rise[2]) and float(rise[2]) < float(rise[3]) and float(rise[3]) <= float(tm["cycle"]))
		var full: float = 0.0
		var off: float = DungeonManagerScript.trap_offset("k", tm)
		for i in range(int(float(tm["cycle"]) * 100.0)):
			var t: float = float(i) * 0.01 - off
			if mgr.trap_level("k", t, tur) >= DungeonManagerScript.TRAP_HIT_LEVEL:
				full += 0.01
		assert(full >= 0.4) ## vurma penceresi en az 0,4 sn
	assert(DungeonWorldScript.EJDER_ROWS >= 8)
	mgr.free()
