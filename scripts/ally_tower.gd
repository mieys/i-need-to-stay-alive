extends Node2D


const LookScript := preload("res://scripts/kule_gorsel.gd")
const LEVEL_TEX: Array[Texture2D] = [
	preload("res://assets/kule/bizim_1.png"), preload("res://assets/kule/bizim_2.png"), preload("res://assets/kule/bizim_3.png"),
]
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const MissionTargetScript := preload("res://scripts/mission_target.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const MAX_HEALTH := 4000.0
const LEVEL_HEALTH: Array[float] = [MAX_HEALTH, 5500.0, 7000.0]
const LEVEL_POWER: Array[float] = [1.0, 1.35, 1.7]
const UPGRADE_COSTS: Array[int] = [60, 100]
const REBUILD_COST := 80
const REPAIR_PER_KAYNAK := 100.0
const REPAIR_TINT := Color(0.55, 0.9, 0.45)
const UPGRADE_TINT := Color(1.0, 0.8, 0.3)
const LEVEL_BAR: Array[float] = [-86.0, -108.0, -108.0]
const LEVEL_WEAPON_Y: Array[float] = [-62.0, -65.0, -65.0]
const SLOT_BASE := 101
const LANE_DIST := 150.0
const STUMP_CUT := 84
const STUMP_TEETH := [2, 0, 4, 6, 3, 7, 8, 5, 7, 2, 5, 1]
const STUMP_TOOTH_W := 4

const GROUP := &"ally_towers"
const RANGE := 240.0
const BLAST_TINT := Color(1.0, 0.6, 0.2)

var index: int = 0
var block_radius: float = 22.0
var health: float = MAX_HEALTH
var max_health: float = MAX_HEALTH
var is_dead: bool = false
var level: int = 1
var _body: Sprite2D = null
var _bar: Node2D = null
var mount: Node2D = null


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
	mount = (load("res://scripts/weapon_stand.gd") as GDScript).new()
	mount.set("mounted", true)
	mount.call("setup", SLOT_BASE + index)
	add_child(mount)
	_bar = Node2D.new()
	_bar.set_script(OverheadBarScript)
	add_child(_bar)
	_bar.call("set_health", health, max_health)
	_apply_look()
	_open_slot.call_deferred()


func _process(_delta: float) -> void:
	if not is_dead:
		LookScript.animate(_body, index)


func _slots(create: bool = false) -> Node:
	return (load("res://scripts/weapon_stands.gd") as GDScript).call("get_mgr", get_tree(), create) if is_inside_tree() else null


func _open_slot() -> void:
	var m: Node = _slots(MapProfilesScript.castle_mode())
	if m != null:
		m.call("add_tower_slot", SLOT_BASE + index, self, mount)


func _exit_tree() -> void:
	var m: Node = _slots()
	if m != null:
		m.call("remove_slot", SLOT_BASE + index, self)


func _apply_look() -> void:
	if _body == null:
		return
	LookScript.dress(_body, LEVEL_TEX[level - 1])
	_body.modulate = Color.WHITE
	_bar.call("set_offset", LEVEL_BAR[level - 1])
	mount.call("set_mount", LEVEL_WEAPON_Y[level - 1], LEVEL_POWER[level - 1])


func take_siege_damage(amount: float) -> void:
	if is_dead or amount <= 0.0 or not is_authority():
		return
	set_health_value(health - amount)


func set_health_value(value: float) -> void:
	if is_dead:
		if value <= 0.0:
			return
		_rebuild()
	elif value > health + 0.5:
		_burst(REPAIR_TINT, 2)
	health = clampf(value, 0.0, max_health)
	if _bar != null:
		_bar.call("set_health", health, max_health)
	if health <= 0.0:
		_collapse()


func fix_cost() -> int:
	if is_dead:
		return REBUILD_COST
	return 0 if health >= max_health - 0.5 else int(ceil((max_health - health) / REPAIR_PER_KAYNAK))


func upgrade_cost() -> int:
	return 0 if is_dead or level >= LEVEL_HEALTH.size() else UPGRADE_COSTS[level - 1]


func restore() -> void:
	set_health_value(max_health)


func upgrade() -> void:
	if is_dead or level >= LEVEL_HEALTH.size():
		return
	var gain: float = LEVEL_HEALTH[level] - max_health
	var before: float = health
	set_level(level + 1)
	health = minf(max_health, before + gain)
	if _bar != null:
		_bar.call("set_health", health, max_health)


func set_level(value: int) -> void:
	var next: int = clampi(value, 1, LEVEL_HEALTH.size())
	if next == level:
		return
	if next > level:
		_burst(UPGRADE_TINT, 4)
	level = next
	max_health = LEVEL_HEALTH[level - 1]
	health = minf(health, max_health)
	if _bar != null:
		_bar.call("set_health", health, max_health)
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
	level = 1
	max_health = LEVEL_HEALTH[0]
	remove_from_group("move_blockers")
	if _bar != null:
		_bar.visible = false
	if is_authority() and is_inside_tree():
		var m: Node = _slots()
		if m != null:
			m.call("host_drop", SLOT_BASE + index)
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
