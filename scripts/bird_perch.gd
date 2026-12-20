extends RefCounted


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const DepthScript := preload("res://scripts/depth_occluders.gd")
const PetDepthProxyScript := preload("res://scripts/pet_depth_proxy.gd")

const SCAN_INTERVAL := 0.25
const CALM_NEEDED := 5.0
const ROLL_INTERVAL := 1.0
const ROLL_CHANCE := 0.25
const SIT_MIN := 7.0
const SIT_MAX := 15.0
const REST_MIN := 8.0
const REST_MAX := 18.0
const ARRIVE_DIST := 3.0
const PERCH_ART_Y := 11.0
const FEET_ROW := {"side": 24.0, "down": 26.0, "up": 28.0}
const DEPTH_FRONT_BIAS := 6.0
const DEPTH_EXTRA_HEIGHT := 24.0

enum { FLY, GOING, SAT }

var state: int = FLY
var calm: float = 0.0
var sit_left: float = 0.0
var rest: float = 0.0
var _scan_cd: float = 0.0
var _roll_cd: float = ROLL_INTERVAL
var _seen: bool = false
var _last_hp: float = -1.0


func wants_head() -> bool:
	return state != FLY


func tick(owner: Node2D, tree: SceneTree, delta: float) -> bool:
	var was: bool = wants_head()
	var hp: float = float(owner.get("health"))
	var hurt: bool = _last_hp >= 0.0 and hp < _last_hp - 0.01
	_last_hp = hp
	_scan_cd -= delta
	if _scan_cd <= 0.0:
		_scan_cd = SCAN_INTERVAL
		_seen = owner_sees_enemy(owner, tree)
	if hurt or _seen or owner.get("is_dead") == true or owner.get("is_downed") == true:
		calm = 0.0
		state = FLY
	else:
		calm += delta
	rest = maxf(0.0, rest - delta)
	if state == FLY:
		if calm >= CALM_NEEDED and rest <= 0.0:
			_roll_cd -= delta
			if _roll_cd <= 0.0:
				_roll_cd = ROLL_INTERVAL
				if randf() < ROLL_CHANCE:
					state = GOING
					sit_left = randf_range(SIT_MIN, SIT_MAX)
	else:
		sit_left -= delta
		if sit_left <= 0.0:
			state = FLY
	if was and state == FLY:
		rest = randf_range(REST_MIN, REST_MAX)
	return was != wants_head()


func notify_fight() -> bool:
	calm = 0.0
	if state == FLY:
		return false
	state = FLY
	rest = randf_range(REST_MIN, REST_MAX)
	return true


func set_remote(perch: bool) -> void:
	if perch and state == FLY:
		state = GOING
	elif not perch:
		state = FLY


func arrive(dist: float, scale: float) -> void:
	if state == GOING and dist <= ARRIVE_DIST * maxf(0.1, scale):
		state = SAT


static func host_visual(pet: Node2D, owner: Node2D, sprite: Node2D) -> Node2D:
	var proxy: Node2D = PetDepthProxyScript.host(PetDepthProxyScript, pet, owner, sprite)
	if proxy == null:
		pet.add_child(sprite)
		return null
	var mark := Node2D.new()
	mark.name = "FootMark"
	proxy.add_child(mark)
	proxy.set_meta("_foot_visual", mark)
	proxy.set_meta("_foot_local", 0.0)
	return mark


static func ground_y(owner: Node2D, pet_pos: Vector2, dest: Vector2) -> float:
	return DepthScript.feet_of(owner).y + (pet_pos.y - dest.y) + DEPTH_FRONT_BIAS


static func place_foot_mark(mark: Node2D, owner: Node2D, pet: Node2D, dest: Vector2) -> void:
	if mark == null or not is_instance_valid(mark):
		return
	var proxy: Node2D = mark.get_parent() as Node2D
	if proxy != null and not mark.has_meta("_ext_set"):
		mark.set_meta("_ext_set", true)
		var vis: Node2D = proxy.get_node_or_null("AnimatedSprite2D") as Node2D
		var px: float = 32.0 * absf(pet.global_scale.y) * (absf(vis.scale.y) if vis != null else 1.0)
		var alt: float = DepthScript.feet_of(owner).y - dest.y
		proxy.set_meta("_depth_extent", Vector2(px * 0.5, alt + px + DEPTH_FRONT_BIAS + DEPTH_EXTRA_HEIGHT))
	mark.position = Vector2(0.0, (ground_y(owner, pet.global_position, dest) - pet.global_position.y) / maxf(0.001, absf(pet.global_scale.y)))


static func head_global(owner: Node2D, char_anim: AnimatedSprite2D) -> Vector2:
	return owner.to_global(char_anim.transform * (Vector2(0.0, PERCH_ART_Y - 24.0) + char_anim.offset))


static func sit_sprite_y(dir: String, sprite_scale: float) -> float:
	return -(float(FEET_ROW.get(dir, 24.0)) + 1.0 - 16.0) * sprite_scale


static func owner_sees_enemy(owner: Node2D, tree: SceneTree) -> bool:
	if tree == null or not is_instance_valid(owner) or owner.get("is_indoors") == true:
		return false
	var o: Vector2 = owner.global_position
	var reach: float = VisionFogScript.current_radius(tree) * VisionFogScript.VISION_WIDTH_SCALE + EnemyQueryScript.BODY_PAD
	for e in EnemyQueryScript.candidates(tree, o, reach):
		var n := e as Node2D
		if n == null or not is_instance_valid(n) or not n.is_in_group("enemies") or n.get("is_dead") == true:
			continue
		if VisionFogScript.own_vision_contains(tree, o, n.global_position):
			return true
	return false
