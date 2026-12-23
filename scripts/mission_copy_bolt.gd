extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")
const SPEED := 340.0
const HIT_RADIUS := 20.0
const WALL_PAD := 4.0
const COLOR := Color(0.75, 0.25, 0.85, 1.0)
const CORE_COLOR := Color(0.95, 0.8, 1.0, 1.0)

var _damage: float = 1.0
var _source: Node2D = null
var _traveled: float = 0.0
var _total_dist: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _cosmetic: bool = false
var _speed: float = SPEED
var _visual: Dictionary = {}
var _visual_clone: Node2D = null
var _impacting: bool = false

const VISUAL_CHAR_SCALE := 0.5


func setup(from_pos: Vector2, to_pos: Vector2, damage: float, source: Node2D, cosmetic: bool = false, visual: Dictionary = {}) -> void:
	position = from_pos
	_damage = damage
	_source = source
	_cosmetic = cosmetic
	_visual = visual
	_speed = maxf(float(visual.get("speed", SPEED)), 1.0) if not visual.is_empty() else SPEED
	_total_dist = from_pos.distance_to(to_pos)
	_dir = (to_pos - from_pos).normalized() if _total_dist > 0.001 else Vector2.RIGHT
	rotation = _dir.angle()
	z_index = 8


func _ready() -> void:
	var clone: Node2D = null
	if _visual.get("proj") is PackedScene:
		clone = make_visual(_visual["proj"], float(_visual.get("scale", 1.0)), float(_visual.get("rot", 0.0)))
	if clone != null:
		_visual_clone = clone
		add_child(clone)
	else:
		var rect := ColorRect.new()
		rect.color = COLOR
		rect.size = Vector2(10, 6)
		rect.position = Vector2(-5, -3)
		add_child(rect)
		var core := ColorRect.new()
		core.color = CORE_COLOR
		core.size = Vector2(4, 2)
		core.position = Vector2(0, -1)
		add_child(core)
	EnemyTime.wait(get_tree(), 3.0).timeout.connect(func(): if is_instance_valid(self): queue_free())


static func make_visual(scene: PackedScene, scale_mult: float, rot_offset: float) -> Node2D:
	var v: Node = scene.instantiate()
	if not (v is Node2D):
		v.free()
		return null
	v.set_script(null)
	for c: Node in v.get_children():
		if c is CollisionShape2D or c is CollisionPolygon2D or c is AudioStreamPlayer or c is AudioStreamPlayer2D:
			v.remove_child(c)
			c.free()
		elif c is AnimatedSprite2D and (c as AnimatedSprite2D).sprite_frames != null:
			(c as AnimatedSprite2D).play()
	if v is Area2D:
		(v as Area2D).monitoring = false
		(v as Area2D).monitorable = false
	var n2d: Node2D = v as Node2D
	n2d.scale *= scale_mult * VISUAL_CHAR_SCALE
	n2d.rotation = rot_offset
	return n2d


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	var step: float = _speed * delta
	_traveled += step
	var prev_pos: Vector2 = global_position
	position += _dir * step
	if _impacting:
		return
	var pw: Node2D = PembeWall.absorbing_wall(get_tree(), prev_pos, global_position, WALL_PAD)
	if pw != null:
		PembeWall.absorb_shot(pw, self, _damage, not _cosmetic)
		_play_impact(global_position)
		return
	if GameManager.is_position_in_merchant_zone(global_position):
		queue_free()
		return
	var victim: Node = _touching_player()
	if victim:
		if not _cosmetic and victim.has_method("take_damage"):
			victim.take_damage(_damage, _source if is_instance_valid(_source) else null)
		_play_impact((victim as Node2D).global_position)
		return
	if _traveled >= _total_dist or GameManager.is_position_blocked_by_forest(global_position):
		queue_free()


func _touching_player() -> Node:
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(p) or p.get("is_dead") == true or p.get("is_downed") == true:
				continue
			if GameManager.is_position_in_merchant_zone((p as Node2D).global_position):
				continue
			if (p as Node2D).global_position.distance_to(global_position) <= HIT_RADIUS:
				return p
	return null


func _play_impact(at: Vector2) -> void:
	var imp: Dictionary = _visual.get("impact", {})
	if imp.get("scene") is PackedScene:
		var group: StringName = &""
		var max_alive: int = int(imp.get("max_alive", 0))
		var scene: PackedScene = imp["scene"]
		if max_alive > 0:
			group = StringName("impact_fx_" + scene.resource_path.get_file())
		if group == &"" or get_tree().get_node_count_in_group(group) < max_alive:
			var fx: Node = scene.instantiate()
			get_tree().current_scene.add_child(fx)
			if group != &"":
				fx.add_to_group(group)
			if fx is Node2D:
				var fx2d: Node2D = fx as Node2D
				var sc: float = float(imp.get("scale", 1.0))
				if sc != 1.0:
					fx2d.scale *= sc
				fx2d.global_position = at + Vector2(imp.get("offset", Vector2.ZERO))
				if bool(imp.get("face", false)):
					fx2d.rotation = _dir.angle()
	var sounds: Array = imp.get("sounds", [])
	if not sounds.is_empty() and not NetworkManager.should_throttle("projectile_impact_sound", 0.025):
		var snd := AudioStreamPlayer2D.new()
		snd.stream = sounds[randi_range(0, sounds.size() - 1)]
		snd.volume_db = float(imp.get("db", -8.79))
		snd.pitch_scale = randf_range(0.92, 1.08)
		snd.max_distance = 1500.0
		get_tree().current_scene.add_child(snd)
		snd.global_position = at
		snd.play()
		snd.finished.connect(snd.queue_free)
	var spr: AnimatedSprite2D = _impact_sprite()
	if spr == null:
		queue_free()
		return
	_impacting = true
	global_position = at
	spr.animation_finished.connect(queue_free)
	spr.play("impact")


func _impact_sprite() -> AnimatedSprite2D:
	if _visual_clone == null or not is_instance_valid(_visual_clone):
		return null
	var nodes: Array = [_visual_clone]
	nodes.append_array(_visual_clone.get_children())
	for c in nodes:
		if c is AnimatedSprite2D and (c as AnimatedSprite2D).sprite_frames != null 				and (c as AnimatedSprite2D).sprite_frames.has_animation("impact"):
			return c as AnimatedSprite2D
	return null
