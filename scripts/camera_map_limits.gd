extends Node
class_name CameraMapLimits


const OUTSIDE_MARGIN := 2048.0
const NO_LIMIT := 10000000

var _last_camera_id: int = 0
var _last_limited: bool = false
var _last_rect: Rect2 = Rect2()
var _has_state: bool = false

const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")


func _process(_delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var rect: Rect2 = GameManager.get_camera_world_rect()
	if rect.size == Vector2.ZERO:
		return
	var limited: bool = rect.grow(OUTSIDE_MARGIN).has_point(cam.global_position)
	var did: String = DungeonWorldScript.dungeon_at(cam.global_position)
	if did != "":
		rect = DungeonWorldScript.rect_of(did)
		limited = true
	var cam_id: int = cam.get_instance_id()
	if _has_state and cam_id == _last_camera_id and limited == _last_limited and rect == _last_rect:
		return
	_has_state = true
	_last_camera_id = cam_id
	_last_limited = limited
	_last_rect = rect
	apply_limits(cam, rect if limited else Rect2())


static func apply_limits(cam: Camera2D, rect: Rect2) -> void:
	if rect.size == Vector2.ZERO:
		cam.limit_left = -NO_LIMIT
		cam.limit_top = -NO_LIMIT
		cam.limit_right = NO_LIMIT
		cam.limit_bottom = NO_LIMIT
		return
	cam.limit_left = int(floor(rect.position.x))
	cam.limit_top = int(floor(rect.position.y))
	cam.limit_right = int(ceil(rect.end.x))
	cam.limit_bottom = int(ceil(rect.end.y))


static func off_surface(world: Vector2) -> bool:
	if DungeonWorldScript.dungeon_at(world) != "":
		return true
	var rect: Rect2 = GameManager.get_camera_world_rect()
	if rect.size == Vector2.ZERO:
		return false
	return not rect.grow(OUTSIDE_MARGIN).has_point(world)


const SPECTATE_SNAP_DIST := 1500.0


static func spectate_follow(cam: Camera2D, target: Vector2, max_step: float) -> void:
	if cam.global_position.distance_to(target) > SPECTATE_SNAP_DIST:
		cam.global_position = target
		cam.reset_smoothing()
		cam.reset_physics_interpolation()
		return
	cam.global_position = cam.global_position.move_toward(target, max_step)
