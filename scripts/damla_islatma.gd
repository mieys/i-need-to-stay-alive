extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")

const SRC := "s:evcil_damla"
const ACT_SPLASH := 8
const HOP_TIME := 0.35
const HOP_HEIGHT := 6.0
const FLIGHT := 0.32
const ARC := 14.0
const SPLASH_LIFE := 0.25
const STILL_WET := 2.0
const DROP_ART := [
	"..O..",
	".OLO.",
	"OLBBO",
	"OBBBO",
	".OOO.",
]
const SPLASH_ART := [
	"L...L...L",
	".B..B..B.",
	"..BBBBB..",
]
const COLS := {"O": Color8(0x2a, 0x5c, 0x9a), "B": Color8(0x4a, 0xa0, 0xe0), "L": Color8(0xbf, 0xe6, 0xff)}

static var _tex: Dictionary = {}

var pet: Node2D = null
var timer: float = PetCatalog.DAMLA_SPLASH_EVERY * 0.5
var _hop: float = 0.0


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_animate(delta)
	if pet.is_puppet or not _active():
		return false
	timer -= delta
	if timer > 0.0:
		return false
	var targets: Array = pick_targets(pet.get_tree(), pet.owner_body.global_position)
	if targets.is_empty():
		timer = 0.5
		return false
	timer = PetCatalog.DAMLA_SPLASH_EVERY
	_hop = HOP_TIME
	pet.send_act(ACT_SPLASH, pet.owner_body.global_position, float(targets.size()))
	BalanceLogScript.on_util(SRC, "slow", float(targets.size()))
	for e: Node2D in targets:
		throw(pet, e, true)
	return false


func remote(code: int, pos: Vector2, val: float) -> void:
	if code != ACT_SPLASH:
		return
	_hop = HOP_TIME
	var targets: Array = pick_targets(pet.get_tree(), pos)
	for i in mini(targets.size(), maxi(1, int(val))):
		throw(pet, targets[i], false)


func _animate(delta: float) -> void:
	if _hop <= 0.0:
		return
	_hop = maxf(0.0, _hop - delta)
	pet.lift = sin((1.0 - _hop / HOP_TIME) * PI) * HOP_HEIGHT


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))


static func wettable(e: Variant) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	var n: Node2D = e as Node2D
	return n != null and n.is_inside_tree() and n.get("is_dead") != true and n.get("is_boss") != true \
			and n.get("is_ability_invisible") != true and n.has_method("apply_slow")


static func pick_targets(tree: SceneTree, center: Vector2) -> Array:
	if tree == null:
		return []
	var dry: Array = []
	var wet: Array = []
	for e in EnemyQueryScript.candidates(tree, center, PetCatalog.DAMLA_RADIUS + 40.0):
		if not wettable(e):
			continue
		var n: Node2D = e as Node2D
		var d: float = n.global_position.distance_to(center)
		if d > PetCatalog.DAMLA_RADIUS:
			continue
		var st: Variant = n.get("_slow_timer")
		if st != null and float(st) > STILL_WET:
			wet.append([d, n])
		else:
			dry.append([d, n])
	var by_d := func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0])
	dry.sort_custom(by_d)
	wet.sort_custom(by_d)
	var out: Array = []
	for row: Array in dry + wet:
		if out.size() >= PetCatalog.DAMLA_TARGETS:
			break
		out.append(row[1])
	return out


static func throw(p: Node2D, e: Node2D, apply: bool) -> void:
	var tree: SceneTree = p.get_tree()
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		if apply:
			_wet(e)
		return
	var from: Vector2 = p.global_position + Vector2(0.0, -6.0)
	var s := _sprite("drop", DROP_ART)
	root.add_child(s)
	s.global_position = from
	var tw: Tween = s.create_tween()
	tw.tween_method(func(u: float) -> void:
		var to: Vector2 = e.global_position if is_instance_valid(e) else from
		s.global_position = from.lerp(to, u) + Vector2(0.0, -sin(u * PI) * ARC)
	, 0.0, 1.0, FLIGHT)
	tw.tween_callback(func() -> void:
		if apply:
			_wet(e)
		_splash(root, s.global_position)
		s.queue_free()
	)


static func _wet(e: Node2D) -> void:
	if wettable(e):
		e.apply_slow(PetCatalog.DAMLA_SLOW, PetCatalog.DAMLA_SLOW_TIME)


static func _splash(root: Node, at: Vector2) -> void:
	if root == null or not is_instance_valid(root):
		return
	var s := _sprite("splash", SPLASH_ART)
	root.add_child(s)
	s.global_position = at
	var tw: Tween = s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, SPLASH_LIFE)
	tw.tween_callback(s.queue_free)


static func _sprite(key: String, art: Array) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture(key, art)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * EntityScale.SIZE
	s.z_index = 5
	s.add_to_group("damla_su")
	return s


static func _texture(key: String, art: Array) -> Texture2D:
	if _tex.has(key):
		return _tex[key]
	var w: int = (art[0] as String).length()
	var img := Image.create(w, art.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in art.size():
		var row: String = art[y]
		for x in row.length():
			if COLS.has(row[x]):
				img.set_pixel(x, y, COLS[row[x]])
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t
