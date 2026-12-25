extends Node2D


const WeaponTip := preload("res://scripts/weapon_tip.gd")
const EnchantLayer := preload("res://scripts/enchant_layer.gd")
const TEXEL := 1.212
const DIR := "res://assets/fx/enchant/"
const FADE := 0.25
const LOOP_SFX_DB := -9.0
const LOOP_SFX_FADE_IN := 0.08
const SAFETY := 12.0

static var _frames_cache: Dictionary = {}
const GLOW := {
	"spray_fire": [Color(1.0, 0.55, 0.2), 0.85, 0.7, 70.0], "spray_ice": [Color(0.55, 0.85, 1.0), 0.8, 0.7, 70.0],
	"flame_fire": [Color(1.0, 0.55, 0.2), 0.85, 0.7, 51.0], "flame_ice": [Color(0.55, 0.85, 1.0), 0.8, 0.7, 51.0],
	"flame_shower_fire": [Color(1.0, 0.55, 0.2), 0.85, 0.7, 137.0], "flame_shower_ice": [Color(0.55, 0.85, 1.0), 0.8, 0.7, 137.0],
	"flame_shower_fire_big": [Color(1.0, 0.55, 0.2), 0.85, 0.6, 201.0], "flame_shower_ice_big": [Color(0.55, 0.85, 1.0), 0.8, 0.6, 201.0],
	"flamethrower_fire": [Color(1.0, 0.55, 0.2), 0.85, 0.55, 177.0], "flamethrower_ice": [Color(0.55, 0.85, 1.0), 0.8, 0.55, 177.0],
	"spray_fire_big": [Color(1.0, 0.55, 0.2), 0.85, 0.7, 140.0], "spray_ice_big": [Color(0.55, 0.85, 1.0), 0.8, 0.7, 140.0],
	"lava_pool": [Color(1.0, 0.5, 0.18), 0.85, 1.5], "frost_ground": [Color(0.55, 0.85, 1.0), 0.75, 1.4],
	"radiation": [Color(0.7, 1.0, 0.35), 0.85, 1.5], "void_hole": [Color(0.7, 0.45, 1.0), 0.75, 1.3],
	"void_collapse": [Color(0.75, 0.5, 1.0), 0.9, 1.3], "zeus_burst": [Color(1.0, 0.95, 0.5), 0.9, 1.5],
	"trail_pop_fire": [Color(1.0, 0.55, 0.2), 0.9, 1.5], "trail_pop_volt": [Color(1.0, 0.95, 0.5), 0.9, 1.5],
	"mushroom": [Color(1.0, 0.6, 0.25), 0.95, 1.0], "fault_blast": [Color(1.0, 0.5, 0.18), 0.9, 1.1],
	"crack_x": [Color(1.0, 0.55, 0.2), 0.8, 1.4], "mini_pop": [Color(1.0, 0.7, 0.35), 0.85, 1.4],
	"mini_fw": [Color(1.0, 0.6, 0.25), 0.7, 3.5], "cosmic_blast": [Color(0.75, 0.5, 1.0), 0.85, 1.0],
	"charged_shock": [Color(1.0, 0.8, 0.5), 0.8, 0.9], "kinetic_blast": [Color(1.0, 0.9, 0.45), 0.75, 1.0],
	"cosmic_disk": [Color(0.7, 0.45, 1.0), 0.75, 1.1], "astral_orb": [Color(0.8, 0.55, 1.0), 0.75, 3.5],
	"heal_orb": [Color(0.55, 1.0, 0.5), 0.7, 3.5], "crystal_ice": [Color(0.55, 0.85, 1.0), 0.7, 2.2],
	"crystal_arcane": [Color(0.8, 0.55, 1.0), 0.7, 2.2], "crystal_ice_shard": [Color(0.55, 0.85, 1.0), 0.65, 3.0],
	"crystal_arcane_shard": [Color(0.8, 0.55, 1.0), 0.65, 3.0], "crystal_burst": [Color(0.55, 0.85, 1.0), 0.8, 1.5],
	"execute_mark": [Color(1.0, 0.35, 0.3), 0.7, 1.5], "bounce_spark": [Color(1.0, 0.9, 0.5), 0.65, 2.5],
	"shade_slash": [Color(0.7, 0.45, 1.0), 0.6, 1.4], "spin_slash": [Color(0.95, 0.95, 1.0), 0.35, 0.9],
	"vortex": [Color(0.9, 0.95, 1.0), 0.4, 1.0],
	"rainbow_dazzle": [Color(1.0, 0.95, 0.85), 0.8, 0.8],
	"kb_ates": [Color(1.0, 0.6, 0.25), 0.85, 1.2], "kb_ates_s": [Color(1.0, 0.6, 0.25), 0.8, 1.3],
	"kb_mor": [Color(0.75, 0.5, 1.0), 0.85, 1.2], "kb_mor_s": [Color(0.75, 0.5, 1.0), 0.8, 1.3],
	"kb_volt": [Color(1.0, 0.95, 0.6), 0.9, 1.2], "kb_isik": [Color(1.0, 0.92, 0.65), 0.85, 1.3],
	"kara_gunes_open": [Color(0.94, 0.44, 1.0), 0.8, 0.5], "kara_gunes_pop": [Color(0.94, 0.44, 1.0), 0.95, 0.85],
	"void_rift_open": [Color(0.94, 0.44, 1.0), 0.55, 0.6], "void_rift_pop_45": [Color(0.94, 0.44, 1.0), 0.85, 0.9],
	"void_rift_pop_60": [Color(0.94, 0.44, 1.0), 0.85, 0.9],
	"buz_patlama_52": [Color(0.55, 0.88, 1.0), 0.5, 0.9], "buz_donma_52": [Color(0.6, 0.92, 1.0), 0.65, 0.9],
	"buz_patlama_70": [Color(0.55, 0.88, 1.0), 0.5, 0.9], "buz_donma_70": [Color(0.6, 0.92, 1.0), 0.65, 0.9],
	"buz_patlama_88": [Color(0.55, 0.88, 1.0), 0.5, 0.9], "buz_donma_88": [Color(0.6, 0.92, 1.0), 0.65, 0.9],
}

const GROUND_SHEETS := {"zehir_sivi": 0.5}

var sheet: String = ""
var loop_sfx: String = ""
var sfx_db: float = LOOP_SFX_DB
var _sfx: AudioStreamPlayer2D = null
var turn_sfx: Array = []
var turn_sfx_db: float = 0.0
var _turn_rate: float = 0.0
var _turn_cd: float = 0.0
var _turn_armed: bool = true
var _turn_last_rot: float = 0.0
const TURN_RATE_FIRE := 3.0
const TURN_RATE_REARM := 1.2
const TURN_RATE_FULL := 9.0
const TURN_COOLDOWN := 0.45
var loop_time: float = 0.0
var sprite_scale: Vector2 = Vector2.ONE
var sprite_offset: Vector2 = Vector2.ZERO
var ground: bool = false
var glow_color: Color = Color.WHITE
var glow_radius: float = 30.0
var glow_energy: float = 1.0
var night_glow_off: bool = true
var _glow_size: float = 1.0
var _glow_cone_px: float = 0.0
var flip_left: bool = false
var _flipped: bool = false
var bright: float = 1.0
var _ending: bool = false
const FLIP_EPS := 0.15
const FlameBend := preload("res://scripts/weapon_traits/flame_bend.gd")
const FlameShape := preload("res://scripts/weapon_traits/flamethrower_shape.gd")
const BEND_SHADER := preload("res://shaders/flame_bend.gdshader")
var bend_len: float = 0.0
var _bend: RefCounted = null
var _bend_spr: Sprite2D = null
static var _bend_quads: Dictionary = {}

var follow_icon: Sprite2D = null
var follow_fwd_deg: float = 0.0
var _world_rot: float = 0.0
var follow_aim: bool = false
var aim_rot_offset: float = 0.0
var follow_world: bool = false
var _follow_holder: Node2D = null
const PhysicsInterp := preload("res://scripts/physics_interp.gd")

var _spr: AnimatedSprite2D = null
var _t: float = 0.0

static var _live: Dictionary = {}
const MAX_ONESHOT := 40
static var _oneshots: int = 0
var _counted: bool = false
const ROT_SMOOTH := 14.0
var key: String = ""
var ally_alpha: float = 1.0
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
var _target_rot: float = 0.0


static func frames(name: String) -> SpriteFrames:
	if not _frames_cache.has(name):
		var path: String = DIR + name + "_frames.tres"
		_frames_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _frames_cache[name]


static func is_oneshot(data: Dictionary) -> bool:
	return str(data.get("key", "")) == "" and not data.has("follow_slot") and float(data.get("loop_time", 0.0)) <= 0.0


static func over_budget(data: Dictionary) -> bool:
	return is_oneshot(data) and _oneshots >= MAX_ONESHOT


static func reset_budget() -> void:
	_oneshots = 0


static func live_oneshots() -> int:
	return _oneshots


static func spawn(tree: SceneTree, pos: Vector2, data: Dictionary) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	if over_budget(data):
		return null
	var k: String = str(data.get("key", ""))
	if k != "":
		var live = _live.get(k)
		if is_instance_valid(live) and data.has("follow_slot") and live.get("follow_icon") == null:
			live.queue_free()
			_live.erase(k)
		elif is_instance_valid(live) and not live.is_queued_for_deletion():
			live.call("_refresh", pos, data)
			return live
	var n: Node2D = (load("res://scripts/fx_enchant_sprite.gd") as GDScript).new()
	n.sheet = str(data.get("sheet", ""))
	n.loop_sfx = str(data.get("loop_sfx", ""))
	n.sfx_db = float(data.get("sfx_db", LOOP_SFX_DB))
	n.turn_sfx = Array(data.get("turn_sfx", []))
	n.turn_sfx_db = float(data.get("turn_sfx_db", 0.0))
	n.loop_time = float(data.get("loop_time", 0.0))
	var sc: Variant = data.get("scale", 1.0)
	n.sprite_scale = sc if sc is Vector2 else Vector2.ONE * float(sc)
	n.sprite_offset = Vector2(data.get("offset", Vector2.ZERO))
	n.ground = bool(data.get("ground", false))
	n.flip_left = bool(data.get("flip_left", false))
	n.bright = float(data.get("bright", 1.0))
	n.bend_len = float(data.get("bend_len", 0.0))
	n.rotation = float(data.get("rot", 0.0))
	n._target_rot = n.rotation
	if k != "":
		n.key = k
		_live[k] = n
	if is_oneshot(data):
		n._counted = true
		_oneshots += 1
	if GLOW.has(n.sheet):
		var g: Array = GLOW[n.sheet]
		n.night_glow_off = false
		n.glow_color = g[0]
		n.glow_energy = float(g[1])
		n._glow_size = float(g[2])
		n._glow_cone_px = float(g[3]) if g.size() > 3 else 0.0
	n.z_index = mini(int(data.get("z", EnchantLayer.Z)), EnchantLayer.Z)
	if GROUND_SHEETS.has(n.sheet):
		n.ground = true
		n.z_index = 0
	if data.has("follow_slot"):
		n.z_index = int(data.get("z", 2))
		var info: Array = weapon_icon_info(tree, int(data.get("follow_peer", 0)), int(data["follow_slot"]))
		if info.size() == 2 and is_instance_valid(info[0]) and (info[0] as Node).get_parent() is Node2D:
			n.follow_icon = info[0]
			n.follow_fwd_deg = float(info[1])
			n._world_rot = n.rotation
			n.follow_aim = bool(data.get("follow_aim", false))
			n.aim_rot_offset = float(data.get("rot_offset", 0.0))
			var fpeer: int = int(data.get("follow_peer", 0))
			if fpeer > 0 and NetworkManager.net_active(tree.current_scene) and tree.root.multiplayer.has_multiplayer_peer() \
					and fpeer != tree.root.multiplayer.get_unique_id():
				n.ally_alpha = AllyFxDensity.mult_for(n, NetworkManager._find_remote_player(fpeer))
			if bool(data.get("under", false)):
				n.follow_world = true
				n.z_index = EnchantLayer.Z
				n._follow_holder = _interp_holder(info[0])
				tree.current_scene.add_child(n)
			else:
				(info[0] as Node).get_parent().add_child(n)
			n._follow_update()
			return n
	n.position = pos
	tree.current_scene.add_child(n)
	n.global_position = pos
	if str(data.get("sfx", "")) != "":
		_play_oneshot_sfx(tree, pos, str(data["sfx"]), float(data.get("sfx_db", LOOP_SFX_DB)), float(data.get("sfx_pitch", 1.0)))
	return n


static var _sfx_cache: Dictionary = {}


static func _play_oneshot_sfx(tree: SceneTree, pos: Vector2, path: String, db: float, pitch: float) -> void:
	if NetworkManager.should_throttle("enchant_sprite_sfx_" + path, 0.04):
		return
	if not _sfx_cache.has(path):
		_sfx_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var st: AudioStream = _sfx_cache[path]
	if st == null:
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = st
	s.volume_db = db
	s.pitch_scale = pitch * randf_range(0.95, 1.05)
	s.max_distance = 1500.0
	tree.current_scene.add_child(s)
	s.global_position = pos
	s.play()
	s.finished.connect(s.queue_free)


static func weapon_icon_info(tree: SceneTree, peer: int, slot: int) -> Array:
	var holder: Node = null
	var mp: MultiplayerAPI = tree.root.multiplayer
	var mine: bool = peer <= 0 or not NetworkManager.net_active(tree.current_scene) or (mp.has_multiplayer_peer() and peer == mp.get_unique_id())
	if mine:
		holder = tree.get_first_node_in_group("player")
	elif NetworkManager.has_method("_find_remote_player"):
		holder = NetworkManager._find_remote_player(peer)
	if holder == null or not holder.has_method("get_weapon_icon_info"):
		return []
	return holder.get_weapon_icon_info(slot)


func _refresh(pos: Vector2, data: Dictionary) -> void:
	_target_rot = float(data.get("rot", _target_rot))
	aim_rot_offset = float(data.get("rot_offset", aim_rot_offset))
	var sc: Variant = data.get("scale", 1.0)
	sprite_scale = sc if sc is Vector2 else Vector2.ONE * float(sc)
	if _spr:
		_spr.scale = sprite_scale * TEXEL
	if _bend_spr:
		_bend_spr.scale = sprite_scale * TEXEL
	sprite_offset = Vector2(data.get("offset", sprite_offset))
	bright = float(data.get("bright", 1.0))
	if _spr:
		_apply_flip()
	loop_time = _t + maxf(0.05, float(data.get("loop_time", loop_time - _t)))
	if follow_icon == null:
		global_position = pos


func _start_loop_sfx() -> void:
	var stream: AudioStream = load(loop_sfx)
	var intro: bool = stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED \
			and (stream as AudioStreamWAV).loop_begin > 0
	if stream is AudioStreamWAV and not intro:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		stream = wav
	_sfx = AudioStreamPlayer2D.new()
	_sfx.name = "LoopSfx"
	_sfx.stream = stream
	_sfx.volume_db = sfx_db - 30.0
	_sfx.max_distance = 1500.0
	add_child(_sfx)
	if intro:
		_sfx.play()
	else:
		_sfx.play(randf() * maxf(0.0, stream.get_length() - 0.1))
	_turn_last_rot = global_rotation if is_inside_tree() else rotation


static func turn_whoosh_due(rate: float, armed: bool, cooldown: float) -> bool:
	return armed and cooldown <= 0.0 and absf(rate) >= TURN_RATE_FIRE


func _update_turn(delta: float) -> void:
	if delta <= 0.0 or turn_sfx.is_empty():
		return
	var rot: float = global_rotation
	var raw: float = angle_difference(_turn_last_rot, rot) / delta
	_turn_last_rot = rot
	_turn_rate = lerpf(_turn_rate, raw, minf(1.0, delta * 20.0))
	_turn_cd = maxf(0.0, _turn_cd - delta)
	if absf(_turn_rate) < TURN_RATE_REARM:
		_turn_armed = true
	if turn_whoosh_due(_turn_rate, _turn_armed, _turn_cd):
		_turn_armed = false
		_turn_cd = TURN_COOLDOWN
		_play_turn_whoosh(clampf((absf(_turn_rate) - TURN_RATE_FIRE) / (TURN_RATE_FULL - TURN_RATE_FIRE), 0.0, 1.0))


func _play_turn_whoosh(strength: float) -> void:
	var path: String = str(turn_sfx[randi() % turn_sfx.size()])
	if not ResourceLoader.exists(path):
		return
	var host: Node = get_parent() if get_parent() != null else self
	var p := AudioStreamPlayer2D.new()
	p.name = "TurnSfx"
	p.stream = load(path)
	p.volume_db = turn_sfx_db + linear_to_db(0.55 + 0.45 * strength)
	p.pitch_scale = randf_range(0.94, 1.06)
	p.max_distance = 1500.0
	host.add_child(p)
	p.global_position = global_position
	p.finished.connect(p.queue_free)
	p.play()


func _set_sfx_level(a: float, delta: float) -> void:
	_update_turn(delta)
	_sfx.volume_db = sfx_db + linear_to_db(maxf(a, 0.001))


func _exit_tree() -> void:
	if key != "" and _live.get(key) == self:
		_live.erase(key)
	if _counted:
		_counted = false
		_oneshots = maxi(0, _oneshots - 1)


static func icon_aim_angle(icon: Sprite2D, forward_deg: float) -> float:
	var f: float = deg_to_rad(forward_deg)
	return icon.global_rotation + ((PI - f) if icon.flip_h else f)


static func _interp_holder(icon: Node) -> Node2D:
	var p: Node = icon.get_parent()
	while p != null:
		if p is Node2D and "_interp_prev_pos" in p:
			return p as Node2D
		p = p.get_parent()
	return null


func _follow_update() -> void:
	if not is_instance_valid(follow_icon):
		follow_icon = null
		return
	if follow_world:
		var tip: Vector2 = WeaponTip.tip_global(follow_icon, follow_fwd_deg)
		if is_instance_valid(_follow_holder):
			tip += PhysicsInterp.visual_position(_follow_holder) - _follow_holder.global_position
		global_position = tip
		if follow_aim:
			_world_rot = icon_aim_angle(follow_icon, follow_fwd_deg) + aim_rot_offset
		global_rotation = _world_rot
		return
	var par: Node2D = get_parent() as Node2D
	if par == null:
		return
	var gs: Vector2 = par.global_scale
	scale = Vector2(1.0 / maxf(absf(gs.x), 0.001), 1.0 / maxf(absf(gs.y), 0.001))
	position = WeaponTip.tip_in_parent(follow_icon, follow_fwd_deg)
	if follow_aim:
		_world_rot = icon_aim_angle(follow_icon, follow_fwd_deg) + aim_rot_offset
	global_rotation = _world_rot


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr = AnimatedSprite2D.new()
	_spr.name = "Sprite"
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.sprite_frames = frames(sheet)
	_spr.scale = sprite_scale * TEXEL
	_spr.offset = sprite_offset
	_spr.modulate.a = float(GROUND_SHEETS.get(sheet, 1.0))
	add_child(_spr)
	if _spr.sprite_frames == null:
		queue_free()
		return
	if loop_sfx != "" and loop_time > 0.0 and ResourceLoader.exists(loop_sfx) and DisplayServer.get_name() != "headless":
		_start_loop_sfx()
	if bend_len > 0.0:
		_setup_bend()
	_apply_flip()
	if loop_time > 0.0 and _spr.sprite_frames.has_animation(&"start"):
		_spr.play(&"start")
		_spr.animation_finished.connect(_on_anim_finished)
	elif loop_time > 0.0 and _spr.sprite_frames.has_animation(&"loop"):
		_spr.play(&"loop")
	elif _spr.sprite_frames.has_animation(&"play"):
		_spr.play(&"play")
		_spr.animation_finished.connect(queue_free)
	else:
		_spr.play(&"loop")
		if loop_time <= 0.0:
			loop_time = 1.0
	if not night_glow_off:
		var tex: Texture2D = _spr.sprite_frames.get_frame_texture(_spr.animation, 0)
		if tex:
			var vis_r: float = 0.5 * maxf(float(tex.get_width()), float(tex.get_height())) * TEXEL \
				* maxf(absf(sprite_scale.x), absf(sprite_scale.y))
			glow_radius = vis_r * _glow_size
	if ground:
		_place_on_ground.call_deferred()


func _apply_flip() -> void:
	if _spr == null:
		return
	if flip_left:
		var c: float = cos(global_rotation if is_inside_tree() else rotation)
		if c < -FLIP_EPS:
			_flipped = true
		elif c > FLIP_EPS:
			_flipped = false
	_spr.flip_v = _flipped
	_spr.offset = Vector2(sprite_offset.x, -sprite_offset.y if _flipped else sprite_offset.y)
	_spr.self_modulate = Color(bright, bright, bright, 1.0)
	if _bend_spr:
		_bend_spr.self_modulate = _spr.self_modulate


func _setup_bend() -> void:
	var tex: Texture2D = _spr.sprite_frames.get_frame_texture(_spr.animation if _spr.sprite_frames.has_animation(_spr.animation) else &"loop", 0)
	if not (tex is AtlasTexture):
		bend_len = 0.0
		return
	var at := tex as AtlasTexture
	var side: int = int(ceil(bend_len + 16.0)) * 2
	var quad: Texture2D = _bend_quads.get(side)
	if quad == null:
		var img: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		quad = ImageTexture.create_from_image(img)
		_bend_quads[side] = quad
	_bend_spr = Sprite2D.new()
	_bend_spr.name = "Bend"
	_bend_spr.texture = quad
	_bend_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bend_spr.scale = sprite_scale * TEXEL
	var mat := ShaderMaterial.new()
	mat.shader = BEND_SHADER
	mat.set_shader_parameter("sheet", at.atlas)
	mat.set_shader_parameter("sheet_size", Vector2(at.atlas.get_size()))
	mat.set_shader_parameter("nozzle", at.region.size * 0.5 - sprite_offset)
	mat.set_shader_parameter("quad_px", Vector2(side, side))
	mat.set_shader_parameter("flen", bend_len)
	_bend_spr.material = mat
	add_child(_bend_spr)
	_spr.visible = false
	_bend = FlameBend.new()
	_bend.call("reset", Time.get_ticks_msec() / 1000.0, global_rotation if is_inside_tree() else rotation)
	_update_bend()


func _update_bend() -> void:
	if _bend_spr == null or _spr == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	_bend.call("push", now, global_rotation)
	var mat := _bend_spr.material as ShaderMaterial
	var tex: Texture2D = _spr.sprite_frames.get_frame_texture(_spr.animation, _spr.frame)
	if tex is AtlasTexture:
		var r: Rect2 = (tex as AtlasTexture).region
		mat.set_shader_parameter("region", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	mat.set_shader_parameter("flip_y", -1.0 if _flipped else 1.0)
	mat.set_shader_parameter("bend", _bend.call("angles", now, bend_len))


func _on_anim_finished() -> void:
	if _spr == null:
		return
	if _ending:
		queue_free()
	elif _spr.animation == &"start" and _spr.sprite_frames.has_animation(&"loop"):
		_spr.play(&"loop")


func _begin_end() -> bool:
	if _ending:
		return true
	if _spr == null or not _spr.sprite_frames.has_animation(&"end"):
		return false
	_ending = true
	if key != "" and _live.get(key) == self:
		_live.erase(key)
	if not _spr.animation_finished.is_connected(_on_anim_finished):
		_spr.animation_finished.connect(_on_anim_finished)
	_spr.play(&"end")
	return true


func get_night_glow_energy() -> float:
	return glow_energy


func get_glow_segment() -> Array:
	if _spr == null or not is_instance_valid(_spr):
		return [global_position, global_position]
	if _bend_spr != null and _bend != null and _glow_cone_px > 0.0:
		return _bent_glow_path()
	if _glow_cone_px > 0.0:
		var dir: Vector2 = Vector2.from_angle(global_rotation)
		var along: float = _glow_cone_px * TEXEL * absf(sprite_scale.x)
		return [global_position + dir * along * 0.15, global_position + dir * along]
	var c: Vector2 = _spr.global_transform * _spr.offset
	return [c, c]


func _bent_glow_path() -> Array:
	var length: float = FlameShape.LENGTH
	var reach: float = length
	if _spr != null and _spr.animation == &"start":
		reach = minf(length, float(FlameShape.INTRO_REACH[clampi(_spr.frame, 0, FlameShape.INTRO_REACH.size() - 1)]))
	var bend: PackedFloat32Array = _bend.call("angles", Time.get_ticks_msec() / 1000.0, bend_len)
	var rot: float = global_rotation
	var fwd: Vector2 = Vector2.from_angle(rot)
	var side: Vector2 = Vector2(-fwd.y, fwd.x)
	var unit: float = TEXEL * absf(sprite_scale.x)
	var out: Array = []
	var from_x: float = reach * 0.12
	const POINTS := 9
	for i in POINTS:
		var x: float = lerpf(from_x, reach, float(i) / float(POINTS - 1))
		var band: Vector2 = FlameShape.band_at(x)
		var y: float = (band.x + band.y) * 0.5
		if _flipped:
			y = -y
		var p: Vector2 = Vector2(x, y).rotated(FlameBend.theta_at(bend, x, length))
		out.append(global_position + (fwd * p.x + side * p.y) * unit)
	return out


func _place_on_ground() -> void:
	var root: Node = get_tree().current_scene if is_inside_tree() else null
	if root == null or get_parent() != root:
		return
	var harita: Node = root.get_node_or_null("Harita")
	if harita:
		root.move_child(self, harita.get_index() + 1)


func _process(delta: float) -> void:
	_t += delta
	if key != "":
		var w: float = minf(1.0, delta * ROT_SMOOTH)
		if follow_icon != null:
			if not follow_aim:
				_world_rot = lerp_angle(_world_rot, _target_rot, w)
		else:
			rotation = lerp_angle(rotation, _target_rot, w)
	if follow_icon != null:
		_follow_update()
	if flip_left and _spr:
		_apply_flip()
	if _bend_spr:
		_update_bend()
	if _ending:
		modulate.a = ally_alpha
		if _sfx != null:
			_sfx.volume_db = maxf(-80.0, _sfx.volume_db - delta * 120.0)
		if _t >= loop_time + SAFETY:
			queue_free()
	elif loop_time > 0.0:
		var staged: bool = _spr != null and _spr.sprite_frames != null and _spr.sprite_frames.has_animation(&"end")
		if staged:
			modulate.a = ally_alpha
		else:
			modulate.a = clampf(minf(_t / 0.12, (loop_time - _t) / FADE), 0.0, 1.0) * ally_alpha
		if _sfx != null:
			var a: float = clampf(minf(_t / LOOP_SFX_FADE_IN, (loop_time - _t) / FADE), 0.0, 1.0)
			_set_sfx_level(a, delta)
		if _t >= loop_time and not _begin_end():
			queue_free()
	elif _t >= SAFETY:
		queue_free()
