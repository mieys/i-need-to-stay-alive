extends Node2D


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const BoltScript: GDScript = preload("res://scripts/fx_kelebek_beam.gd")
const FRAMES: SpriteFrames = preload("res://assets/pets/savas_kusu/savas_kusu_frames.tres")
const BirdPerchScript := preload("res://scripts/bird_perch.gd")

const HOVER_ART_Y := 8.0
const HOVER_ART_SIDE := 20.0
const PetFollowScript := preload("res://scripts/pet_follow.gd")
const SNAP_DIST := 240.0
const BOB_PERIOD := 1.0
const MAX_BOLTS := 24
const NET_SHOT_INTERVAL := 0.12
const NET_HEARTBEAT := 8.0
const FLY_COLS: Array[int] = [0, 1, 2, 1]
const HEAD_TOP := {
	&"fly_down": [Vector2(0.5, -13.5), Vector2(0.5, -12.5), Vector2(0.5, -11.5)],
	&"fly_up": [Vector2(0.5, -11.5), Vector2(0.5, -10.5), Vector2(0.5, -8.5)],
	&"fly_side": [Vector2(5.5, -6.5), Vector2(4.5, -7.5), Vector2(3.5, -9.5)],
}

var owner_body: Node2D = null
var char_anim: AnimatedSprite2D = null
var is_puppet: bool = false
var _vel: Vector2 = Vector2.ZERO
var _follow = PetFollowScript.new()
var _perch = BirdPerchScript.new()
var _foot_mark: Node2D = null
var _dir: String = "down"

var _sprite: AnimatedSprite2D = null
var _side: float = 1.0
var _t: float = 0.0
var _bolts: int = 0
var _net_shot_cd: float = 0.0
var _net_idle: float = NET_HEARTBEAT - 1.0


func setup(body: Node2D, anim_src: AnimatedSprite2D, puppet: bool) -> void:
	owner_body = body
	char_anim = anim_src
	is_puppet = puppet
	name = "KelebekRuhu"
	top_level = true
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * PetCatalog.visual_scale("kelebek")
	_foot_mark = BirdPerchScript.host_visual(self, body, _sprite)
	_sprite.play(&"fly_down")
	global_scale = char_anim.global_scale
	global_position = _hover_global()


func _process(delta: float) -> void:
	if not is_instance_valid(owner_body) or not is_instance_valid(char_anim):
		return
	_t += delta
	var facing: String = CharAnim.dir_of(String(char_anim.animation))
	if facing == "left":
		_side = 1.0
	elif facing == "right":
		_side = -1.0
	if not is_puppet and _perch.tick(owner_body, get_tree(), delta):
		_broadcast_perch()
	global_scale = char_anim.global_scale
	_move(delta)
	_face(facing)
	if not is_puppet:
		_net_shot_cd = maxf(0.0, _net_shot_cd - delta)
		_net_idle += delta
		if _net_idle >= NET_HEARTBEAT:
			_broadcast(Vector2.ZERO, false)
			if _perch.wants_head():
				_broadcast_perch()


func _move(delta: float) -> void:
	var head: bool = _perch.wants_head()
	var dest: Vector2 = BirdPerchScript.head_global(owner_body, char_anim) if head else _hover_global()
	if _perch.state == BirdPerchScript.SAT:
		global_position = dest
		_vel = Vector2.ZERO
	elif global_position.distance_to(dest) > SNAP_DIST:
		global_position = dest
		_vel = Vector2.ZERO
	else:
		var st: Array = PetFollowScript.spring_step(global_position, _vel, dest + (Vector2.ZERO if head else _follow.drift(_t)), delta)
		global_position = st[0]
		_vel = st[1]
		if head:
			_perch.arrive(global_position.distance_to(dest), absf(global_scale.x))
			if _perch.state == BirdPerchScript.SAT:
				global_position = dest
				_vel = Vector2.ZERO
	if _perch.state == BirdPerchScript.SAT:
		_sprite.position.y = BirdPerchScript.sit_sprite_y(_dir, _sprite.scale.x)
	else:
		_sprite.position.y = roundf(sin(_t * TAU / BOB_PERIOD))
	_place_depth(dest)


func _place_depth(dest: Vector2) -> void:
	if _foot_mark != null:
		BirdPerchScript.place_foot_mark(_foot_mark, owner_body, self, dest)


func perch_state() -> int:
	return _perch.state


func set_perch_remote(perch: bool) -> void:
	_perch.set_remote(perch)


func _broadcast_perch() -> void:
	if is_puppet or not NetworkManager.net_active(self):
		return
	NetworkManager.broadcast_pet_perch.rpc(multiplayer.get_unique_id(), "kelebek", _perch.wants_head())


func _hover_global() -> Vector2:
	var art := Vector2(24.0 + _side * HOVER_ART_SIDE, HOVER_ART_Y)
	return owner_body.to_global(char_anim.transform * (art - Vector2(24.0, 24.0) + char_anim.offset))


func _face(facing: String) -> void:
	_dir = "up" if facing == "up" else ("side" if (facing == "left" or facing == "right") else "down")
	var want := StringName(("perch_" if _perch.state == BirdPerchScript.SAT else "fly_") + _dir)
	_sprite.flip_h = facing == "left"
	if _sprite.animation != want:
		var f: int = _sprite.frame
		var p: float = _sprite.frame_progress
		_sprite.play(want)
		_sprite.set_frame_and_progress(f, p)


func muzzle() -> Vector2:
	return to_global(_sprite.position + head_top(_sprite.animation, _sprite.frame, _sprite.flip_h) * _sprite.scale.x)


static func head_top(anim: StringName, frame: int, flip: bool) -> Vector2:
	var tops: Array = HEAD_TOP.get(anim, HEAD_TOP[&"fly_down"])
	var p: Vector2 = tops[FLY_COLS[clampi(frame, 0, FLY_COLS.size() - 1)]]
	if flip:
		p.x = -p.x
	return p


func fire_at(target: Node2D) -> void:
	if is_puppet or not is_instance_valid(target) or HouseSiege.muted(owner_body, self) or HideBrushScript.is_hidden(owner_body):
		return
	if is_instance_valid(owner_body) and owner_body.has_method("is_safe_zone_frozen") and owner_body.is_safe_zone_frozen():
		return
	if _perch.notify_fight():
		_broadcast_perch()
	if _bolts >= MAX_BOLTS:
		_deal(target)
		return
	_spawn_bolt(target, target.global_position, _deal)
	if _net_shot_cd <= 0.0:
		_net_shot_cd = NET_SHOT_INTERVAL
		_broadcast(target.global_position, true)


func _deal(target: Node2D) -> void:
	if is_puppet or not is_instance_valid(target) or target.get("is_dead") == true or not target.has_method("take_damage"):
		return
	if not is_instance_valid(owner_body) or owner_body.get("is_dead") == true:
		return
	var dmg: float = shot_damage(target)
	if dmg <= 0.0:
		return
	BalanceLogScript.tag(&"s:kelebek_ruhu")
	target.take_damage(dmg, false)


static func shot_damage(target: Node) -> float:
	if not is_instance_valid(target) or not ("health" in target):
		return 0.0
	return maxf(0.0, float(target.get("health"))) * (PetCatalog.KELEBEK_BOSS_CURRENT_HP_PERCENT if is_big(target)
			else PetCatalog.KELEBEK_CURRENT_HP_PERCENT)


static func is_big(target: Node) -> bool:
	return Items.is_big_target(target)


func _broadcast(dest: Vector2, shot: bool) -> void:
	_net_idle = 0.0
	if is_puppet or not NetworkManager.net_active(self):
		return
	NetworkManager.broadcast_kelebek_ruhu.rpc(multiplayer.get_unique_id(), dest, shot)


func fire_visual(dest: Vector2) -> void:
	if _bolts < MAX_BOLTS:
		_spawn_bolt(null, dest, Callable())


func _spawn_bolt(target: Node2D, dest: Vector2, on_hit: Callable) -> void:
	var b: Node2D = BoltScript.new()
	add_child(b)
	_bolts += 1
	_sprite.z_index = b.z_index + 1
	b.tree_exiting.connect(_on_bolt_gone)
	b.source = self
	b.launch(muzzle(), target, dest, absf(global_scale.x), on_hit)


func _on_bolt_gone() -> void:
	_bolts = maxi(0, _bolts - 1)
	if _bolts == 0 and is_instance_valid(_sprite):
		_sprite.z_index = 0
