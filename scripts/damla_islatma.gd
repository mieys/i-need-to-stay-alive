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
	timer -= delta * PetCatalog.cd_rate(pet.owner_body)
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
	throw(pet, targets, true)
	return false


func remote(code: int, pos: Vector2, val: float) -> void:
	if code != ACT_SPLASH:
		return
	_hop = HOP_TIME
	var targets: Array = pick_targets(pet.get_tree(), pos)
	throw(pet, targets.slice(0, maxi(1, int(val))), false)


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
	var out: Array = []
	for e in EnemyQueryScript.candidates(tree, center, PetCatalog.DAMLA_RADIUS + 40.0):
		if wettable(e) and (e as Node2D).global_position.distance_to(center) <= PetCatalog.DAMLA_RADIUS:
			out.append(e)
	return out


static func throw(p: Node2D, targets: Array, apply: bool) -> void:
	var tree: SceneTree = p.get_tree()
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		if apply:
			for e: Node2D in targets:
				_wet(e)
		return
	var v := Volley.new()
	v.from = p.global_position + Vector2(0.0, -6.0)
	if apply:
		v.on_land = _wet
	for e: Node2D in targets:
		v.targets.append(weakref(e))
		v.ends.append(e.global_position)
	v.drop_tex = _texture("drop", DROP_ART)
	v.splash_tex = _texture("splash", SPLASH_ART)
	v.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.z_index = 5
	v.add_to_group("damla_su")
	root.add_child(v)


class Volley extends Node2D:
	var from: Vector2
	var on_land := Callable()
	var targets: Array[WeakRef] = []
	var ends := PackedVector2Array()
	var drop_tex: Texture2D
	var splash_tex: Texture2D
	var age: float = 0.0
	var landed: bool = false

	func _process(delta: float) -> void:
		age += delta
		if not landed:
			for i in targets.size():
				var t: Object = targets[i].get_ref()
				if t != null:
					ends[i] = (t as Node2D).global_position
			if age >= FLIGHT:
				landed = true
				if on_land.is_valid():
					for r: WeakRef in targets:
						on_land.call(r.get_ref() as Node2D)
		if age >= FLIGHT + SPLASH_LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = splash_tex if landed else drop_tex
		var size: Vector2 = tex.get_size() * EntityScale.SIZE
		var alpha: float = clampf(1.0 - (age - FLIGHT) / SPLASH_LIFE, 0.0, 1.0) if landed else 1.0
		var u: float = clampf(age / FLIGHT, 0.0, 1.0)
		for end: Vector2 in ends:
			var at: Vector2 = end if landed else from.lerp(end, u) + Vector2(0.0, -sin(u * PI) * ARC)
			draw_texture_rect(tex, Rect2(to_local(at) - size * 0.5, size), false, Color(1, 1, 1, alpha))


static func _wet(e: Node2D) -> void:
	if wettable(e):
		e.apply_slow(PetCatalog.DAMLA_SLOW, PetCatalog.DAMLA_SLOW_TIME)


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
