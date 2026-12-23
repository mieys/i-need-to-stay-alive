extends Node2D


const CharAnim := preload("res://scripts/char_anim.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const FxHealScript: GDScript = preload("res://scripts/fx_peri_heal.gd")
const FRAMES: SpriteFrames = preload("res://assets/pets/metanet_kusu/metanet_kusu_frames.tres")
const GLOW_SHADER: Shader = preload("res://shaders/pet_body_glow.gdshader")
const BirdPerchScript := preload("res://scripts/bird_perch.gd")

const HOVER_ART_Y := 7.0
const HOVER_ART_SIDE := 21.0
const PetFollowScript := preload("res://scripts/pet_follow.gd")
const SNAP_DIST := 240.0
const BOB_PERIOD := 1.4
const NET_HEARTBEAT := 8.0
const OWNER_FEET_ART_Y := 40.0
const OWNER_HEAD_ART_Y := 10.0
const GLOW_TIME := 1.0
const GLOW_RISE := 0.18
const GLOW_HOLD := 0.55
const GLOW_COLOR := Color(0.8, 1.0, 0.82)

var owner_body: Node2D = null
var char_anim: AnimatedSprite2D = null
var is_puppet: bool = false
var _vel: Vector2 = Vector2.ZERO
var _follow = PetFollowScript.new()
var _perch = BirdPerchScript.new()
var _foot_mark: Node2D = null

var _sprite: AnimatedSprite2D = null
var _glow: AnimatedSprite2D = null
var _glow_mat: ShaderMaterial = null
var _glow_t: float = GLOW_TIME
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
	_sprite.scale = Vector2.ONE * PetCatalog.visual_scale("peri")
	_foot_mark = BirdPerchScript.host_visual(self, body, _sprite)
	_sprite.play(&"fly_down")
	_glow = AnimatedSprite2D.new()
	_glow.name = "Glow"
	_glow.sprite_frames = FRAMES
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = GLOW_SHADER
	_glow_mat.set_shader_parameter(&"glow", GLOW_COLOR)
	_glow_mat.set_shader_parameter(&"amount", 0.0)
	_glow.material = _glow_mat
	_glow.visible = false
	_sprite.add_child(_glow)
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
	_update_glow(delta)
	if not is_puppet:
		process_heal(delta)
		_net_idle += delta
		if _net_idle >= NET_HEARTBEAT:
			_broadcast(false)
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
	NetworkManager.broadcast_pet_perch.rpc(multiplayer.get_unique_id(), "peri", _perch.wants_head())


func _hover_global() -> Vector2:
	var art := Vector2(24.0 + _side * HOVER_ART_SIDE, HOVER_ART_Y)
	return owner_body.to_global(char_anim.transform * (art - Vector2(24.0, 24.0) + char_anim.offset))


func _face(facing: String) -> void:
	_dir = "up" if facing == "up" else ("side" if (facing == "left" or facing == "right") else "down")
	_sprite.flip_h = facing == "left"
	var want := StringName(("perch_" if _perch.state == BirdPerchScript.SAT else "fly_") + _dir)
	if _sprite.animation != want:
		var f: int = _sprite.frame
		var p: float = _sprite.frame_progress
		_sprite.play(want)
		_sprite.set_frame_and_progress(f, p)


static func glow_amount(t: float) -> float:
	if t <= 0.0 or t >= GLOW_TIME:
		return 0.0
	if t < GLOW_RISE:
		return t / GLOW_RISE
	if t < GLOW_HOLD:
		return 0.85 + 0.15 * cos((t - GLOW_RISE) * 18.0)
	return 0.85 * (1.0 - (t - GLOW_HOLD) / (GLOW_TIME - GLOW_HOLD))


func _update_glow(delta: float) -> void:
	if _glow_t >= GLOW_TIME:
		_casting = false
		_glow.visible = false
		return
	_glow_t += delta
	var a: float = glow_amount(_glow_t)
	_glow.visible = a > 0.0
	_glow.animation = _sprite.animation
	_glow.frame = _sprite.frame
	_glow.flip_h = _sprite.flip_h
	_glow_mat.set_shader_parameter(&"amount", a)


func _play_cast() -> void:
	_casting = true
	_glow_t = 0.0
	if not is_instance_valid(owner_body) or not is_instance_valid(char_anim):
		return
	var fx: Node2D = FxHealScript.new()
	fx.name = "PeriHealFx"
	var u: float = global_scale.x / maxf(0.001, owner_body.global_scale.x)
	fx.setup(owner_body.to_local(body_global()), _owner_art_local(OWNER_FEET_ART_Y), _owner_art_local(OWNER_HEAD_ART_Y), u)
	fx.source = self
	fx.src_scale = _sprite.scale.x
	owner_body.add_child(fx, true)


func body_global() -> Vector2:
	return to_global(_sprite.position)


func _owner_art_local(art_y: float) -> Vector2:
	return char_anim.transform * (Vector2(0.0, art_y - 24.0) + char_anim.offset)


func process_heal(delta: float) -> void:
	if owner_frozen():
		return
	_cooldown = maxf(0.0, _cooldown - delta * PetCatalog.cd_rate(owner_body))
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
	if is_puppet or not NetworkManager.net_active(self):
		return
	NetworkManager.broadcast_peri.rpc(multiplayer.get_unique_id(), cast)


func play_cast_visual() -> void:
	_play_cast()
