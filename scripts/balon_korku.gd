extends RefCounted


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const FACES := [
	preload("res://assets/pets/balon/balon_frames.tres"),
	preload("res://assets/pets/balon/balon_frames_endise.tres"),
	preload("res://assets/pets/balon/balon_frames_korku.tres"),
]

const SRC := "s:evcil_balon"
const ACT_POP := 9
const ACT_INFLATE := 10
const SHAKE_RATE := 18.0
const INFLATE_TIME := 0.5
const HEAD := Vector2(0.0, -14.0)
const PIECES := 10
const PIECE_LIFE := 0.35
const RING_LIFE := 0.22
const RING_ART := [
	"...WWWWW...",
	"..W.....W..",
	".W.......W.",
	"W.........W",
	"W.........W",
	"W.........W",
	"W.........W",
	"W.........W",
	".W.......W.",
	"..W.....W..",
	"...WWWWW...",
]
const COLS := {"W": Color8(0xf8, 0xf4, 0xe8), "O": Color8(0xf1, 0xba, 0x37), "D": Color8(0xe6, 0x6f, 0x14), "K": Color8(0x14, 0x14, 0x14)}

static var _tex: Dictionary = {}

var pet: Node2D = null
var level: int = 0
var popped: bool = false
var cooldown: float = 0.0
var pops: int = 0
var _t: float = 0.0
var _grow: float = 0.0


func _init(p: Node2D) -> void:
	pet = p


static func face_level(hp_ratio: float) -> int:
	if hp_ratio < PetCatalog.BALON_SCARED_AT:
		return 2
	if hp_ratio < PetCatalog.BALON_WORRY_AT:
		return 1
	return 0


func drive(delta: float) -> bool:
	_t += delta
	var ratio: float = _hp_ratio()
	_set_level(face_level(ratio))
	pet.jitter = roundf(sin(_t * SHAKE_RATE)) if level == 2 and not popped else 0.0
	_animate_grow(delta)
	if popped:
		cooldown -= delta * PetCatalog.cd_rate(pet.owner_body)
		if pet.is_puppet:
			if cooldown < -5.0:
				_inflate()
		elif cooldown <= 0.0:
			_inflate()
			pet.send_act(ACT_INFLATE, pet.global_position, 0.0)
		return false
	if not pet.is_puppet and ratio < PetCatalog.BALON_POP_AT and _alive():
		_pop(true)
	return false


func remote(code: int, _pos: Vector2, _val: float) -> void:
	match code:
		ACT_POP:
			if not popped:
				_pop(false)
		ACT_INFLATE:
			if popped:
				_inflate()


func _pop(apply: bool) -> void:
	popped = true
	cooldown = PetCatalog.BALON_COOLDOWN
	pet.jitter = 0.0
	var at: Vector2 = pet.global_position + HEAD
	burst(pet.get_tree(), at)
	pet.visible = false
	if not apply:
		return
	pops += 1
	pet.send_act(ACT_POP, at, 0.0)
	var hit: int = blast(pet.get_tree(), pet.owner_body.global_position)
	BalanceLogScript.on_util(SRC, "stun", float(hit))


func _inflate() -> void:
	popped = false
	cooldown = 0.0
	pet.visible = true
	_grow = INFLATE_TIME
	_animate_grow(0.0)


func _animate_grow(delta: float) -> void:
	var spr: Node2D = pet.get("_sprite") as Node2D
	if spr == null:
		return
	if _grow <= 0.0:
		spr.scale = Vector2.ONE
		return
	_grow = maxf(0.0, _grow - delta)
	var u: float = 1.0 - _grow / INFLATE_TIME
	spr.scale = Vector2.ONE * lerpf(0.3, 1.0, u)


func _set_level(l: int) -> void:
	if l == level:
		return
	level = l
	pet.call("set_frames", FACES[l])


func _hp_ratio() -> float:
	var o: Node2D = pet.owner_body
	var h: Variant = o.get("health")
	var m: Variant = o.get("max_health")
	if h == null or m == null or float(m) <= 0.0:
		return 1.0
	return clampf(float(h) / float(m), 0.0, 1.0)


func _alive() -> bool:
	var o: Node2D = pet.owner_body
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	return not (o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"))


static func blast(tree: SceneTree, center: Vector2) -> int:
	if tree == null:
		return 0
	var hit: int = 0
	for e in EnemyQueryScript.candidates(tree, center, PetCatalog.BALON_POP_RADIUS + 40.0):
		if e == null or not is_instance_valid(e):
			continue
		var n: Node2D = e as Node2D
		if n == null or n.get("is_dead") == true or n.get("is_boss") == true or not n.is_inside_tree():
			continue
		var d: Vector2 = n.global_position - center
		if d.length() > PetCatalog.BALON_POP_RADIUS:
			continue
		var dir: Vector2 = d.normalized() if d.length() > 0.5 else Vector2.from_angle(randf() * TAU)
		if n.has_method("apply_knockback_distance"):
			n.apply_knockback_distance(dir, PetCatalog.BALON_POP_PUSH)
		if n.has_method("apply_stun"):
			n.apply_stun(PetCatalog.BALON_POP_STUN)
		hit += 1
	return hit


static func burst(tree: SceneTree, at: Vector2) -> void:
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return
	var ring := _sprite("ring", RING_ART)
	root.add_child(ring)
	ring.global_position = at
	var base: Vector2 = ring.scale
	var rt: Tween = ring.create_tween().set_parallel(true)
	rt.tween_property(ring, "scale", base * 2.2, RING_LIFE)
	rt.tween_property(ring, "modulate:a", 0.0, RING_LIFE)
	rt.chain().tween_callback(ring.queue_free)
	for i in PIECES:
		var key: String = ["O", "O", "D", "K"][i % 4]
		var pc := _sprite("p" + key, [key + key, key + key])
		root.add_child(pc)
		pc.global_position = at
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(PIECES) + randf_range(-0.25, 0.25))
		var pt: Tween = pc.create_tween().set_parallel(true)
		pt.tween_property(pc, "global_position", at + dir * randf_range(10.0, 18.0), PIECE_LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		pt.tween_property(pc, "modulate:a", 0.0, PIECE_LIFE).set_delay(PIECE_LIFE * 0.4)
		pt.chain().tween_callback(pc.queue_free)


static func _sprite(key: String, art: Array) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture(key, art)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * EntityScale.SIZE
	s.z_index = 6
	s.add_to_group("balon_patlama")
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
