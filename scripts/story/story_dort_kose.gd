extends Node


const FearEmoteScript := preload("res://scripts/fear_emote.gd")
const SEA_LOOP: AudioStream = preload("res://assets/audio/hikaye/deniz_loop.ogg")
const HEARTH_LOOP: AudioStream = preload("res://assets/audio/ocak_atesi_loop.ogg")
const MUSIC: AudioStream = preload("res://assets/audio/menu_music_for_originz.mp3")
const DOOR_SFX: AudioStream = preload("res://assets/audio/ev_kapi/kapi_acilis.ogg")
const DOOR_CLOSE_SFX: AudioStream = preload("res://assets/audio/ev_kapi/kapi_kapanis.ogg")
const THUNDER_FAR: Array[AudioStream] = [preload("res://assets/audio/storm/thunder_distant_1.wav"), preload("res://assets/audio/storm/thunder_distant_2.wav")]
## Yakın gök gürültüsü (2026-12-24'te silindi): dosya yoksa sessiz, aynı adla yenisi gelince çalar.
const THUNDER_NEAR: Array[String] = ["res://assets/audio/storm/thunder_strike_1.wav", "res://assets/audio/storm/thunder_strike_2.wav",
		"res://assets/audio/storm/thunder_strike_3.wav"]
const STRIKE: PackedScene = preload("res://scenes/fx_storm_strike.tscn")
const GROWL: AudioStream = preload("res://assets/audio/underground/growl_1.wav")
const RUMBLE: AudioStream = preload("res://assets/audio/underground/rumble_1.wav")
const GRANNY_FRAMES: SpriteFrames = preload("res://assets/npc/babaanne/babaanne_frames.tres")
const BABY_FRAMES: SpriteFrames = preload("res://assets/npc/bebek/bebek_frames.tres")
const LARDER: Texture2D = preload("res://harita/Ev içi/Avci_esyalari.png")
const PLATES: Texture2D = preload("res://harita/Ev içi/House_interior.png")
const STOOLS: Texture2D = preload("res://harita/Ev içi/Taverna_esyalari.png")
const TREES: Texture2D = preload("res://harita/Ada ağaç ve çalı.png")

const CAPTAIN_ID := 9
const SCENES: Array[StringName] = [&"sea", &"harbour", &"shore", &"home", &"reunion", &"supper", &"spring", &"autumn", &"hearth", &"dawn"]
const ENDING := {"clock": 548.0, "sky": Vector3(1.0, 0.8, 0.85), "wind": PI + 0.2}
const SEA_AT := Vector2(0.0, -4000.0)
const SEA_SAMPLE := Rect2i(128, 26, 22, 9)
const WALK := 50.0
const SHIP_DOCK := Vector2(2102.0, 498.0)
const DOCK_END := Vector2(1966.0, 514.0)
const DOCK_FOOT := Vector2(1888.0, 519.0)
const TREE_LAYER := "Shader Eklenecek/Ağaç 0"
const TREE_CELLS := Rect2i(92, 46, 5, 6)
const TREE_BASE := Vector2(1512.0, 826.0)
const YARD := Vector2(1330.0, 782.0)
static var SHORE_SPOTS: PackedVector2Array = PackedVector2Array([Vector2(1706, 512), Vector2(1736, 500), Vector2(1732, 532), Vector2(1682, 496),
		Vector2(1684, 536), Vector2(1762, 512), Vector2(1660, 516), Vector2(1708, 552)])
static var ROOM_SPOTS: PackedVector2Array = PackedVector2Array([Vector2(384, 232), Vector2(410, 238), Vector2(396, 254), Vector2(428, 226),
		Vector2(372, 252), Vector2(436, 248), Vector2(416, 260), Vector2(448, 234)])
const DOOR_HOLE := Rect2(-6.0, -27.0, 17.0, 28.0)
const DOOR_X := 3.0
const ROOM_DOOR := Vector2(392.0, 312.0)
const ROOM_EDGE := 285.0
const TABLE_EDGE := 202.0
const GRANNY_SEAT := Vector2(306.0, 200.0)
static var TABLE_SEATS: Array[Array] = [[Vector2(324, 200), "down"], [Vector2(288, 200), "down"], [Vector2(342, 214), "left"], [Vector2(270, 214), "right"],
		[Vector2(306, 224), "up"], [Vector2(288, 224), "up"], [Vector2(324, 224), "up"], [SOFA_LEFT, "right"]]
const STOOL := Rect2(34, 97, 13, 13)
const SOUP := Rect2(307, 68, 10, 9)
const CHIPS := Rect2(321, 66, 13, 11)
const JUG := Rect2(289, 191, 14, 17)
const CUP := Rect2(261, 69, 5, 6)
const ROAST := Rect2(275, 204, 9, 21)
const PLATE := Rect2(227, 132, 10, 9)
const FOOD_Z := 4
const DINER_Z := 6
static var FOOD: Array[Array] = [[SOUP, Vector2(289, 212)], [SOUP, Vector2(306, 211)], [CUP, Vector2(296, 217)], [CUP, Vector2(315, 209)], [JUG, Vector2(282, 219)]]
static var RUG_SEATS: Array[Array] = [[SOFA_LEFT, "right"], [Vector2(374, 184), "right"], [Vector2(384, 152), "right"], [Vector2(400, 203), "up"],
		[Vector2(354, 194), "right"], [Vector2(420, 206), "up"], [Vector2(380, 210), "up"], [Vector2(440, 202), "left"]]
const SOFA_LEFT := Vector2(353.0, 155.0)
const SOFA_RIGHT := Vector2(432.0, 155.0)
const FROM_SHORE := Vector2(40.0, 0.0)
static var ALARM_SPOTS: PackedVector2Array = PackedVector2Array([Vector2(38.0, 26.0), Vector2(-26.0, 28.0), Vector2(5.0, 46.0)])
static var SHORE_BIRDS: PackedVector2Array = PackedVector2Array([Vector2(1618, 502), Vector2(1634, 516), Vector2(1650, 500), Vector2(1666, 511), Vector2(1626, 527), Vector2(1652, 526)])
static var DOCK_GULLS: PackedVector2Array = PackedVector2Array([Vector2(1862, 512), Vector2(1880, 527), Vector2(1924, 521), Vector2(1972, 527)])
static var DOCK_CROWS: PackedVector2Array = PackedVector2Array([Vector2(1856, 514), Vector2(1870, 530), Vector2(1888, 516), Vector2(1926, 517), Vector2(1946, 531), Vector2(1970, 521)])
const FOOT_DROP := 2.0
const MARCH_REACH := 1200.0
static var BLOCKS: Array[Rect2] = [Rect2(1900, 532, 84, 74), Rect2(1894, 472, 96, 38), Rect2(1768, 490, 70, 78)]

static var only: PackedStringArray = PackedStringArray()

var d: StoryDirector = null
var kids: Array[StoryActor] = []
var captain: StoryActor = null
var captain_is_player: bool = false
var granny: StoryActor = null
var baby: StoryActor = null
var ship: StoryShip = null
var _pieces: Array[Node] = []


func play(director: StoryDirector) -> void:
	d = director
	_cast()
	for s: StringName in SCENES:
		if only.is_empty() or only.has(String(s)):
			await call(s)


func _cast() -> void:
	for c: Dictionary in d.cast:
		var a: StoryActor = StoryActor.from_character(int(c["id"]))
		kids.append(a)
		if int(c["id"]) == CAPTAIN_ID and captain == null:
			captain = a
			captain_is_player = true
	if captain == null:
		captain = StoryActor.from_character(CAPTAIN_ID)
	granny = StoryActor.from_frames("StoryGranny", GRANNY_FRAMES, Vector2(15.25, 6.25))
	baby = StoryActor.from_frames("StoryBaby", BABY_FRAMES, Vector2(11.0, 4.5))
	baby.sprite.offset = NpcActor.SPRITE_OFFSET - Vector2(0.0, BebekNpc.FEET_ART_GAP)
	ship = StoryShip.new()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Variant in kids + [captain, granny, baby, ship]:
			if is_instance_valid(n) and (n as Node).get_parent() == null:
				(n as Node).free()


func solo() -> bool:
	return kids.size() <= 1


func passengers() -> Array[StoryActor]:
	var out: Array[StoryActor] = []
	for k: StoryActor in kids:
		if k != captain:
			out.append(k)
	return out


func speaker(i: int) -> StoryActor:
	var p: Array[StoryActor] = passengers()
	if p.is_empty():
		return captain
	return p[posmod(i, p.size())]


func line(one: String, many: String) -> String:
	return one if solo() else many


func _piece(tex: Texture2D, region: Rect2, base: Vector2, parent: Node2D = null, z: int = 1) -> Sprite2D:
	var s: Sprite2D = d.prop(tex, region, base, parent, z)
	_pieces.append(s)
	return s


func _stool(seat: Vector2) -> void:
	_piece(STOOLS, STOOL, seat + Vector2(0.0, 10.0), d.room, 0)


func _clear_stage() -> void:
	for n: Node in _pieces:
		if is_instance_valid(n):
			n.queue_free()
	_pieces.clear()
	d.clear_puppets()
	for a: Variant in kids + [captain, granny, baby, ship]:
		var n: Node2D = a
		if is_instance_valid(n) and n.get_parent() != null:
			if n is StoryActor:
				(n as StoryActor).hush()
				(n as StoryActor).stop_walking()
				(n as StoryActor).untuck()
			n.get_parent().remove_child(n)


func _man_the_ship(at: Vector2) -> void:
	_clear_stage()
	d.stage.add_child(ship)
	ship.position = at
	ship.board(captain, StoryShip.HELM)
	captain.rest("left")
	var p: Array[StoryActor] = passengers()
	for i in p.size():
		ship.board(p[i], StoryShip.spot(i, p.size()))
		p[i].rest("left")


func sea() -> void:
	var water := StorySea.new()
	d.main.add_child(water)
	d.main.move_child(water, d.stage.get_index())
	water.position = SEA_AT
	water.build(d.main.get_node("Harita"), SEA_SAMPLE, 132, 44, Vector2(1.0, 0.1))
	d.clock = 566.0
	d.clock_speed = 0.9
	d.loop("sea", SEA_LOOP, -9.0, 3.0)
	d.loop("music", MUSIC, -20.0, 5.0, true)
	var base: Vector2 = SEA_AT + Vector2(1300.0, 340.0)
	var eye: Vector2 = base + Vector2(0.0, -40.0)
	_man_the_ship(base + Vector2(396.0, 0.0))
	d.cut(eye, 270.0)
	d.caption("Yıllar önce...", 3.4, true)
	await d.wait(3.2)
	var move: Tween = ship.create_tween()
	move.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	move.tween_property(ship, "position:x", ship.position.x - 1000.0, 1000.0 / 38.0)
	d.birds.flock(StoryBirds.GULL, base + Vector2(236.0, -102.0), 5, Vector2(-45.0, -0.6), Vector2(27.0, 11.0))
	await d.fade_in(2.4)
	await d.wait(6.4)
	d.follow(ship, eye - ship.position)
	var who: StoryActor = speaker(0)
	if who != captain:
		who.look("right")
		await d.wait(0.5)
		await d.say(who, "Ada daha uzak mı, kaptan?", 2.8)
		await d.wait(0.3)
		who.look("left")
	await d.say(captain, "Kuşlar karaya dönüyor. Az kaldı!", 3.4)
	for a: StoryActor in passengers():
		a.look("left")
	await d.wait(1.6)
	await d.fade_out(1.0)
	move.kill()
	water.queue_free()


func harbour() -> void:
	d.clock = 14.0
	d.clock_speed = 0.15
	d.loop("sea", SEA_LOOP, -13.0, 2.0)
	d.loop("music", MUSIC, -20.0, 2.0, true)
	_man_the_ship(Vector2(2448.0, 490.0))
	d.birds.settle([StoryBirds.GULL], DOCK_GULLS)
	d.cut(Vector2(2210.0, 456.0), 360.0)
	var move: Tween = ship.create_tween()
	move.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	move.tween_property(ship, "position", SHIP_DOCK, 12.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	d.pan(Vector2(2006.0, 482.0), 12.0)
	await d.fade_in(1.6)
	await d.wait(1.5)
	captain.look("left")
	await d.say(captain, "Kara göründü!", 2.6)
	for a: StoryActor in passengers():
		a.nod(5.0, 0.3)
		await d.wait(0.18)
	await d.wait(6.1)
	d.birds.startle(Vector2(-46.0, -30.0))
	var order: Array[StoryActor] = kids.duplicate()
	for i in order.size():
		var a: StoryActor = order[i]
		a.stroll(PackedVector2Array([StoryShip.BOW]), 64.0)
		await d.wait_walk([a], 4.0)
		ship.leave(a, d.stage)
		a.jump_to(DOCK_END, 13.0, 0.55)
		await d.wait(0.65)
		var goal: Vector2 = DOCK_FOOT + Vector2(-minf(15.6, 44.0 / maxf(1.0, float(order.size() - 1))) * float(order.size() - 1 - i), 8.0 * float((i % 3) - 1))
		a.stroll(PackedVector2Array([goal]), WALK)
		await d.wait(0.35)
	if not captain_is_player:
		captain.look("left")
		await d.say(captain, line("Yolun açık olsun, dostum!", "Yolunuz açık olsun, dostlar!"), 2.8)
		var last: StoryActor = order[order.size() - 1]
		await d.wait_walk([last], 4.0)
		last.look("right")
		last.nod(4.0, 0.28)
		await d.wait(1.5)
	await d.wait_walk(kids, 4.0)


func shore() -> void:
	d.clock = 42.0
	d.clock_speed = 0.15
	d.loop("sea", SEA_LOOP, -20.0, 2.0)
	d.loop("music", MUSIC, -18.0, 2.0, true)
	await d.dissolve(func() -> void:
		_man_ship_only()
		d.birds.settle([StoryBirds.SPARROW, StoryBirds.SPARROW, StoryBirds.ROBIN], SHORE_BIRDS)
		for i in kids.size():
			d.put(kids[i], SHORE_SPOTS[i] + Vector2(40.0, 0.0), "left")
			kids[i].stroll(PackedVector2Array([SHORE_SPOTS[i]]), WALK * 0.8)
		d.cut(Vector2(1776.0, 500.0), 270.0)
		d.pan(Vector2(1738.0, 498.0), 9.0), 1.3)
	await d.wait_walk(kids, 5.0)
	await d.wait(0.5)
	d.birds.startle(Vector2(50.0, -34.0))
	for i in kids.size():
		kids[i].look(["up", "left", "down", "right"][i % 4])
		await d.wait(0.25)
	await d.wait(1.5)
	for i in kids.size():
		kids[i].look(["left", "up", "right", "left"][i % 4])
	await d.wait(1.3)
	var who: StoryActor = speaker(1)
	who.look("down")
	await d.wait(0.7)
	await d.say(who, "Burası yeni bir başlangıç için güzel olacak.", 4.2)
	await d.wait(0.5)
	if solo():
		who.look("left")
		await d.say(who, "Büyükanne beni bekliyordur.", 2.8)
	else:
		for a: StoryActor in kids:
			if a != who:
				a.face_point(who.feet())
				a.nod()
		await d.wait(1.5)
		await d.say(speaker(0), "Hadi, büyükanne bizi bekliyordur!", 2.8)
	for i in kids.size():
		kids[i].stroll(PackedVector2Array([kids[i].feet() + Vector2(-190.0, 12.0)]), WALK)
		await d.wait(0.22)
	await d.wait(1.5)


func _man_ship_only() -> void:
	_clear_stage()
	d.stage.add_child(ship)
	ship.position = SHIP_DOCK
	if not captain_is_player:
		ship.board(captain, StoryShip.HELM)
		captain.rest("left")


func home() -> void:
	d.clock = 350.0
	d.clock_speed = 0.7
	d.stop_loop("sea", 2.0)
	d.loop("music", MUSIC, -17.0, 2.0, true)
	var door: Vector2 = d.house.call("exterior_door_pos")
	await d.dissolve(func() -> void:
		_clear_stage()
		for i in kids.size():
			d.put(kids[i], door + Vector2(196.0 + 27.0 * float(i), 46.0 + 9.0 * float(i % 2)), "left")
			kids[i].stroll(PackedVector2Array([door + Vector2(52.0 + 24.0 * float(i), 34.0 + 8.0 * float(i % 2))]), WALK * 0.86)
		d.cut(door + Vector2(92.0, -4.0), 270.0)
		d.pan(door + Vector2(34.0, -10.0), 6.5), 1.5)
	await d.wait_walk(kids, 8.0)
	await d.wait(0.3)
	for a: StoryActor in kids:
		a.look("up")
	await d.wait(1.5)
	var anim: Node = d.house.call("_door_anim")
	kids[0].stroll(PackedVector2Array([door + Vector2(DOOR_X, 17.0)]), WALK * 0.8)
	await d.wait_walk([kids[0]], 4.0)
	kids[0].look("up")
	await d.wait(0.5)
	if anim != null:
		anim.call("open", 1.6 + 1.5 * float(kids.size()), true)
	await d.wait(0.75)
	for i in kids.size():
		_step_in(kids[i], door)
		await d.wait(0.95)
	await d.wait_walk(kids, 6.0)
	await d.wait(1.1)
	await d.fade_out(0.9)


func _step_in(a: StoryActor, door: Vector2) -> void:
	a.use_doorway(Rect2(door + DOOR_HOLE.position, DOOR_HOLE.size))
	var path := PackedVector2Array([door + Vector2(DOOR_X, 13.0), door + Vector2(DOOR_X, -StoryActor.DOOR_DEPTH)])
	if a.feet().distance_to(path[0]) < 6.0:
		path.remove_at(0)
	a.stroll(path, WALK * 0.9)
	await d.wait_walk([a], 6.0)
	a.visible = false


func _room_at(p: Vector2, view_h: float = 270.0) -> Vector2:
	return d.room_point(p, view_h)


func _enter_room(clock: float) -> void:
	_clear_stage()
	d.clock = clock
	d.clock_speed = 0.2
	d.loop("hearth", HEARTH_LOOP, -20.0, 1.5)


func _granny_path(to: Vector2) -> PackedVector2Array:
	var g: Node = d.house.call("get_babaanne")
	if is_instance_valid(g) and g.has_method("path_between"):
		return g.call("path_between", granny.feet(), to)
	return PackedVector2Array([to])


func _stir_spot() -> Vector2:
	var g: Node = d.house.call("get_babaanne")
	var s: Dictionary = g.get("stir_spot") if is_instance_valid(g) else {}
	return s.get("feet", Vector2(95.0, 200.0))


func reunion() -> void:
	_enter_room(362.0)
	d.loop("music", MUSIC, -17.0, 2.0, true)
	var pot: Vector2 = _stir_spot()
	d.put(granny, pot, "up", d.room)
	granny.pose("water", "up", 0.8)
	d.cut(_room_at(Vector2(pot.x + 96.0, 190.0)), 270.0, true)
	await d.fade_in(1.3)
	await d.wait(1.8)
	d.sound(DOOR_SFX, -8.0)
	d.pan(_room_at(Vector2(292.0, 196.0)), 3.2)
	for i in kids.size():
		var a: StoryActor = kids[i]
		d.put(a, ROOM_DOOR, "up", d.room)
		a.rise_from(d.room.to_global(Vector2(0.0, ROOM_EDGE)).y, ROOM_EDGE - 3.0)
		a.stroll(PackedVector2Array([Vector2(392.0, 264.0), ROOM_SPOTS[i]]), WALK * 0.9)
		await d.wait(0.9)
		if i == 0:
			granny.rest("up")
	await d.wait(0.5)
	d.sound(DOOR_CLOSE_SFX, -10.0)
	FearEmoteScript.show_on(granny, FearEmoteScript.KIND_ALERT, 1.1)
	await d.wait(0.5)
	granny.look("right")
	await d.wait_walk(kids, 5.0)
	for a: StoryActor in kids:
		a.look("left")
	await d.wait(1.1)
	var meet: Vector2 = Vector2(352.0, 238.0)
	granny.stroll(_granny_path(meet), 58.0)
	await d.wait_walk([granny], 9.0)
	granny.look("right")
	d.cut(_room_at(Vector2(350.0, 214.0), 216.0), 216.0, true)
	d.pan(_room_at(Vector2(366.0, 212.0), 216.0), 12.0)
	await d.wait(0.8)
	granny.heart(0.3, -6.0)
	granny.heart(0.9, 6.0)
	await d.say(granny, line("Seni çok özledim!", "Sizi çok özledim!"), 3.6)
	for i in kids.size():
		kids[i].nod(4.0, 0.28)
		kids[i].heart(0.1 * float(i))
		await d.wait(0.16)
	await d.wait(0.8)
	await d.say(speaker(0), line("Ben de seni çok özledim, büyükanne!", "Biz de seni çok özledik, büyükanne!"), 3.2)
	await d.wait(0.4)
	await d.say(granny, line("Hadi, çorba soğumadan otur.", "Hadi, çorba soğumadan oturun."), 3.0)


func _glutton() -> int:
	return 0 if solo() else 1


func _lay_table() -> void:
	for f: Array in FOOD:
		_piece(LARDER, f[0], f[1], d.room, FOOD_Z)
	var roast: Sprite2D = _piece(LARDER, ROAST, Vector2.ZERO, d.room, FOOD_Z)
	roast.offset = -(ROAST.size * 0.5).floor()
	roast.rotation = PI * 0.5
	roast.position = Vector2(314.0, 214.0)


func _take_seat(a: StoryActor, seat: Array) -> void:
	if seat[0] == SOFA_LEFT or seat[0] == SOFA_RIGHT:
		a.sink_into(seat[0], seat[1])
	else:
		a.sit_on(seat[0], seat[1])


func _seat_at_table(a: StoryActor, seat: Array, edge: float) -> void:
	d.put(a, seat[0], seat[1], d.room)
	_take_seat(a, seat)
	if seat[0] == SOFA_LEFT:
		return
	if seat[1] == "down":
		a.tuck(edge)
	else:
		a.z_index = DINER_Z


func _feast(a: StoryActor) -> void:
	var plates: int = 0
	while is_instance_valid(a) and a.current_clip().begins_with("dine") and a.get_parent() == d.room:
		if plates < 2 + a.bites / 2 and plates < 6:
			var p: Sprite2D = _piece(PLATES, PLATE, Vector2(327.0, 210.0 - 2.0 * float(plates)), d.room, FOOD_Z + 1)
			p.position.y += 0.01 * float(plates)
			plates += 1
			continue
		await d.wait(0.1)


func _table_seat(i: int) -> Array:
	var eater: int = _glutton()
	if i == eater:
		return TABLE_SEATS[0]
	return TABLE_SEATS[i + 1 if i < eater else i]


func supper() -> void:
	var eater: int = _glutton()
	for i in kids.size():
		kids[i].lay_meal(_table_seat(i)[1])
	granny.lay_meal("down")
	await d.dissolve(func() -> void:
		_enter_room(388.0)
		var edge: float = d.room.to_global(Vector2(0.0, TABLE_EDGE)).y
		_lay_table()
		for i in kids.size():
			var seat: Array = _table_seat(i)
			if seat[1] == "left" or (seat[1] == "right" and seat != TABLE_SEATS[7]):
				_stool(seat[0])
			_seat_at_table(kids[i], seat, edge)
			if i == eater:
				kids[i].dine(0.15, 0.4, 0.0)
			else:
				kids[i].dine(0.9, 1.9, 0.3 + fmod(0.65 * float(i), 1.5))
		_seat_at_table(granny, [GRANNY_SEAT, "down"], edge)
		granny.dine(1.8, 3.0, 1.2)
		d.cut(_room_at(Vector2(306.0, 196.0), 180.0), 180.0, true)
		d.pan(_room_at(Vector2(312.0, 200.0), 180.0), 8.0)
		_feast(kids[eater]), 1.4)
	await d.wait(3.4)
	if not solo():
		kids[0].heart()
	await d.wait(1.4)
	granny.heart()
	await d.wait(2.4)


func _yard(kind: int, clock: float, center: Vector2 = YARD, view_h: float = 360.0) -> void:
	_clear_stage()
	d.stop_loop("hearth", 1.0)
	d.clock = clock
	d.clock_speed = 0.3
	d.stage.z_index = 5
	d.cut(center, view_h)
	d.critters("Harita/Kelebekler", kind == StorySeason.Kind.SPRING)
	d.season.set_kind(kind, d.view_rect())


func _sapling(region: Rect2) -> void:
	var old: Node = d.main.get_node_or_null("StorySapling")
	if old != null:
		old.name = "StorySaplingOld"
		old.queue_free()
	if region.size == Vector2.ZERO:
		d.restore_tiles()
		return
	if not d.tiles_hidden():
		d.hide_tiles(TREE_LAYER, _tree_cells())
	var s := Sprite2D.new()
	s.name = "StorySapling"
	s.texture = TREES
	s.region_enabled = true
	s.region_rect = region
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(0.0, -region.size.y * 0.5)
	s.position = TREE_BASE
	s.z_index = 1
	d.main.add_child(s)
	d.season.tree_exiting.connect(s.queue_free)


func _tree_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(TREE_CELLS.position.y, TREE_CELLS.end.y):
		for x in range(TREE_CELLS.position.x, TREE_CELLS.end.x):
			out.append(Vector2i(x, y))
	return out


func spring() -> void:
	d.caption("Yıllar böyle geçti...", 5.0)
	d.loop("music", MUSIC, -15.0, 2.0, true)
	await d.dissolve(func() -> void:
		_yard(StorySeason.Kind.SPRING, 60.0)
		_sapling(Rect2(32.0, 336.0, 14.0, 14.0))
		d.put(granny, TREE_BASE + Vector2(-24.0, 4.0), "right")
		granny.pose("water", "right")
		for i in kids.size():
			d.put(kids[i], TREE_BASE + [Vector2(22.0, 5.0), Vector2(44.0, 16.0), Vector2(-48.0, 18.0), Vector2(4.0, 34.0), Vector2(-20.0, 42.0),
					Vector2(28.0, 44.0), Vector2(-74.0, 26.0), Vector2(66.0, -2.0)][i], ["left", "left", "right", "up", "up", "up", "right", "left"][i])
			if i == 0:
				kids[i].pose("pickup", "left", 0.7), 1.6)
	await d.wait(2.2)
	kids[0].rest("left")
	kids[0].heart()
	await d.wait(2.4)


func autumn() -> void:
	var spots: Array[Vector2] = [Vector2(36.0, 38.0), Vector2(60.0, 50.0), Vector2(40.0, 66.0), Vector2(-8.0, 88.0), Vector2(80.0, 40.0),
			Vector2(18.0, 92.0), Vector2(66.0, 72.0), Vector2(-40.0, 78.0)]
	var faces: Array[String] = ["left", "left", "left", "up", "left", "up", "left", "up"]
	await d.dissolve(func() -> void:
		_yard(StorySeason.Kind.AUTUMN, 250.0)
		_sapling(Rect2(64.0, 336.0, 34.0, 33.0))
		d.put(granny, YARD + Vector2(-46.0, 40.0), "right")
		d.put(baby, YARD + Vector2(54.0, 44.0), "left")
		for i in kids.size():
			d.put(kids[i], YARD + spots[i] + FROM_SHORE, "left"), 1.6)
	for i in kids.size():
		kids[i].stroll(PackedVector2Array([YARD + spots[i]]), 18.0)
	baby.stroll(PackedVector2Array([YARD + Vector2(18.0, 44.0)]), 15.0)
	await d.wait_walk([baby], 5.0)
	for i in kids.size():
		kids[i].look(faces[i])
	FearEmoteScript.show_on(granny, FearEmoteScript.KIND_ALERT, 1.2)
	await d.wait(0.9)
	await d.say(kids[0], line("Bu bebeği deniz kıyısında buldum.", "Bu bebeği deniz kıyısında bulduk."), 3.4)
	granny.heart()
	d.caption("Aileye bir minik daha katıldı.", 4.6)
	baby.stroll(PackedVector2Array([YARD + Vector2(-28.0, 43.0)]), 14.0)
	await d.wait_walk([baby], 5.0)
	baby.look("left")
	granny.nod()
	granny.heart()
	kids[0].heart(0.4)
	await d.wait(2.4)


func hearth() -> void:
	await d.dissolve(func() -> void:
		_sapling(Rect2())
		d.season.set_kind(StorySeason.Kind.NONE, Rect2())
		d.stage.z_index = 0
		_enter_room(470.0)
		d.put(granny, SOFA_RIGHT, "left", d.room)
		_take_seat(granny, [SOFA_RIGHT, "left"])
		granny.pose("sitread", "left")
		d.put(baby, Vector2(410.0, 172.0), "right", d.room)
		baby.pose("play", "right")
		for i in kids.size():
			if i > 0:
				_stool(RUG_SEATS[i][0])
			d.put(kids[i], RUG_SEATS[i][0], RUG_SEATS[i][1], d.room)
			_take_seat(kids[i], RUG_SEATS[i])
		d.cut(_room_at(Vector2(398.0, 166.0), 216.0), 216.0, true)
		d.pan(_room_at(Vector2(392.0, 156.0), 216.0), 9.0), 1.6)
	await d.wait(0.8)
	await d.say(granny, "Bir varmış, bir yokmuş...", 3.8)
	await d.wait(2.2)
	d.stop_loop("music", 3.5)
	d.stop_loop("hearth", 3.5)
	await d.fade_out(2.4)


func _thunder(power: float, near: bool, shake: float = 0.0) -> void:
	d.flash(power, shake)
	if near:
		var path: String = THUNDER_NEAR[randi() % THUNDER_NEAR.size()]
		if ResourceLoader.exists(path):
			d.sound(load(path) as AudioStream, -7.0, randf_range(0.85, 1.0))
		return
	await d.wait(randf_range(0.25, 0.5))
	d.sound(THUNDER_FAR[randi() % THUNDER_FAR.size()], -9.0, randf_range(0.85, 1.0))


func _strike(at: Vector2) -> void:
	var fx: Node2D = STRIKE.instantiate()
	fx.set("warn_time", 0.02)
	fx.set("play_sounds", false)
	d.stage.add_child(fx)
	fx.global_position = at
	fx.set("on_strike", func(_at: Vector2) -> void: (func() -> void: (fx.get("_scorch") as CanvasItem).visible = false).call_deferred())
	_thunder(0.42, true, 0.55)


func _march(from: Vector2, reach: float) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	var y: float = from.y
	for b: Rect2 in BLOCKS:
		var ground: float = y + FOOT_DROP
		if from.x <= b.position.x or ground <= b.position.y or ground >= b.end.y:
			continue
		var before: float = y
		y = (b.position.y - 2.0 if ground < b.get_center().y else b.end.y + 2.0) - FOOT_DROP
		if from.x < b.end.x + 10.0:
			out[0].y = y
		else:
			out.append(Vector2(minf(from.x, b.end.x + 54.0), before))
			out.append(Vector2(b.end.x + 10.0, y))
	out.append(Vector2(from.x - reach, y))
	return out


func _horde(ids: Array[String], origin: Vector2, tone: Color, speed: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for i in ids.size():
		var path: PackedVector2Array = _march(origin + Vector2(33.0 * float(i % 5) + randf_range(-9.0, 9.0), 15.0 * float((i * 5) % 11) - 80.0), MARCH_REACH)
		var p: Node2D = d.puppet(ids[i], path[0])
		p.modulate = Color(tone, 0.0)
		p.call("face", Vector2.LEFT)
		p.call("walk", path.slice(1), speed * randf_range(0.96, 1.04))
		out.append(p)
	return out


func dawn() -> void:
	_clear_stage()
	d.stage.z_index = 0
	d.clock = 536.0
	d.clock_speed = 0.35
	var storm: Vector3 = ENDING["sky"]
	d.weather(storm.x, storm.y, storm.z)
	d.critters("AtesBocekleri", false)
	d.critters("Harita/Kelebekler", false)
	d.wind_from(ENDING["wind"])
	d.stop_loop("music", 1.0)
	d.loop("sea", SEA_LOOP, -12.0, 2.5)
	d.birds.settle([StoryBirds.CROW], DOCK_CROWS)
	d.cut(Vector2(1990.0, 500.0), 360.0)
	d.caption("Ta ki o sabaha kadar...", 4.6)
	await d.wait(1.1)
	_thunder(0.0, false)
	await d.wait(0.6)
	await d.fade_in(2.6)
	d.pan(Vector2(1944.0, 508.0), 13.0)
	await d.wait(1.3)
	d.birds.startle(Vector2(-56.0, -36.0), 0.7)
	d.sound(GROWL, -16.0, 0.7)
	await d.wait(1.5)
	var shapes: Array[String] = ["goblin1", "slime1", "goblin2", "rat1", "goblin1", "slime1", "goblin1", "rat1", "goblin2", "goblin1", "slime1", "goblin1", "goblin2"]
	var far: Array[Node2D] = _horde(shapes, Vector2(2030.0, 505.0), Color(0.05, 0.07, 0.11), 24.0)
	_strike(Vector2(2150.0, 420.0))
	for p: Node2D in far:
		p.modulate.a = 1.0
	await d.wait(1.7)
	d.sound(RUMBLE, -12.0, 0.9)
	for p: Node2D in far:
		p.create_tween().tween_property(p, "modulate", Color.WHITE, 4.0)
	await d.wait(1.3)
	d.sound(GROWL, -11.0, 0.85)
	await _thunder(0.22, false)
	await d.wait(1.6)
	await _alarm()
	await _landing()


func _alarm() -> void:
	var door: Vector2 = d.house.call("exterior_door_pos")
	var anim: Node = d.house.call("_door_anim")
	_thunder(0.34, true, 0.3)
	d.cut(door + Vector2(26.0, -4.0), 216.0)
	d.pan(door + Vector2(40.0, 0.0), 8.0)
	var out: Array[StoryActor] = [speaker(0)]
	for k: StoryActor in kids:
		if k != out[0] and out.size() < 3:
			out.append(k)
	await d.wait(0.9)
	if anim != null:
		anim.call("open", 3.0 + float(out.size()), true)
	await d.wait(0.45)
	var hole := Rect2(door + DOOR_HOLE.position, DOOR_HOLE.size)
	for i in out.size():
		d.put(out[i], door + Vector2(DOOR_X, -StoryActor.DOOR_DEPTH), "down")
		out[i].use_doorway(hole)
		out[i].stroll(PackedVector2Array([door + Vector2(DOOR_X, 9.0), door + ALARM_SPOTS[i]]), WALK * 1.25)
		await d.wait(0.75)
	await d.wait_walk(out, 5.0)
	for a: StoryActor in out:
		a.look("right")
	await d.wait(0.5)
	_thunder(0.3, false)
	for a: StoryActor in out:
		FearEmoteScript.show_on(a, FearEmoteScript.KIND_ALERT, 1.2)
	d.sound(GROWL, -10.0, 0.75)
	await d.wait(1.6)
	await d.say(out[0], "Denizden bir şeyler geliyor!", 2.8)
	await d.wait(0.3)
	var brave: StoryActor = out[mini(1, out.size() - 1)]
	for a: StoryActor in out:
		if a != brave:
			a.face_point(brave.feet())
	await d.say(brave, line("Evi, büyükanneyi ve bebeği korumalıyım!", "Evi, büyükanneyi ve bebeği korumalıyız!"), 3.4)
	for a: StoryActor in out:
		a.look("right")
		if a != brave:
			a.nod(4.0, 0.28)
	await d.wait(0.7)


func _landing() -> void:
	_clear_stage()
	var ids: Array[String] = ["goblin2", "goblin1", "rat1", "slime1", "goblin1", "goblin2", "slime1", "goblin1", "rat1", "goblin1", "goblin2"]
	for p: Node2D in _horde(ids, Vector2(1800.0, 512.0), Color.WHITE, 40.0):
		p.modulate.a = 1.0
	_strike(Vector2(1846.0, 458.0))
	d.cut(Vector2(1752.0, 504.0), 270.0)
	d.pan(Vector2(1716.0, 506.0), 6.0)
	d.sound(RUMBLE, -9.0)
	await d.wait(1.5)
	d.sound(GROWL, -8.0, 0.95)
	await d.wait(1.4)
	_thunder(0.4, true, 0.4)
	d.sound(GROWL, -6.0, 0.7)
	d.stop_loop("sea", 1.8)
	await d.fade_out(1.5)
	await d.wait(0.6)
