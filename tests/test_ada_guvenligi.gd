extends Node

## ADA GÜVENLİĞİ (island_safety.gd + drop_shore_drift.gd; kullanıcı 2026-11-30: "suyun üstüne dash atıp ... minik adada sıkışıp takılıyoruz",
## "suya düşen ödüllerin karaya yavaşça çekilmesini istiyorum"). Gerçek Dört Köşe bake'i üzerinde.

const IslandSafety: GDScript = preload("res://scripts/island_safety.gd")
const TC: GDScript = preload("res://scripts/terrain_collision.gd")
const Meta: GDScript = preload("res://scripts/dort_kose_meta.gd")
const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const GoldScene: PackedScene = preload("res://scenes/gold_drop.tscn")
const ChestScene: PackedScene = preload("res://scenes/chest_drop.tscn")

var _prev_map: String = ""
var _harita: Node = null


func _setup(map_id: String = "dort_kose") -> void:
	_prev_map = GameManager.selected_map
	GameManager.selected_map = map_id
	_harita = (load(str(MapProfiles.get_profile("dort_kose")["sahne"])) as PackedScene).instantiate()
	_harita.name = "Harita"
	add_child(_harita)
	_reset_caches()


func _teardown() -> void:
	_harita.free()
	_reset_caches()
	GameManager.selected_map = _prev_map


func _reset_caches() -> void:
	GameManager.set("_terrain_layers_searched", false)
	GameManager.set("_map_world_rect_searched", false)
	TC.call("reset")
	IslandSafety.call("reset")


## Ana adadan kopuk noktalar: [deniz noktaları, kopuk kara noktaları] (hücre merkezleri).
func _stranded_points() -> Array:
	var sea: Array[Vector2] = []
	var islet: Array[Vector2] = []
	var rect: Rect2 = GameManager.get_map_world_rect().grow(-24.0)
	var y: float = rect.position.y
	while y < rect.end.y:
		var x: float = rect.position.x
		while x < rect.end.x:
			var p: Vector2 = TC.call("cell_center", TC.call("cell_of", Vector2(x, y)))
			if IslandSafety.call("is_stranded", p):
				if TC.call("is_cell_water", TC.call("cell_of", p)):
					sea.append(p)
				else:
					islet.append(p)
			x += 16.0
		y += 16.0
	return [sea, islet]


func test_main_island_and_landings() -> void:
	_setup()
	assert(IslandSafety.call("ensure"), "ada haritasında kurulur")
	assert((IslandSafety.get("_main") as Dictionary).size() > 2000, "ana ada büyük")
	assert(IslandSafety.call("can_land", Meta.SPAWN), "doğuş ana adada")
	assert(not IslandSafety.call("is_stranded", Meta.SPAWN))
	var pts: Array = _stranded_points()
	print("ADA main=%d deniz=%d kopuk_kara=%d kiyi=%d" % [(IslandSafety.get("_main") as Dictionary).size(), (pts[0] as Array).size(),
			(pts[1] as Array).size(), (IslandSafety.get("_landings") as PackedVector2Array).size()])
	assert((pts[0] as Array).size() > 100, "deniz kopuk sayılır")
	for p: Vector2 in IslandSafety.get("_landings") as PackedVector2Array:
		assert(IslandSafety.call("can_land", p) and not IslandSafety.call("is_stranded", p))
		assert(not IslandSafety.call("is_drop_stranded", p), "kıyıya çekilen eşya karada sayılır: %s" % p)
	_teardown()


func test_dash_end_never_leaves_main_island() -> void:
	_setup()
	var checked: int = 0
	var clipped: int = 0
	assert(IslandSafety.call("ensure"))
	for from: Vector2 in IslandSafety.get("_landings") as PackedVector2Array:
		for i in range(8):
			var to: Vector2 = from + Vector2.from_angle(float(i) * PI / 4.0) * 128.0
			var end: Vector2 = IslandSafety.call("safe_dash_end", from, to)
			assert(IslandSafety.call("can_land", end), "atılış ana adada biter: %s -> %s" % [from, to])
			checked += 1
			if end != to:
				clipped += 1
	assert(checked > 500 and clipped > 0, "kıyıdan denize atılışlar kırpılıyor (%d / %d)" % [clipped, checked])
	_teardown()


func test_other_maps_untouched() -> void:
	_setup("ana")
	var far := Vector2(-500.0, -500.0)
	assert(not IslandSafety.call("ensure"))
	assert(IslandSafety.call("can_land", far))
	assert(not IslandSafety.call("is_stranded", far))
	assert(IslandSafety.call("safe_dash_end", Vector2.ZERO, far) == far)
	_teardown()


func test_player_dash_stays_ashore_and_gets_rescued() -> void:
	_setup()
	var prev_id: int = GameManager.selected_char_id
	var prev_char: int = GameManager.selected_character
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	p.set_physics_process(false)
	## sağında deniz olan bir kıyı noktası
	assert(IslandSafety.call("ensure"))
	var from := Vector2.INF
	for l: Vector2 in IslandSafety.get("_landings") as PackedVector2Array:
		if not IslandSafety.call("can_land", l + Vector2(128.0, 0.0)):
			from = l
			break
	assert(from != Vector2.INF)
	p.global_position = from
	p.set("facing", "right")
	await p.call("_skill_talon_dash")
	assert(IslandSafety.call("can_land", p.global_position), "Talon hamlesi denizde bitmez: %s" % p.global_position)
	## kopuk noktaya konan karakter karaya süzülür
	var pts: Array = _stranded_points()
	var samples: Array[Vector2] = [(pts[0] as Array)[0]]
	if not (pts[1] as Array).is_empty():
		samples.append((pts[1] as Array)[0])
	for s: Vector2 in samples:
		p.global_position = s
		p.call("_process_island_rescue", 0.1)
		assert(p.global_position == s, "bekleme süresi dolmadan taşınmaz")
		for i in range(600):
			p.call("_process_island_rescue", 0.05)
		assert(IslandSafety.call("can_land", p.global_position), "kurtarma ana adaya getirir: %s -> %s" % [s, p.global_position])
	p.free()
	GameManager.selected_char_id = prev_id
	GameManager.selected_character = prev_char
	_teardown()


func test_sea_drops_drift_to_land() -> void:
	_setup()
	var pts: Array = _stranded_points()
	var sea: Vector2 = (pts[0] as Array)[(pts[0] as Array).size() / 3]
	var drops: Array[Node2D] = []
	for scene: PackedScene in [GoldScene, ChestScene]:
		var d: Node2D = scene.instantiate()
		add_child(d)
		d.global_position = sea
		drops.append(d)
	var dry: Node2D = GoldScene.instantiate()
	add_child(dry)
	dry.global_position = Meta.SPAWN
	await get_tree().process_frame
	await get_tree().process_frame
	var ticker: Node = get_tree().root.get_node_or_null("DropShoreDrift")
	assert(ticker != null, "eşyalar kaydoldu")
	assert((ticker.get("_items") as Array).size() == 3, "altın + sandık + karadaki altın")
	ticker.set_physics_process(false)
	ticker.call("_physics_process", 0.1)
	assert(drops[0].global_position.distance_to(sea) < 6.0, "önce suda görünür")
	var start: Vector2 = drops[0].global_position
	ticker.call("_physics_process", 1.0)
	ticker.call("_physics_process", 1.0)
	assert(drops[0].global_position.distance_to(start) < 70.0, "yavaş çekilir")
	assert((ticker.get("_items") as Array).size() <= 2, "karadaki eşya listeden çıktı")
	for i in range(1500):
		ticker.call("_physics_process", 0.1)
	assert((ticker.get("_items") as Array).is_empty(), "hepsi karaya vardı")
	for d: Node2D in drops:
		assert(not IslandSafety.call("is_drop_stranded", d.global_position), "karada: %s" % d.global_position)
		d.free()
	assert(dry.global_position.distance_to(Meta.SPAWN) < 8.0, "karadaki eşya yerinde")
	dry.free()
	ticker.free()
	_teardown()
