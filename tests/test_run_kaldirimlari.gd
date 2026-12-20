extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Pads: GDScript = preload("res://scripts/rune_pads.gd")
const Waves: GDScript = preload("res://scripts/castle_waves.gd")

var _boons: Array = []


func _on_boon(id: String, tier: int, times: int, source: String) -> void:
	_boons.append([id, tier, times, source])


func _mgr() -> Node:
	var m: Node = Pads.new()
	get_tree().current_scene.add_child(m)
	m.set_process(false)
	for s: Array in Meta.RUN_KALDIRIMLARI:
		m.call("add_pad", s[0], s[1])
	return m


func _stander(at: Vector2) -> Node2D:
	var p := Node2D.new()
	add_child(p)
	p.global_position = at - Pads.FEET
	return p


func test_three_pads_great_in_the_middle_on_free_ground() -> void:
	var spots: Array = MapProfiles.get_profile(MapProfiles.KALE_ID).get("run_kaldirimlari", [])
	assert(spots.size() == 3 and str(spots[1][0]) == "orta", "sol / orta / sağ")
	assert(spots[0][1].x < spots[1][1].x and spots[1][1].x < spots[2][1].x)
	assert(not MapProfiles.get_profile("dort_kose").has("run_kaldirimlari"), "yalnız kale haritasında")
	var map: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	var walls: TileMapLayer = map.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	for s: Array in spots:
		var half: Vector2 = Pads.PadScript.half_of(s[0])
		for i in 24:
			var a: float = TAU * float(i) / 24.0
			var cell: Vector2i = Vector2i(((s[1] as Vector2) + Vector2(cos(a) * half.x, sin(a) * half.y)) / 16.0)
			assert(walls.get_cell_source_id(cell) == -1, "%s kaldırımı engele değiyor %s" % [s[0], cell])
	map.free()


func test_fill_takes_ten_seconds_then_rests_four_minutes() -> void:
	NetworkManager.team_boon_granted.connect(_on_boon)
	_boons.clear()
	var m: Node = _mgr()
	var p: Node2D = _stander(Meta.RUN_KALDIRIMLARI[0][1])
	for i in 99:
		m.call("tick", 0.1, [p])
	assert(_boons.is_empty() and m.pads[0]["progress"] > 0.95, "10 saniyeden önce dolmaz")
	for i in 2:
		m.call("tick", 0.1, [p])
	assert(_boons.size() == 1 and _boons[0][1] == Pads.NORMAL_TIER and _boons[0][3] == Pads.SOURCE_NORMAL, str(_boons))
	assert(float(m.pads[0]["rest"]) > 239.0 and float(m.pads[0]["progress"]) == 0.0, "dinlenmeye geçer")
	assert(float(m.pads[1]["rest"]) == 0.0, "diğer kaldırımlar etkilenmez")
	m.call("tick", 200.0, [p])
	assert(_boons.size() == 1, "dinlenirken dolmaz")
	m.call("tick", 41.0, [])
	assert(float(m.pads[0]["rest"]) == 0.0 and (m.call("marks") as Array).size() == 3, "4 dakikada yenilenir")
	p.global_position = Meta.RUN_KALDIRIMLARI[1][1] - Pads.FEET
	for i in 101:
		m.call("tick", 0.1, [p])
	assert(_boons.size() == 2 and _boons[1][1] == Pads.GREAT_TIER and _boons[1][3] == Pads.SOURCE_GREAT, "orta rün en güçlü")
	NetworkManager.team_boon_granted.disconnect(_on_boon)
	p.queue_free()
	m.free()


func test_leaving_drains_and_two_players_are_not_faster() -> void:
	var m: Node = _mgr()
	var a: Node2D = _stander(Meta.RUN_KALDIRIMLARI[2][1])
	var b: Node2D = _stander(Meta.RUN_KALDIRIMLARI[2][1] + Vector2(30, 8))
	m.call("tick", 5.0, [a, b])
	assert(is_equal_approx(float(m.pads[2]["progress"]), 0.5), "kişi sayısı hızlandırmaz")
	m.call("tick", 4.0, [])
	assert(is_equal_approx(float(m.pads[2]["progress"]), 0.3), "inince yavaşça boşalır")
	a.queue_free()
	b.queue_free()
	m.free()


func test_great_rune_gives_more_and_state_roundtrip() -> void:
	for id: String in Waves.BOONS:
		var small: float = Waves.boon_value(id, Pads.NORMAL_TIER, Pads.BOON_TIMES)
		var big: float = Waves.boon_value(id, Pads.GREAT_TIER, Pads.BOON_TIMES)
		assert(small > 0.0 and big > small * 1.3, "%s: %.2f / %.2f" % [id, small, big])
		assert(big < Waves.boon_value(id), "Uçan Şeytan ödülü daha büyük kalır: " + id)
	var m: Node = _mgr()
	var other: Node = _mgr()
	m.pads[0]["progress"] = 0.4
	m.pads[1]["rest"] = 240.0
	other.call("apply_state", m.call("state"))
	assert(is_equal_approx(float(other.pads[0]["progress"]), 0.4) and float(other.pads[1]["rest"]) == 240.0)
	other.call("apply_state", PackedFloat32Array([1.0]))
	assert(is_equal_approx(float(other.pads[0]["progress"]), 0.4), "bozuk paket yok sayılır")
	m.free()
	other.free()
