extends Node2D


const CharAnim := preload("res://scripts/char_anim.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const FxHealScript: GDScript = preload("res://scripts/fx_peri_heal.gd")
const FRAMES: SpriteFrames = preload("res://assets/pets/peri/peri_frames.tres")

const HOVER_ART_Y := 7.0
const HOVER_ART_SIDE := 21.0
const PetFollowScript := preload("res://scripts/pet_follow.gd")
const SNAP_DIST := 240.0
const BOB_PERIOD := 1.4
const NET_HEARTBEAT := 8.0
const WAND_ART := {"down": Vector2(4.5, -7.5), "up": Vector2(-5.5, -7.5), "side": Vector2(4.5, -4.5)}
const OWNER_FEET_ART_Y := 40.0
const OWNER_HEAD_ART_Y := 10.0
const CAST_LOOP_TIME := 0.9
const CAST_LOOP_NEAR := 9.0
const CAST_LOOP_HALF := 4.0

var owner_body: Node2D = null
var char_anim: AnimatedSprite2D = null
var is_puppet: bool = false
var _vel: Vector2 = Vector2.ZERO
var _base: Vector2 = Vector2.ZERO
var _loop_t: float = CAST_LOOP_TIME
var _follow = PetFollowScript.new()

var _sprite: AnimatedSprite2D = null
var _side: float = 1.0
var _t: float = 0.0
var _dir: String = "down"
var _casting: bool = false
var _cooldown: float = 0.0
var _net_idle: float = NET_HEARTBEAT - 1.0


func setup(body: Node2D, anim_src: AnimatedSprite2D, puppet: bool) -> void:
	owner_body = body
	char_anim = anim_src
	is_puppet = puppet
	name = "Peri"
	top_level = true
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.play(&"fly_down")
	global_scale = char_anim.global_scale
	_base = _hover_global()
	global_position = _base


func _process(delta: float) -> void:
	if not is_instance_valid(owner_body) or not is_instance_valid(char_anim):
		return
	_t += delta
	var facing: String = CharAnim.dir_of(String(char_anim.animation))
	if facing == "left":
		_side = 1.0
	elif facing == "right":
		_side = -1.0
	_face(facing)
	global_scale = char_anim.global_scale
	var dest: Vector2 = _hover_global()
	if _base.distance_to(dest) > SNAP_DIST:
		_base = dest
		_vel = Vector2.ZERO
	else:
		var st: Array = PetFollowScript.spring_step(_base, _vel, dest + _follow.drift(_t), delta)
		_base = st[0]
		_vel = st[1]
	global_position = _base
	if _loop_t < CAST_LOOP_TIME:
		_loop_t += delta
		var toward: Vector2 = owner_body.to_global(_owner_art_local(HOVER_ART_Y + 8.0)) - _base
		global_position += cast_loop_offset(_loop_t / CAST_LOOP_TIME, toward) * global_scale.x
	_sprite.position.y = roundf(sin(_t * TAU / BOB_PERIOD))
	if not is_puppet:
		process_heal(delta)
		_net_idle += delta
		if _net_idle >= NET_HEARTBEAT:
			_broadcast(false)


func _hover_global() -> Vector2:
	var art := Vector2(24.0 + _side * HOVER_ART_SIDE, HOVER_ART_Y)
	return owner_body.to_global(char_anim.transform * (art - Vector2(24.0, 24.0) + char_anim.offset))


func _face(facing: String) -> void:
	_dir = "up" if facing == "up" else ("side" if (facing == "left" or facing == "right") else "down")
	_sprite.flip_h = facing == "left"
	var want := StringName(("cast_" if _casting else "fly_") + _dir)
	if _sprite.animation != want:
		var f: int = _sprite.frame
		var p: float = _sprite.frame_progress
		_sprite.play(want)
		_sprite.set_frame_and_progress(f, p)


func _on_animation_finished() -> void:
	if _casting:
		_casting = false
		_sprite.play(StringName("fly_" + _dir))


func _play_cast() -> void:
	_casting = true
	_loop_t = 0.0
	_sprite.play(StringName("cast_" + _dir))
	if not is_instance_valid(owner_body) or not is_instance_valid(char_anim):
		return
	var fx: Node2D = FxHealScript.new()
	fx.name = "PeriHealFx"
	var u: float = global_scale.x / maxf(0.001, owner_body.global_scale.x)
	fx.setup(owner_body.to_local(wand_global()), _owner_art_local(OWNER_FEET_ART_Y), _owner_art_local(OWNER_HEAD_ART_Y), u)
	owner_body.add_child(fx, true)


static func cast_loop_offset(q: float, toward: Vector2) -> Vector2:
	if q <= 0.0 or q >= 1.0 or toward.length_squared() < 0.0001:
		return Vector2.ZERO
	var dir: Vector2 = toward.normalized()
	var up := Vector2(dir.y, -dir.x)
	if up.y > 0.0:
		up = -up
	return dir * CAST_LOOP_NEAR * (1.0 - cos(q * TAU)) * 0.5 - up * CAST_LOOP_HALF * sin(q * TAU)


func wand_global() -> Vector2:
	var w: Vector2 = WAND_ART[_dir]
	if _sprite.flip_h:
		w.x = -w.x
	return to_global(_sprite.position + w)


func _owner_art_local(art_y: float) -> Vector2:
	return char_anim.transform * (Vector2(0.0, art_y - 24.0) + char_anim.offset)


func process_heal(delta: float) -> void:
	if owner_frozen():
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown > 0.0 or is_puppet or not owner_needs_heal():
		return
	_cooldown = PetCatalog.PERI_HEAL_INTERVAL
	owner_body.heal(heal_amount(), true, &"s:evcil_peri")
	_play_cast()
	_broadcast(true)


func owner_frozen() -> bool:
	return is_instance_valid(owner_body) and owner_body.has_method("is_safe_zone_frozen") and owner_body.is_safe_zone_frozen()


func owner_needs_heal() -> bool:
	if not is_instance_valid(owner_body) or not owner_body.has_method("heal"):
		return false
	if owner_body.get("is_dead") == true or owner_body.get("is_downed") == true:
		return false
	return float(owner_body.get("health")) < float(owner_body.get("max_health"))


func heal_amount() -> float:
	return maxf(maxf(1.0, float(owner_body.get("damage_bonus"))) * PetCatalog.PERI_HEAL_RATIO,
			float(owner_body.get("max_health")) * PetCatalog.PERI_HEAL_MAX_HP_RATIO)


func _broadcast(cast: bool) -> void:
	_net_idle = 0.0
	if is_puppet or not NetworkManager.is_multiplayer_active:
		return
	NetworkManager.broadcast_peri.rpc(multiplayer.get_unique_id(), cast)


func play_cast_visual() -> void:
	_play_cast()
