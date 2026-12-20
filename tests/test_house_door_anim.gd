extends Node

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const HouseDoorAnimScript: GDScript = preload("res://scripts/house_door_anim.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const MAPS: Array[String] = [
	"res://scenes/dort_kose_baked.tscn",
	"res://scenes/col_ada_baked.tscn",
	"res://scenes/bataklik_ada_baked.tscn",
	"res://scenes/kis_ada_baked.tscn",
	"res://scenes/kale_vadisi_baked.tscn",
	"res://scenes/harita_baked.tscn",
]

var _spawned: Array[Node] = []


func _track(node: Node) -> Node:
	_spawned.append(node)
	return node


func _cleanup() -> void:
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()


func _door_image(layer: TileMapLayer, size: Vector2) -> Image:
	var cells: Array[Vector2i] = layer.get_used_cells()
	var lo: Vector2i = cells[0]
	for c: Vector2i in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
	var img := Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	for c: Vector2i in cells:
		var src := layer.tile_set.get_source(layer.get_cell_source_id(c)) as TileSetAtlasSource
		var sheet: Image = src.texture.get_image()
		sheet.convert(Image.FORMAT_RGBA8)
		var reg: Rect2i = src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
		img.blit_rect(sheet, reg, (c - lo) * 16)
	return img


func test_every_house_door_has_a_matching_open_strip() -> void:
	for path: String in MAPS:
		var harita: Node = (load(path) as PackedScene).instantiate()
		add_child(harita)
		_track(harita)
		var layer := harita.get_node_or_null("ev/ev kapı") as TileMapLayer
		assert(layer != null, "%s: ev kapı katmanı yok" % path)
		var info: Dictionary = HouseDoorAnimScript.strip_for(layer)
		assert(not info.is_empty(), "%s: kapının açılma şeridi bulunamadı" % path)
		var size: Vector2 = info["size"]
		var strip: Image = (info["texture"] as Texture2D).get_image()
		strip.convert(Image.FORMAT_RGBA8)
		var closed: Image = strip.get_region(Rect2i(0, 0, int(size.x), int(size.y)))
		var door: Image = _door_image(layer, size)
		assert(closed.get_data() == door.get_data(), "%s: şeridin kapalı karesi haritadaki kapıyla aynı değil" % path)
		var open_frame: Image = strip.get_region(Rect2i(int(size.x) * (HouseDoorAnimScript.FRAMES - 1), 0, int(size.x), int(size.y)))
		assert(open_frame.get_data() != door.get_data(), "%s: açık kare kapalıyla aynı" % path)
		_cleanup()


func test_enter_opens_the_door_waits_then_goes_inside() -> void:
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	var player: Node = _track(PlayerScene.instantiate())
	add_child(player)
	var harita: Node2D = (load(MAPS[0]) as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	_track(harita)
	var house: Node2D = _track(HouseInteriorScript.new())
	house.name = "HouseInterior"
	add_child(house)
	house._do_exit_house()
	var door: Node2D = house._door_anim()
	assert(door != null, "kapı animasyonu kurulmadı")
	assert(not door.visible, "kapalı kapı üst katmanı görünmemeli")
	house._enter_house()
	await get_tree().create_timer(0.1).timeout
	assert(not bool(player.get("is_indoors")), "kapı açılmadan içeri girilmemeli")
	assert(door.visible and int(door.get("frame")) > 0, "girişte kapı açılmaya başlamalı")
	assert(str(door.get("last_sfx")) == "open", "girişte açılış sesi çalmalı")
	assert(bool(player.get("_menu_input_locked")), "kapı açılırken oyuncu durmalı")
	await get_tree().create_timer(door.open_duration() + HouseInteriorScript.DOOR_ENTER_WAIT + HouseInteriorScript.FADE_DURATION + 0.05).timeout
	assert(bool(player.get("is_indoors")), "kapı açıldıktan sonra içeri girilmeli")
	assert(not bool(player.get("_menu_input_locked")), "girişten sonra oyuncu kilidi kalkmalı")
	await get_tree().create_timer(HouseInteriorScript.DOOR_ENTER_STAY + door.open_duration() + 0.2).timeout
	assert(door.is_closed() and not door.visible, "girişten sonra kapı kapanmalı")
	assert(str(door.get("last_sfx")) == "close", "kapı kapanırken kapanış sesi çalmalı")
	house._exit_house()
	await get_tree().create_timer(HouseInteriorScript.FADE_DURATION + 0.05).timeout
	assert(not bool(player.get("is_indoors")), "çıkış sahnesi dışarı almalı")
	assert(door.visible and int(door.get("frame")) == HouseDoorAnimScript.FRAMES - 1, "çıkışta kapı açık görünmeli")
	assert(str(door.get("last_sfx")) == "open", "çıkışta açılış sesi çalmalı")
	await get_tree().create_timer(HouseInteriorScript.FADE_DURATION + HouseInteriorScript.DOOR_EXIT_STAY * 2.0 + door.open_duration() + 0.3).timeout
	assert(door.is_closed(), "çıktıktan sonra kapı arkadan kapanmalı")
	_cleanup()
