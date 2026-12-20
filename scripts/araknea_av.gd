extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const BossBarArtScript := preload("res://scripts/boss_bar_art.gd")
const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")

const SRC := "s:evcil_araknea"
enum S { IDLE, CHASE, EAT, REST, POOP }
const ACT_FOLLOW := 0
const ACT_CHASE := 1
const ACT_LATCH := 2
const ACT_POOP := 3
const THINK := 0.25
const CHASE_SPEED := 175.0
const CHASE_GIVE_UP := 4.0
const REACH := 5.0
const STUN_EVERY := 0.4
const STUN_TIME := 0.6
const NOD_RATE := 16.0
const NOD_DEPTH := 1.5
const JUMP_LIMIT := 60.0
const FIND_NEAR := 40.0
const POOP_FADE := 0.6
const SEAT := 0.55
const DESCEND := 4.0
const LAND_TIME := 0.2
const POOP_DELAY := 0.35
const POOP_EMERGE := 0.4
const POOP_STAND := 1.1
const BUTT := Vector2(7.5, -8.5)
const POOP_ART := [
	".....O.....",
	"....OBO....",
	"....OBBO...",
	"...OBHBBO..",
	"...OBBBBO..",
	"..OOBBBBOO.",
	"..OBHBBBBO.",
	".OBBBBBBBBO",
	".OBHBBBBBBO",
	"OOOOOOOOOOO",
]

static var _poop_tex: Texture2D = null

var pet: Node2D = null
var state: int = S.IDLE
var target: Node2D = null
var eaten: int = 0
var _t: float = 0.0
var _think: float = 0.5
var _bite: float = 0.0
var _stun: float = 0.0
var _goal: Vector2 = Vector2.ZERO
var _last: Vector2 = Vector2.ZERO
var _face: float = 1.0
var _drop_from: float = 0.0
var _pooped: bool = false


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_t += delta
	if pet.is_puppet:
		return _drive_puppet(delta)
	match state:
		S.IDLE:
			_think -= delta
			if _think <= 0.0:
				_think = THINK
				if _active():
					var e: Node2D = _pick()
					if e != null:
						_start_chase(e)
			return false
		S.CHASE:
			if not _usable(target) or _t > CHASE_GIVE_UP or not _active() or _leashed():
				_release(false)
				return false
			if pet.walk_to(target.global_position, CHASE_SPEED, delta, REACH + _radius(target)):
				_latch()
			return true
		S.EAT:
			if _gone(target):
				_release(true)
				return false
			if not _usable(target) or not _active() or _leashed() or target.global_position.distance_to(_last) > JUMP_LIMIT:
				_release(false)
				return false
			_stick(delta)
			_stun -= delta
			if _stun <= 0.0:
				_stun = STUN_EVERY
				if pins(target) and target.has_method("apply_stun"):
					target.apply_stun(STUN_TIME)
			_bite -= delta
			while _bite <= 0.0 and _usable(target):
				_bite += PetCatalog.ARAKNEA_BITE_INTERVAL
				_chew()
			if _gone(target):
				_release(true)
				return false
			return true
		S.POOP:
			return _poop_step()
		S.REST:
			if _t >= PetCatalog.ARAKNEA_REST:
				state = S.IDLE
			return false
	return false


func _poop_step() -> bool:
	pet.hold()
	pet.face_dir("left" if _face > 0.0 else "right")
	pet.lift = _drop_from * (1.0 - clampf(_t / LAND_TIME, 0.0, 1.0))
	pet.nod = 1.0 if _t > POOP_DELAY * 0.6 and _t < POOP_DELAY + POOP_EMERGE else 0.0
	if pet.lift <= 0.0:
		pet.set_shadow(true)
	if not _pooped and _t >= POOP_DELAY:
		_pooped = true
		spawn_poop(pet.get_tree(), pet.global_position, butt_point(pet, _face))
	if _t >= POOP_STAND:
		pet.nod = 0.0
		pet.lift = 0.0
		_t = 0.0
		state = S.REST if not pet.is_puppet else S.IDLE
		return false
	return true


func remote(code: int, pos: Vector2, val: float) -> void:
	pet.set_shadow(code != ACT_LATCH and code != ACT_POOP)
	_t = 0.0
	match code:
		ACT_CHASE:
			_goal = pos
			target = _find_near(pos)
			state = S.CHASE
		ACT_LATCH:
			_goal = pos
			target = _find_near(pos)
			_last = target.global_position if target != null else pos
			state = S.EAT
		ACT_POOP:
			pet.global_position = pos
			_begin_poop(-1.0 if val < 0.0 else 1.0)
		_:
			_settle()


func _drive_puppet(delta: float) -> bool:
	match state:
		S.POOP:
			return _poop_step()
		S.CHASE:
			if _t > CHASE_GIVE_UP + 1.0:
				_settle()
				return false
			var to: Vector2 = target.global_position if _usable(target) else _goal
			pet.walk_to(to, CHASE_SPEED, delta, REACH)
			return true
		S.EAT:
			if _t > 30.0:
				_settle()
				return false
			if _usable(target) and target.global_position.distance_to(_last) < JUMP_LIMIT:
				_stick(delta)
			else:
				pet.hold()
				pet.lift = 0.0
			return true
	return false


func _start_chase(e: Node2D) -> void:
	target = e
	state = S.CHASE
	_t = 0.0
	pet.send_act(ACT_CHASE, e.global_position, 0.0)


func _latch() -> void:
	state = S.EAT
	_t = 0.0
	_bite = PetCatalog.ARAKNEA_BITE_INTERVAL * 0.5
	_stun = 0.0
	_last = target.global_position
	_stick(0.0)
	pet.send_act(ACT_LATCH, target.global_position, 0.0)


func _release(ate: bool) -> void:
	var at: Vector2 = pet.global_position
	target = null
	if not ate:
		pet.lift = 0.0
	pet.nod = 0.0
	if ate:
		eaten += 1
		BalanceLogScript.on_util(SRC, "eaten")
		var o: Vector2 = pet.owner_body.global_position
		var face: float = 1.0 if o.x <= at.x else -1.0
		pet.send_act(ACT_POOP, at, face)
		_begin_poop(face)
		return
	pet.set_shadow(true)
	pet.send_act(ACT_FOLLOW, at, 0.0)
	state = S.IDLE
	_t = 0.0


func _begin_poop(face: float) -> void:
	target = null
	_face = face
	_drop_from = maxf(0.0, pet.lift)
	_pooped = false
	pet.nod = 0.0
	state = S.POOP
	_t = 0.0


func _settle() -> void:
	target = null
	state = S.IDLE
	pet.lift = 0.0
	pet.nod = 0.0
	pet.set_shadow(true)


func _stick(_delta: float) -> void:
	_last = target.global_position
	var st: Array = seat(target)
	pet.global_position = st[0]
	pet.hold()
	pet.face_dir("down")
	pet.set_shadow(false)
	pet.lift = maxf(4.0, float(st[1]) - DESCEND * (1.0 - _hp_ratio(target)))
	pet.nod = -absf(sin(_t * NOD_RATE)) * NOD_DEPTH


static func pins(e: Node2D) -> bool:
	return e.get("is_boss") != true and e.get("is_elite") != true


static func seat(e: Node2D) -> Array:
	var base: Vector2 = PhysicsInterpScript.visual_position(e)
	var lift: float = head_height(e)
	var x: float = base.x
	var fs: Sprite2D = e.get("frame_sprite") as Sprite2D if "frame_sprite" in e else null
	if fs != null and is_instance_valid(fs) and fs.texture != null:
		var top: Variant = BossBarArtScript.head_top_local(fs)
		var par: Node2D = fs.get_parent() as Node2D
		if top != null and par != null:
			var rel: Vector2 = par.global_transform * Vector2(fs.position.x, float(top)) - e.global_position
			x = base.x + rel.x
			lift = maxf(4.0, -rel.y * SEAT)
	return [Vector2(x, base.y + 1.0), lift]


static func butt_point(p: Node2D, face: float) -> Vector2:
	return p.global_position + Vector2(BUTT.x * face, BUTT.y) * p.global_scale


func _chew() -> void:
	var o: Node2D = pet.owner_body
	var ap: float = maxf(1.0, float(o.get("damage_bonus")) if o.get("damage_bonus") != null else 1.0)
	var mh: float = float(target.get("max_health")) if target.get("max_health") != null else 0.0
	var dmg: float = bite_damage(ap, mh, target.get("is_boss") == true)
	var crit: bool = false
	if o.has_method("_roll_ability_crit") and o.has_method("_apply_ability_crit"):
		crit = bool(o.call("_roll_ability_crit"))
		dmg = float(o.call("_apply_ability_crit", dmg, crit))
	BalanceLogScript.tag(StringName(SRC))
	target.take_damage(dmg, crit)


static func bite_damage(ap: float, enemy_max_hp: float, boss: bool = false) -> float:
	var per_sec: float = PetCatalog.ARAKNEA_BOSS_MAXHP_PER_SEC if boss else PetCatalog.ARAKNEA_MAXHP_PER_SEC
	return ap * PetCatalog.ARAKNEA_BITE_RATIO + maxf(0.0, enemy_max_hp) * per_sec * PetCatalog.ARAKNEA_BITE_INTERVAL


static func head_height(e: Node2D) -> float:
	var r: Variant = e.get("_body_radius")
	return clampf((float(r) if r != null else 10.0) * 2.4, 16.0, 90.0) * SEAT


static func _radius(e: Node2D) -> float:
	var r: Variant = e.get("_body_radius")
	return clampf(float(r) if r != null else 8.0, 4.0, 24.0) * 0.5


static func _hp_ratio(e: Node2D) -> float:
	var h: Variant = e.get("health")
	var m: Variant = e.get("max_health")
	if h == null or m == null or float(m) <= 0.0:
		return 1.0
	return clampf(float(h) / float(m), 0.0, 1.0)


static func edible(e: Variant) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	var n: Node2D = e as Node2D
	return n != null and n.is_inside_tree() and n.get("is_dead") != true \
			and n.get("is_ability_invisible") != true and n.get("is_retreating") != true and n.has_method("take_damage")


func _usable(e: Variant) -> bool:
	return edible(e)


func _gone(e: Variant) -> bool:
	if e == null or not is_instance_valid(e):
		return true
	var n: Node2D = e as Node2D
	if n == null or not n.is_inside_tree() or n.get("is_dead") == true:
		return true
	return n.get("is_boss") != true and n.global_position.distance_to(_last) > JUMP_LIMIT


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))


func _leashed() -> bool:
	return pet.global_position.distance_to(pet.owner_body.global_position) > PetCatalog.ARAKNEA_LEASH


func _pick() -> Node2D:
	var tree: SceneTree = pet.get_tree()
	if tree == null:
		return null
	var o: Vector2 = pet.owner_body.global_position
	var best: Node2D = null
	var best_d: float = INF
	for e in EnemyQueryScript.candidates(tree, o, PetCatalog.ARAKNEA_SEEK_RADIUS + 40.0):
		if not edible(e):
			continue
		var n: Node2D = e as Node2D
		if n.global_position.distance_to(o) > PetCatalog.ARAKNEA_SEEK_RADIUS:
			continue
		var d: float = n.global_position.distance_to(pet.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _find_near(pos: Vector2) -> Node2D:
	var tree: SceneTree = pet.get_tree()
	if tree == null:
		return null
	var best: Node2D = null
	var best_d: float = FIND_NEAR
	for e in EnemyQueryScript.candidates(tree, pos, FIND_NEAR + 20.0):
		if not edible(e):
			continue
		var d: float = (e as Node2D).global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


static func poop_texture() -> Texture2D:
	if _poop_tex != null:
		return _poop_tex
	var cols := {"O": Color8(0x4a, 0x2e, 0x1c), "B": Color8(0x7a, 0x4e, 0x2c), "H": Color8(0x9e, 0x6c, 0x3e)}
	var w: int = (POOP_ART[0] as String).length()
	var img := Image.create(w, POOP_ART.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in POOP_ART.size():
		var row: String = POOP_ART[y]
		for x in row.length():
			if cols.has(row[x]):
				img.set_pixel(x, y, cols[row[x]])
	_poop_tex = ImageTexture.create_from_image(img)
	return _poop_tex


static func spawn_poop(tree: SceneTree, pos: Vector2, from: Vector2 = Vector2.INF) -> Node2D:
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return null
	var s := Sprite2D.new()
	s.name = "ArakneaKaka"
	s.texture = poop_texture()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = true
	s.offset = Vector2(0.0, -float(POOP_ART.size()) * 0.5)
	var full: Vector2 = Vector2.ONE * EntityScale.SIZE
	s.z_index = 1
	s.add_to_group("araknea_poop")
	root.add_child(s)
	var tw: Tween = s.create_tween()
	if from.is_finite():
		s.global_position = from
		s.scale = full * 0.3
		tw.tween_property(s, "scale", full, POOP_EMERGE)
		tw.parallel().tween_property(s, "global_position", pos + Vector2((from.x - pos.x) * 1.15, 0.0), POOP_EMERGE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		s.global_position = pos
		s.scale = full
	tw.tween_interval(maxf(0.0, PetCatalog.ARAKNEA_POOP_TIME - POOP_FADE - (POOP_EMERGE if from.is_finite() else 0.0)))
	tw.tween_property(s, "modulate:a", 0.0, POOP_FADE)
	tw.tween_callback(s.queue_free)
	return s
