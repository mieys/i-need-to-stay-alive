extends RefCounted


const CHAR_ID := 15
const Q_SKILL_ID := 51
const E_SKILL_ID := 52
const R_SKILL_ID := 53

const CHAR_TEXEL := 2.2368375 * EntityScale.SIZE
const WORLD_TEXEL := CHAR_TEXEL * 0.5
const FEET_LOCAL := Vector2(0, 30)

const PASSIVE_HP_STEP := 0.05
const PASSIVE_LUCK_PER_STEP := 1.0

const Q_COST_PERCENT_OF_MAX := 0.005
const Q_COST_FLAT := 5.0
const Q_COOLDOWN := 8.0
const Q_DAMAGE_RATIO := 1.2
const Q_HIT_INTERVAL := 1.0 / 3.0
const Q_SCAN_INTERVAL := Q_HIT_INTERVAL
const Q_HIT_MIN_GAP := Q_HIT_INTERVAL * 0.8
const Q_SLOW_REFRESH := 1.0
const SMOKE_LIFE := 6.0
const SMOKE_IDLE_INTERVAL := 1.2
const SMOKE_MIN_STEP := 14.0
const SMOKE_RX := 32.0
const SMOKE_RY := 17.0
const SMOKE_V_RX := 24.0
const SMOKE_V_RY := 22.0
const SMOKE_V_CENTER_ART := Vector2(0, 8)
const SMOKE_V_DROP_INTERVAL := 0.3
const SMOKE_MAX_GAP := 26.0
const SMOKE_MIN_DROP_TIME := 0.1
const SMOKE_SIDE_LIFT := 12.0
const SMOKE_SIDE_FWD := 6.0
const SMOKE_V_JITTER_ART := 4.0
const SMOKE_ALPHA := 0.5
const SMOKE_Z := 1
const SMOKE_CENTER_ART := Vector2(0, 15)
const SMOKE_OUTRO_TIME := 0.7
const POTION_BODY_SIDE_ART := Vector2(-15, -27)
const POTION_BODY_UP_ART := Vector2(0, -13)
const POTION_BODY_DOWN_ART := Vector2(0, -36)
const POTION_DROP_SIDE_ART := Vector2(-12, 26)
const POTION_DROP_VERT_ART := Vector2(0, 26)
const POTION_DROP_DOWN_ART := Vector2(0, 14)
const POTION_MOUTH_SIDE_ART := Vector2(-8.06, 8.06)
const POTION_MOUTH_VERT_ART := Vector2(0, 11.4)
const POTION_FOLLOW_RATE := 12.0
const POTION_BOB_ART := 1.5
const POTION_BOB_SPEED := 2.6
const POTION_BROOM_TAIL_ART := 37.0
const POTION_NODE := "CadiPotion"
const EVO_SMOKE_SLOW := 0.3
const EVO_SMOKE_SLOW_TIME := 0.6
const EVO_SMOKE_LIFE_BONUS := 3.0
const EVO_Q_COST_MULT := 0.5
const EVO_SMOKE_SIZE_MULT := 1.3
const EVO_SMOKE_LIFESTEAL := 0.03

const E_DURATION := 8.0
const E_COOLDOWN := 20.0
const E_SPEED_MULT := 1.2
const E_REGEN_RATIO := 0.1
const E_REGEN_TICK := 1.0
const EVO_E_DODGE := 0.25
const EVO_E_SPEED_MULT := 1.5
const EVO_E_KNOCKBACK := 28.0
const EVO_E_CONTACT_DAMAGE := 1.0
const EVO_E_CONTACT_ROOT := 2.0
const EVO_E_CONTACT_REACH := 14.0
const EVO_E_CONTACT_INTERVAL := 3.0
const RIDE_LIFT_ART := 8.0
const RIDE_SIT_DROP_ART := 2.0
const RIDE_BOB_ART := 1.5
const RIDE_BOB_SPEED := 3.9
const BROOM_SIDE_OFFSET_ART := Vector2(48, 14)
const BROOM_VERT_OFFSET_ART := Vector2(0, 14)
const BROOM_NODE := "CadiBroom"
const MAX_PASSENGERS := 7
const SEAT_ART := 14.0
const SEAT_VERT_ART := 9.0
const MOUNT_RADIUS := 27.5
const DISMOUNT_LOCK := 1.0
const DISMOUNT_HOLD := 0.5
const DISMOUNT_AUTORUN := 0.8
const REMOUNT_LOCK := 1.5
const RIDE_ANIM_PREFIX := "ride_"

const R_MAX_CHARGES := 5
const R_RECHARGE := 8.0
const R_THROW_LOCK := 0.5
const R_COST_SHARE := 0.2
const R_RANGE := 260.0
const R_FALLBACK_DISTANCE := 110.0
const R_FLIGHT_TIME := 0.45
const R_ARC_HEIGHT := 40.0
const LEAD_NET_LAG := 0.1
const LEAD_MIN_SPEED := 15.0
const LEAD_ZONE_AHEAD := 0.5
const POTION_MAD := 0
const POTION_ICE := 1
const POTION_BOOM := 2
const POTION_HEAL := 3
const POTION_FEAR := 4
const POTION_SHIELD := 5
const POTION_COUNT := 6
const POTION_NAMES := ["Delilik İksiri", "Don İksiri", "Patlama İksiri", "Şifa İksiri", "Korku İksiri", "Kalkan İksiri"]
const POTION_DESCS := [
	"Değen yaratıklar 4 saniye delirir ve en yakınındaki yaratığa saldırır (boss ve elitler etkilenmez).",
	"Değen yaratıkları 2 saniye dondurur ve gücünün %100'ü kadar hasar verir.",
	"Patlayarak yok olur ve çevresine gücünün %200'ü kadar hasar verir.",
	"Üstünde duran müttefikler her saniye gücünün %20'si kadar can yeniler.",
	"Değen yaratıkları 2 saniye korkutur ve gücünün %100'ü kadar hasar verir.",
	"Üstünde duran müttefikler her saniye gücünün %25'i kadar mana kalkanı yeniler.",
]
const ZONE_DURATION := 6.0
const ZONE_RX := 58.0 * WORLD_TEXEL
const ZONE_RY := 30.0 * WORLD_TEXEL
const ZONE_SCAN_INTERVAL := 0.2
const ZONE_CENTER_ART := Vector2(0, 16)
const ZONE_SHEETS := {POTION_MAD: "zone_mad", POTION_ICE: "zone_ice", POTION_HEAL: "zone_heal", POTION_FEAR: "zone_fear", POTION_SHIELD: "zone_shield"}
const ZONE_ALPHA := [0.9, 0.9, 1.0, 1.0, 0.88, 1.0]
const ZONE_INTRO_TIME := 0.5
const ZONE_OUTRO_TIME := 0.6
const MAD_DURATION := 4.0
const MAD_REAPPLY := 1.0
const ICE_FREEZE_TIME := 2.0
const ICE_DAMAGE_RATIO := 1.0
const BOOM_DAMAGE_RATIO := 2.0
const BOOM_RADIUS := 60.0
const BOOM_CENTER_ART := Vector2(0, 6)
const HEAL_RATIO := 0.2
const HEAL_TICK := 1.0
const SHIELD_RATIO := 0.25
const FEAR_TIME := 2.0
const FEAR_DAMAGE_RATIO := 1.0
const EVO_ZONE_DURATION_BONUS := 1.5
const EVO_R_RECHARGE_DIV := 1.25
const EVO_ZONE_SIZE_MULT := 1.4

const FX_DIR := "res://assets/fx/cadi/"
const R_ICONS := [
	"res://assets/skills/cadi_iksir_1_icon.png", "res://assets/skills/cadi_iksir_2_icon.png", "res://assets/skills/cadi_iksir_3_icon.png",
	"res://assets/skills/cadi_iksir_4_icon.png", "res://assets/skills/cadi_iksir_5_icon.png", "res://assets/skills/cadi_iksir_6_icon.png",
]
const SmokeScript := "res://scripts/cadi_smoke.gd"
const ZoneScript := "res://scripts/cadi_zone.gd"
const BottleScript := "res://scripts/cadi_bottle.gd"
const PotionVisualScript := "res://scripts/cadi_potion_visual.gd"
const BroomVisualScript := "res://scripts/cadi_broom_visual.gd"

static var _cache: Dictionary = {}


static func res(path: String) -> Resource:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func frames(sheet: String) -> SpriteFrames:
	return res(FX_DIR + sheet + "_frames.tres") as SpriteFrames


static func is_cadi(char_id: int) -> bool:
	return char_id == CHAR_ID


static func facing_from_anim(anim_name: String, fallback: String = "down") -> String:
	var i: int = anim_name.rfind("_")
	if i < 0:
		return fallback
	var f: String = anim_name.substr(i + 1)
	return f if f in ["down", "left", "right", "up"] else fallback


static func facing_of(host: Node) -> String:
	if "facing" in host:
		return str(host.get("facing"))
	var a: Variant = host.get("anim")
	if a != null and is_instance_valid(a):
		return facing_from_anim(str((a as AnimatedSprite2D).animation))
	return "down"


static func in_ellipse(p: Vector2, center: Vector2, rx: float, ry: float) -> bool:
	if rx <= 0.0 or ry <= 0.0:
		return false
	var d: Vector2 = p - center
	return (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0


static func spawn_oneshot(root: Node, sheet: String, anim_name: StringName, world_pos: Vector2, scale_mult: float = 1.0,
		center_art: Vector2 = Vector2.ZERO) -> AnimatedSprite2D:
	if root == null or not is_instance_valid(root):
		return null
	var s := AnimatedSprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.sprite_frames = frames(sheet)
	s.scale = Vector2.ONE * WORLD_TEXEL * scale_mult
	s.offset = -center_art
	root.add_child(s)
	s.global_position = world_pos
	s.animation_finished.connect(s.queue_free)
	s.play(anim_name)
	return s


static func potion_body_art(facing: String, riders: int = -1) -> Vector2:
	var art: Vector2
	match facing:
		"right":
			art = POTION_BODY_SIDE_ART
		"left":
			art = Vector2(-POTION_BODY_SIDE_ART.x, POTION_BODY_SIDE_ART.y)
		"up":
			art = POTION_BODY_UP_ART
		_:
			art = POTION_BODY_DOWN_ART
	if riders < 0:
		return art
	var n: float = float(mini(riders, MAX_PASSENGERS))
	match facing:
		"right":
			art.x = -(POTION_BROOM_TAIL_ART + SEAT_ART * n)
		"left":
			art.x = POTION_BROOM_TAIL_ART + SEAT_ART * n
		"up":
			art.y += SEAT_VERT_ART * n
		_:
			art.y -= SEAT_VERT_ART * n
	art.y -= RIDE_LIFT_ART
	return art


static func potion_drop_art(facing: String) -> Vector2:
	match facing:
		"right":
			return POTION_DROP_SIDE_ART
		"left":
			return Vector2(-POTION_DROP_SIDE_ART.x, POTION_DROP_SIDE_ART.y)
		"up":
			return POTION_DROP_VERT_ART
	return POTION_DROP_DOWN_ART


static func smoke_is_vertical(_facing: String) -> bool:
	return true


static func _feet_world() -> Vector2:
	return FEET_LOCAL * 0.5


static func potion_body_offset(facing: String, riders: int = -1) -> Vector2:
	return _feet_world() + potion_body_art(facing, riders) * WORLD_TEXEL


static func smoke_land_offset(facing: String, riders: int = -1) -> Vector2:
	var lift_back := Vector2(0.0, RIDE_LIFT_ART if riders >= 0 else 0.0)
	var extra := Vector2.ZERO
	if facing == "right" or facing == "left":
		extra.y = -SMOKE_SIDE_LIFT
		extra.x = SMOKE_SIDE_FWD if facing == "right" else -SMOKE_SIDE_FWD
	return _feet_world() + (potion_body_art(facing, riders) + lift_back + potion_drop_art(facing)) * WORLD_TEXEL + extra


const SMOKE_BACK_X := 24.0
const SMOKE_BACK_Y_DOWN := 14.0
const SMOKE_BACK_Y_UP := 24.0
static func smoke_behind_offset(back: Vector2) -> Vector2:
	var b: Vector2 = back.normalized() if back.length() > 0.001 else Vector2.DOWN
	return _feet_world() + Vector2(b.x * SMOKE_BACK_X, b.y * (SMOKE_BACK_Y_DOWN if b.y > 0.0 else SMOKE_BACK_Y_UP))


static func back_of_facing(facing: String) -> Vector2:
	match facing:
		"right":
			return Vector2.LEFT
		"left":
			return Vector2.RIGHT
		"up":
			return Vector2.DOWN
	return Vector2.UP


static func broom_riders(host: Node) -> int:
	if not is_broom_rider(host) or not host.has_method("cadi_peer") or not host.is_inside_tree():
		return -1
	return riders_of(host.get_tree(), int(host.call("cadi_peer"))).size()


static func set_potion_visual(host: Node, on: bool) -> void:
	var fx: Node = host.get_node_or_null(POTION_NODE)
	if on:
		if fx == null or fx.is_queued_for_deletion():
			fx = Node2D.new()
			fx.set_script(res(PotionVisualScript))
			fx.name = POTION_NODE
			host.add_child(fx)
	elif fx != null and not fx.is_queued_for_deletion():
		fx.name = POTION_NODE + "_old"
		fx.queue_free()


static func spawn_smoke(root: Node, world_pos: Vector2, authoritative: bool, opts: Dictionary = {}) -> Node2D:
	if root == null or not is_instance_valid(root):
		return null
	var life: float = float(opts.get("life", SMOKE_LIFE))
	var size: float = float(opts.get("size", 1.0))
	var owner_peer: int = int(opts.get("owner_peer", 0))
	var vert: bool = bool(opts.get("vert", false))
	if root.is_inside_tree():
		for c in root.get_tree().get_nodes_in_group("cadi_smokes"):
			if c.get_parent() == root and c.get("owner_peer") == owner_peer and c.get("authoritative") == authoritative \
					and (c as Node2D).global_position.distance_to(world_pos) < SMOKE_MIN_STEP and bool(c.call("refresh", life, size, vert)):
				return c as Node2D
	var s := Node2D.new()
	s.set_script(res(SmokeScript))
	s.set("life", life)
	s.set("size_mult", size)
	s.set("owner_peer", owner_peer)
	s.set("vert", vert)
	s.set("authoritative", authoritative)
	root.add_child(s)
	s.global_position = world_pos
	return s


static func ride_lift(t: float) -> float:
	return RIDE_LIFT_ART + roundf(sin(t * RIDE_BOB_SPEED) * RIDE_BOB_ART)


static func rider_lift(t: float) -> float:
	return ride_lift(t) - RIDE_SIT_DROP_ART


static func seat_offset(index: int, facing: String) -> Vector2:
	if index <= 0:
		return Vector2.ZERO
	match facing:
		"left":
			return Vector2(SEAT_ART * index, 0.0) * WORLD_TEXEL
		"right":
			return Vector2(-SEAT_ART * index, 0.0) * WORLD_TEXEL
		"up":
			return Vector2(0.0, SEAT_VERT_ART * index) * WORLD_TEXEL
	return Vector2(0.0, -SEAT_VERT_ART * index) * WORLD_TEXEL


static func player_node(tree: SceneTree, peer: int) -> Node2D:
	if tree == null or peer == 0:
		return null
	var local: Node = tree.get_first_node_in_group("player")
	if local != null and local_peer(tree) == peer:
		return local as Node2D
	for rp in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and int(rp.get("peer_id")) == peer:
			return rp as Node2D
	return null


static func local_peer(tree: SceneTree) -> int:
	var mp: MultiplayerAPI = tree.get_multiplayer()
	return mp.get_unique_id() if mp != null and mp.has_multiplayer_peer() else 1


static func is_broom_rider(node: Node) -> bool:
	return node != null and is_instance_valid(node) and node.has_method("is_cadi_broom_active") and bool(node.call("is_cadi_broom_active"))


static func can_ride(host: Node) -> bool:
	return is_broom_rider(host) and host.get("is_indoors") != true


const RIDE_BREAK_DIST := 300.0


static func riders_of(tree: SceneTree, witch_peer: int) -> Array:
	var out: Array = []
	if tree == null or witch_peer == 0:
		return out
	var local: Node = tree.get_first_node_in_group("player")
	if local != null and int(local.get("cadi_ride_host_peer")) == witch_peer:
		out.append(local_peer(tree))
	for rp in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and int(rp.get("cadi_ride_host_peer")) == witch_peer and not bool(rp.get("is_dead")):
			out.append(int(rp.get("peer_id")))
	out.sort()
	if out.size() > MAX_PASSENGERS:
		out.resize(MAX_PASSENGERS)
	return out


static func seat_index(tree: SceneTree, witch_peer: int, rider_peer: int) -> int:
	var riders: Array = riders_of(tree, witch_peer)
	var i: int = riders.find(rider_peer)
	return i + 1 if i >= 0 else riders.size() + 1


static func set_broom_visual(host: Node, on: bool) -> void:
	var a: Variant = host.get("anim")
	if a == null or not is_instance_valid(a):
		return
	var parent: Node = a as Node
	var fx: Node = parent.get_node_or_null(BROOM_NODE)
	if on:
		if fx == null or fx.is_queued_for_deletion():
			fx = Node2D.new()
			fx.set_script(res(BroomVisualScript))
			fx.name = BROOM_NODE
			fx.set("host", host)
			parent.add_child(fx)
	elif fx != null and not fx.is_queued_for_deletion():
		fx.name = BROOM_NODE + "_old"
		fx.queue_free()


static func spawn_poof(root: Node, world_pos: Vector2) -> void:
	spawn_oneshot(root, "poof", &"default", world_pos, 1.0, Vector2(0, 4))


static func zone_radius(size_mult: float) -> Vector2:
	return Vector2(ZONE_RX, ZONE_RY) * size_mult


static func lead_support_target(pos: Vector2, vel: Vector2, flight_time: float, size_mult: float) -> Vector2:
	if vel.length() < LEAD_MIN_SPEED:
		return pos
	var dir: Vector2 = vel.normalized()
	var r: Vector2 = zone_radius(size_mult)
	var reach: float = 1.0 / Vector2(dir.x / r.x, dir.y / r.y).length()
	return pos + vel * flight_time + dir * reach * LEAD_ZONE_AHEAD


static func spawn_bottle(root: Node, potion: int, from: Vector2, to: Vector2, on_land: Callable, zone_opts: Dictionary = {}) -> Node2D:
	if root == null or not is_instance_valid(root):
		return null
	var b := Node2D.new()
	b.set_script(res(BottleScript))
	b.set("potion", potion)
	b.set("from", from)
	b.set("to", to)
	b.set("on_land", on_land)
	b.set("zone_opts", zone_opts)
	if int(zone_opts.get("owner_peer", 0)) > 0:
		b.set_meta(&"limbo_peer", int(zone_opts["owner_peer"]))
	root.add_child(b)
	b.global_position = from
	return b


static func spawn_zone(root: Node, potion: int, world_pos: Vector2, authoritative: bool, on_scan: Callable, opts: Dictionary = {}) -> Node2D:
	if root == null or not is_instance_valid(root) or not ZONE_SHEETS.has(potion):
		return null
	var z := Node2D.new()
	z.set_script(res(ZoneScript))
	z.set("potion", potion)
	z.set("duration", float(opts.get("duration", ZONE_DURATION)))
	z.set("size_mult", float(opts.get("size", 1.0)))
	z.set("authoritative", authoritative)
	z.set("on_scan", on_scan)
	if int(opts.get("owner_peer", 0)) > 0:
		z.set_meta(&"limbo_peer", int(opts["owner_peer"]))
	root.add_child(z)
	z.global_position = world_pos
	return z


static func spawn_boom(root: Node, world_pos: Vector2, size_mult: float = 1.0) -> void:
	spawn_oneshot(root, "boom", &"default", world_pos, size_mult, BOOM_CENTER_ART)


static func roll_potion(last: int) -> int:
	var p: int = randi() % POTION_COUNT
	if p == last:
		p = (p + 1 + randi() % (POTION_COUNT - 1)) % POTION_COUNT
	return p
