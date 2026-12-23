extends Node2D


const LookScript := preload("res://scripts/kule_gorsel.gd")
const LEVEL_TEX: Array[Texture2D] = [
	preload("res://assets/kule/bizim_1.png"), preload("res://assets/kule/bizim_2.png"), preload("res://assets/kule/bizim_3.png"),
]
const BarScript := preload("res://scripts/kule_bari.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const MissionTargetScript := preload("res://scripts/mission_target.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const SaldiriScript := preload("res://scripts/kale_saldiri.gd")

const MAX_HEALTH := 4000.0
const LEVEL_HEALTH: Array[float] = [MAX_HEALTH, 5500.0, 7000.0]
const LEVEL_SHIELD: Array[float] = [1000.0, 1400.0, 1800.0]
const SHIELD_SHARE := 0.7
const SHIELD_WAIT := 8.0
const SHIELD_REGEN := 0.02
const LEVEL_POWER: Array[float] = [1.0, 1.35, 1.7]
const UPGRADE_COSTS: Array[int] = [60, 100]
const REPAIR_TINT := Color(0.55, 0.9, 0.45)
const UPGRADE_TINT := Color(1.0, 0.8, 0.3)
const LEVEL_BAR: Array[float] = [-77.0, -99.0, -99.0]
const LANE_DIST := 150.0
const STUMP_CUT := 84
const STUMP_TEETH := [2, 0, 4, 6, 3, 7, 8, 5, 7, 2, 5, 1]
const STUMP_TOOTH_W := 4

const ArcherScript := preload("res://scripts/kule_okcusu.gd")
const ARROW_TEX: Texture2D = preload("res://assets/kule/okcu_ok.png")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const SHOT_GAP := 0.38
const SHOT_SPEED := 460.0
const SHOT_SHARE := 0.20
const SHOT_SHARE_ELITE := 0.03
const SHOT_SHARE_BOSS := 0.0035
const FOLLOW := 60.0
const ARCHER_X: Array[float] = [-9.0, 9.0]
const LEVEL_RAIL: Array[float] = [-44.0, -48.0, -48.0]

const GROUP := &"ally_towers"
const RANGE := 240.0
const BLAST_TINT := Color(1.0, 0.6, 0.2)

var index: int = 0
var block_radius: float = 22.0
var health: float = MAX_HEALTH
var max_health: float = MAX_HEALTH
var shield: float = LEVEL_SHIELD[0]
var is_dead: bool = false
var level: int = 1
var _body: Sprite2D = null
var _bar: Control = null
var _unhit: float = SHIELD_WAIT
var _archers: Array[Sprite2D] = []
var _turn: int = 0
var _draws: Array[Dictionary] = []
var _shot_cd: float = 1.0
var _shots: Array[Dictionary] = []


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


static func base_sealed(tree: SceneTree) -> bool:
	if tree == null or not MapProfilesScript.castle_mode():
		return false
	return tree.get_nodes_in_group(GROUP).any(func(t: Node) -> bool: return t.get("is_dead") != true)


func setup(i: int) -> void:
	index = i
	name = "BizimKule_%d" % i


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("move_blockers")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = Sprite2D.new()
	add_child(_body)
	for i in ARCHER_X.size():
		var archer: Sprite2D = ArcherScript.new()
		archer.setup(i)
		add_child(archer)
		_archers.append(archer)
	_bar = BarScript.new()
	add_child(_bar)
	_refresh_bar()
	_apply_look()


func _process(delta: float) -> void:
	_land_shots(delta)
	if is_dead:
		return
	_release(delta)
	_regen_shield(delta)
	LookScript.animate(_body, index)
	if _archers.is_empty() or not is_authority() or GameManager.is_game_over:
		return
	_shot_cd -= delta
	if _shot_cd > 0.0:
		return
	var foe: Node2D = pick_foe()
	_shot_cd = SHOT_GAP if foe != null else 0.25
	if foe == null:
		return
	play_shot(foe.global_position, foe)
	if NetworkManager.net_active(self):
		for t: int in NetworkManager.main_rpc_targets():
			NetworkManager._rpc_ally_tower_shot.rpc_id(t, index, foe.global_position)


static func valid_foe(e: Variant) -> bool:
	if not is_instance_valid(e) or not (e is Node2D) or not (e as Node).has_method("take_damage_host"):
		return false
	return e.get("is_dead") != true and e.get("is_ability_invisible") != true and not e.is_in_group("mission_copies") and not e.is_in_group("pvp_targets")


func pick_foe() -> Node2D:
	var best: Node2D = null
	var best_d: float = RANGE
	for e: Node in EnemyQueryScript.candidates(get_tree(), global_position, RANGE):
		if not valid_foe(e):
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d <= best_d:
			best_d = d
			best = e as Node2D
	return best


func foe_near(at: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d: float = FOLLOW
	for e: Node in EnemyQueryScript.candidates(get_tree(), at, FOLLOW):
		if not valid_foe(e):
			continue
		var d: float = at.distance_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


func play_shot(at: Vector2, foe: Node2D = null) -> void:
	if is_dead or _archers.is_empty() or not is_inside_tree() or get_tree().current_scene == null:
		return
	var archer: Sprite2D = _archers[_turn]
	_turn = (_turn + 1) % _archers.size()
	archer.call("aim", at - archer.global_position)
	var front: int = 1 if at.x > global_position.x else 0
	move_child(_archers[front], maxi(_archers[0].get_index(), _archers[1].get_index()))
	_draws.append({"left": float(ArcherScript.DRAW_SECONDS), "archer": archer, "at": at, "foe": foe if foe != null else foe_near(at)})


func _release(delta: float) -> void:
	while not _draws.is_empty():
		for d: Dictionary in _draws:
			d["left"] -= delta
		delta = 0.0
		if float(_draws[0]["left"]) > 0.0:
			return
		var shot: Dictionary = _draws.pop_front()
		var arrow := Sprite2D.new()
		arrow.texture = ARROW_TEX
		arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arrow.z_index = 3
		get_tree().current_scene.add_child(arrow)
		arrow.global_position = (shot["archer"] as Sprite2D).call("muzzle")
		_shots.append({"ball": arrow, "at": shot["at"], "foe": shot["foe"]})
		_track(_shots.back())


func _track(s: Dictionary) -> void:
	if valid_foe(s["foe"]):
		s["at"] = (s["foe"] as Node2D).global_position
	var arrow: Node2D = s["ball"]
	if arrow.global_position.distance_squared_to(s["at"]) > 1.0:
		arrow.rotation = arrow.global_position.angle_to_point(s["at"])


func _land_shots(delta: float) -> void:
	for i in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		if not is_instance_valid(s["ball"]):
			_shots.remove_at(i)
			continue
		_track(s)
		var arrow: Node2D = s["ball"]
		arrow.global_position = arrow.global_position.move_toward(s["at"], SHOT_SPEED * delta)
		if arrow.global_position != s["at"]:
			continue
		arrow.queue_free()
		_shots.remove_at(i)
		if is_authority() and valid_foe(s["foe"]):
			(s["foe"] as Node).call("take_damage_host", shot_damage(s["foe"], level), false, 0.0)


static func shot_damage(e: Node, lvl: int = 1) -> float:
	var share: float = SHOT_SHARE
	if e.get("is_boss") == true or e.is_in_group("boss") or e.is_in_group("forest_boss"):
		share = SHOT_SHARE_BOSS
	elif e.get("is_elite") == true:
		share = SHOT_SHARE_ELITE
	var by_share: float = float(e.get("max_health")) * share * LEVEL_POWER[lvl - 1]
	if not MapProfilesScript.single_road():
		return by_share
	return SaldiriScript.tower_shot(e, lvl, by_share if share == SHOT_SHARE_BOSS else float(e.get("max_health")) * share)


func _exit_tree() -> void:
	for s: Dictionary in _shots:
		if is_instance_valid(s["ball"]):
			(s["ball"] as Node).queue_free()
	_shots.clear()
	_draws.clear()


func _apply_look() -> void:
	if _body == null:
		return
	LookScript.dress(_body, LEVEL_TEX[level - 1])
	_body.modulate = Color.WHITE
	_bar.call("place_above", LEVEL_BAR[level - 1])
	for i in _archers.size():
		_archers[i].visible = true
		_archers[i].position = Vector2(ARCHER_X[i], LEVEL_RAIL[level - 1])


func take_siege_damage(amount: float) -> void:
	if is_dead or amount <= 0.0 or not is_authority():
		return
	_unhit = 0.0
	var soaked: float = minf(shield, amount * SHIELD_SHARE)
	set_shield_value(shield - soaked)
	if amount > soaked:
		set_health_value(health - (amount - soaked))


func max_shield() -> float:
	return LEVEL_SHIELD[level - 1]


func set_shield_value(value: float) -> void:
	var next: float = 0.0 if is_dead else clampf(value, 0.0, max_shield())
	if next < shield and _bar != null:
		_bar.call("pulse")
	shield = next
	_refresh_bar()


func _regen_shield(delta: float) -> void:
	_unhit += delta
	if _unhit >= SHIELD_WAIT and shield < max_shield() and is_authority():
		set_shield_value(shield + max_shield() * SHIELD_REGEN * delta)


func _refresh_bar() -> void:
	if _bar != null:
		_bar.call("set_values", health, max_health, shield, max_shield())


func set_health_value(value: float) -> void:
	if is_dead:
		if value <= 0.0:
			return
		_rebuild()
	elif value > health + 0.5:
		_burst(REPAIR_TINT, 2)
	health = clampf(value, 0.0, max_health)
	_refresh_bar()
	if health <= 0.0:
		_collapse()


func repair(amount: float, full: bool) -> void:
	set_health_value(max_health if full else health + amount)


func restore() -> void:
	set_health_value(max_health)


func upgrade_cost() -> int:
	return 0 if is_dead or level >= LEVEL_HEALTH.size() else UPGRADE_COSTS[level - 1]


func upgrade() -> void:
	if upgrade_cost() == 0 or not is_authority():
		return
	var gain: float = LEVEL_HEALTH[level] - max_health
	var ward: float = shield + LEVEL_SHIELD[level] - max_shield()
	set_level(level + 1)
	set_health_value(health + gain)
	set_shield_value(ward)


func set_level(value: int) -> void:
	var next: int = clampi(value, 1, LEVEL_HEALTH.size())
	if next == level:
		return
	if next > level:
		_burst(UPGRADE_TINT, 4)
	level = next
	max_health = LEVEL_HEALTH[level - 1]
	health = minf(health, max_health)
	_refresh_bar()
	if not is_dead:
		_apply_look()


func _burst(tint: Color, count: int) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	for i in range(count):
		var off := Vector2(randf_range(-30.0, 30.0), randf_range(-100.0, 0.0))
		MissionTargetScript.spawn_burst(get_tree(), global_position + off, tint, 1.6)


func _rebuild() -> void:
	is_dead = false
	add_to_group("move_blockers")
	if _bar != null:
		_bar.visible = true
	_apply_look()
	_burst(UPGRADE_TINT, 4)


func _collapse() -> void:
	is_dead = true
	BalanceLogScript.note_structure("own", index)
	level = 1
	shield = 0.0
	_unhit = 0.0
	max_health = LEVEL_HEALTH[0]
	remove_from_group("move_blockers")
	_draws.clear()
	for a: Sprite2D in _archers:
		a.visible = false
	if _bar != null:
		_bar.visible = false
	if _body != null:
		LookScript.dress(_body, stump_texture(STUMP_CUT))
		_body.offset = -LookScript.FEET + Vector2(0.0, STUMP_CUT)
		_body.modulate = Color(0.78, 0.72, 0.7)
	if is_inside_tree() and get_tree().current_scene != null:
		_burst(BLAST_TINT, 4)
		CameraShakeScript.add(0.6)


static func stump_texture(cut: int) -> ImageTexture:
	var full: Image = LEVEL_TEX[0].get_image()
	if full.is_compressed():
		full.decompress()
	full.convert(Image.FORMAT_RGBA8)
	var part: Image = full.get_region(Rect2i(0, cut, LookScript.FRAME.x, full.get_height() - cut))
	for x in part.get_width():
		var depth: int = STUMP_TEETH[(x / STUMP_TOOTH_W) % STUMP_TEETH.size()]
		for y in mini(depth, part.get_height()):
			part.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(part)


func block_center() -> Vector2:
	return global_position
