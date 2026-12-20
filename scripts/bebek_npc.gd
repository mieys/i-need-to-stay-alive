extends NpcActor
class_name BebekNpc


const FRAMES: SpriteFrames = preload("res://assets/npc/bebek/bebek_frames.tres")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const TODDLE_SPEED := 18.0
const BED_SPEED := 30.0
const FOLLOW_GAP := 14.0
const FEET_ART_GAP := 7.0
const FALL_OFFSET := Vector2(10.0, 3.0)
const WANDER_MIN := 12.0
const WANDER_MAX := 20.0
const WANDER_CELLS := 4
const PLAY_RADIUS := 34.0
const KIDNAP_AFTER_MS := 1000
const KIDNAP_RANGE := 700.0
const CARRY_RAISE := Vector2(0.0, -30.0)
const CARRY_Z := 6

const BABBLE: Array[String] = ["Agu!", "Ba-ba!", "Hı hı hı!", "Ma-ma!", "Agu agu!"]
const CRY_LINES: Array[String] = ["Uvaaa!", "Ingaaa!"]

var granny: BabaanneNpc = null
var outside: bool = false
var in_bed: bool = false
var fallen: bool = false
var held: bool = false
var kidnapper: Node2D = null

var _cells: Array[Vector2i] = []
var _wander_cd: float = 4.0
var _babble_cd: float = 8.0
var _fall_ms: int = 0
var _bed_walk: bool = false


func configure(g: BabaanneNpc) -> void:
	setup(FRAMES)
	sprite.offset = SPRITE_OFFSET - Vector2(0.0, FEET_ART_GAP)
	add_ground_shadow(Vector2(11.0, 4.5))
	name = "BebekNpc"
	granny = g
	_cells.clear()
	for c: Vector2i in g._main_cells:
		_cells.append(c)
	_cells.sort()
	set_feet(g.feet() + Vector2(FOLLOW_GAP, 4.0))
	if not g.is_open(feet()):
		set_feet(g.feet())


func _behave(delta: float) -> void:
	if fallen:
		_tick_fallen()
		return
	if not is_instance_valid(granny):
		return
	if held:
		if granny.get_parent() == get_parent():
			set_feet(granny.feet())
		return
	if outside:
		return
	_babble_cd -= delta
	if granny.activity == BabaanneNpc.Act.SLEEP and granny.bed_origin.is_finite():
		_tick_bedtime()
		return
	if in_bed:
		_leave_bed()
	_tick_wander(delta)
	if is_walking():
		return
	if granny.activity == BabaanneNpc.Act.WORRY:
		_hold_clip("cry", "down")
	elif granny.is_tending_baby() and granny.feet().distance_to(feet()) <= PLAY_RADIUS:
		face_point(granny.feet())
		_hold_clip("play", facing)
	elif _locked_clip != "":
		unlock_clip()
	if _babble_cd <= 0.0:
		_babble_cd = randf_range(18.0, 34.0)
		if granny._interior_visible():
			say(BABBLE[randi() % BABBLE.size()])


func _hold_clip(clip: String, dir: String) -> void:
	if _locked_clip != clip or facing != dir:
		lock_clip(clip, dir)


func _tick_wander(delta: float) -> void:
	_wander_cd -= delta
	if _wander_cd > 0.0 or is_walking() or _cells.is_empty():
		return
	_wander_cd = randf_range(WANDER_MIN, WANDER_MAX)
	var here: Vector2i = granny.cell_of(feet())
	var near: Array[Vector2i] = []
	for c: Vector2i in _cells:
		var d: Vector2i = c - here
		if absi(d.x) <= WANDER_CELLS and absi(d.y) <= WANDER_CELLS and d != Vector2i.ZERO:
			near.append(c)
	if near.is_empty():
		return
	var goal: Vector2 = granny._center_of(near[randi() % near.size()])
	if not granny._interior_visible():
		set_feet(goal)
		return
	walk_path(granny.path_between(feet(), goal), TODDLE_SPEED)


func bed_spot() -> Vector2:
	return granny._center_of(granny._nearest_in(granny._main_cells, granny.cell_of(granny.bed_origin + BabaanneNpc.BED_FOOT)))


func _tick_bedtime() -> void:
	if in_bed:
		return
	var spot: Vector2 = bed_spot()
	if feet().distance_to(spot) <= 2.0 or not granny._interior_visible():
		if granny.is_sleeping() or not granny._interior_visible():
			stop_walking()
			set_feet(spot)
			in_bed = true
			visible = false
			remove_from_group(NpcActor.GROUP)
		return
	if not is_walking() or not _bed_walk:
		_bed_walk = true
		walk_path(granny.path_between(feet(), spot), BED_SPEED)


func _leave_bed() -> void:
	in_bed = false
	_bed_walk = false
	visible = true
	add_to_group(NpcActor.GROUP)
	set_feet(bed_spot())
	_wander_cd = randf_range(3.0, 6.0)


func go_outside(world_parent: Node2D, feet_world: Vector2) -> void:
	if outside or fallen:
		return
	stop_walking()
	unlock_clip()
	if in_bed:
		add_to_group(NpcActor.GROUP)
	in_bed = false
	visible = true
	outside = true
	get_parent().remove_child(self)
	world_parent.add_child(self)
	set_feet(world_parent.to_local(feet_world))


func enter_home(interior: Node2D, feet_local: Vector2) -> void:
	if not outside or fallen:
		return
	outside = false
	stop_walking()
	unlock_clip()
	get_parent().remove_child(self)
	interior.add_child(self)
	set_feet(feet_local)
	_wander_cd = randf_range(3.0, 6.0)


func set_held(on: bool, spot: Vector2 = Vector2.INF) -> void:
	if held == on:
		return
	held = on
	stop_walking()
	unlock_clip()
	visible = not on
	if on:
		remove_from_group(NpcActor.GROUP)
		return
	add_to_group(NpcActor.GROUP)
	if spot.is_finite():
		set_feet(spot)
	_wander_cd = randf_range(4.0, 8.0)


func fall() -> void:
	if fallen:
		return
	var was_held: bool = held
	fallen = true
	GameManager.bebek_kacirildi = true
	held = false
	visible = true
	add_to_group(NpcActor.GROUP)
	stop_walking()
	if was_held and is_instance_valid(granny) and granny.get_parent() == get_parent():
		set_feet(granny.feet() + FALL_OFFSET)
	lock_clip("cry", "down")
	say(CRY_LINES[randi() % CRY_LINES.size()])
	_fall_ms = Time.get_ticks_msec()


func _tick_fallen() -> void:
	if is_instance_valid(kidnapper) and kidnapper.is_inside_tree() and kidnapper.get("is_dead") != true:
		if get_parent() is Node2D:
			set_feet(get_parent().to_local(kidnapper.global_position + CARRY_RAISE))
		return
	kidnapper = null
	shadow.visible = true
	if Time.get_ticks_msec() - _fall_ms < KIDNAP_AFTER_MS or not is_inside_tree():
		return
	var e: Node2D = _nearest_enemy()
	if e == null:
		return
	kidnapper = e
	shadow.visible = false
	z_index = CARRY_Z
	say(CRY_LINES[randi() % CRY_LINES.size()])


func is_kidnapped() -> bool:
	return is_instance_valid(kidnapper)


func feet_world() -> Vector2:
	return get_parent().to_global(feet()) if get_parent() is Node2D else feet()


func _nearest_enemy() -> Node2D:
	var here: Vector2 = feet_world()
	var best: Node2D = null
	var best_d: float = KIDNAP_RANGE
	for e: Node in EnemyQueryScript.candidates(get_tree(), here, KIDNAP_RANGE):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		var d: float = (e as Node2D).global_position.distance_to(here)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best
