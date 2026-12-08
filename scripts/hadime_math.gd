extends RefCounted


const CHAR_ID := 14
const Q_SKILL_ID := 46
const E_SKILL_ID := 47
const R_SKILL_ID := 48

const TEXEL := 1.212
const CHAR_TEXEL := 2.2368375 * EntityScale.SIZE

const Q_TARGET_RADIUS := 320.0
const Q_CURSE_INTERVAL := 1.0
const Q_CURSES_PER_VOLLEY := 3
const EVO_CURSE_VOLLEY_MULT := 2
const Q_FIRST_CURSE_DELAY := 0.3
const Q_DAMAGE_RATIO := 1.1
const Q_COST_RATIO := 0.5
const Q_COOLDOWN := 8.0
const Q_MOVE_MULT := 0.7
const Q_LIFT_ART_PX := 3.0
const Q_LIFT_BOB_ART_PX := 1.0
const Q_LIFT_BOB_SPEED := 2.4
const CURSE_RISE_TIME := 0.38
const CURSE_FALL_TIME := 0.3
const CURSE_APEX_HEIGHT := 48.0
const BOOK_OFFSETS := {
	"down": Vector2(0, -2), "up": Vector2(0, -6), "left": Vector2(-11, 0), "right": Vector2(11, 0),
}

const HOLE_DURATION := 6.0
const HOLE_COOLDOWN := 18.0
const HOLE_RADIUS := 110.0
const HOLE_DAMAGE_RATIO := 0.8
const HOLE_SHIELD_RATIO := 0.2
const HOLE_TICK := 1.0
const HOLE_FIRST_TICK := 0.5
const HOLE_PULL_SPEED := 38.0
const HOLE_PULL_DEADZONE := 10.0
const HOLE_FEET_LOCAL := Vector2(0, 30)

const RITUAL_PREFIX := "ritual_"
const RITUAL_TIME := 0.8
const RITUAL_CHARGE := 0.4
const RITUAL_TOUCH := 0.5
const RITUAL_OPEN := 0.72
const PIT_OFFSETS := {"down": Vector2(0, 20), "up": Vector2(0, -26), "left": Vector2(-34, 3), "right": Vector2(34, 3)}

const EVO_CURSE_BURST_RATIO := 0.7
const EVO_CURSE_BURST_RADIUS := 70.0
const EVO_Q_FAST_MOVE_MULT := 1.1
const EVO_Q_COST_MULT := 0.5
const EVO_CURSE_MIN_INTERVAL := 0.25
const EVO_HOLE_SIZE_MULT := 1.5
const EVO_HOLE_MOVE_SEARCH := 320.0
const EVO_HOLE_RETARGET := 0.5
const EVO_HOLE_BURST_RATIO := 1.5

const R_DURATION := 12.0
const R_COOLDOWN := 100.0
const R_RADIUS := 130.0
const R_FEAR_TIME := 1.0
const R_DAMAGE_RATIO := 0.8
const R_TICK := 1.0
const R_FEAR_SCAN := 0.15
const R_SCALE_MULT := 1.15

const GHOST_RISE_DELAY := 2.0
const GHOST_RISE_LOCK := 0.62
const GHOST_DAMAGE_MULT := 0.2
const GHOST_SP_TIME := 20.0
const GHOST_ALPHA := 0.5

const GHOST_RISE_PREFIX := "ghostrise_"

const FX_CURSE := "res://scenes/fx_hadime_curse.tscn"
const FX_BLACK_HOLE := "res://scenes/fx_hadime_black_hole.tscn"
const FX_RITUAL := "res://scenes/fx_hadime_ritual.tscn"
const FX_NIGHTMARE_AURA := "res://scenes/fx_hadime_nightmare.tscn"
const FX_LEVITATE := "res://scenes/fx_hadime_levitate.tscn"
static var _scene_cache: Dictionary = {}


static func scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]

const AURA_NODE := "HadimeNightmareAura"
const LEVITATE_NODE := "HadimeLevitate"
const CORPSE_NODE := "HadimeCorpse"


static func is_hadime(char_id: int) -> bool:
	return char_id == CHAR_ID


static func is_ritual_anim(anim_name: String) -> bool:
	return anim_name.begins_with(RITUAL_PREFIX)


static func spawn_ritual(host: Node2D, facing: String, pit_pos: Vector2, size_mult: float) -> Node2D:
	if host == null or not is_instance_valid(host):
		return null
	var fx: Node2D = scene(FX_RITUAL).instantiate() as Node2D
	fx.set("face", facing if PIT_OFFSETS.has(facing) else "down")
	fx.set("pit_pos", pit_pos)
	fx.set("size_mult", size_mult)
	host.add_child(fx)
	return fx


static func book_offset(facing: String, lift_px: float) -> Vector2:
	return Vector2(BOOK_OFFSETS.get(facing, Vector2(0, -2))) + Vector2(0, -lift_px * CHAR_TEXEL)


static func channel_lift(t: float) -> float:
	return Q_LIFT_ART_PX + roundf(sin(t * Q_LIFT_BOB_SPEED) * Q_LIFT_BOB_ART_PX)


static func curse_position(from: Vector2, to: Vector2, t: float) -> Vector2:
	var apex: Vector2 = from + (to - from) * 0.22 + Vector2(0, -CURSE_APEX_HEIGHT)
	if t <= CURSE_RISE_TIME:
		var u: float = t / CURSE_RISE_TIME
		var e: float = 1.0 - (1.0 - u) * (1.0 - u)
		return from.lerp(apex, e)
	var v: float = clampf((t - CURSE_RISE_TIME) / CURSE_FALL_TIME, 0.0, 1.0)
	return Vector2(lerpf(apex.x, to.x, v), lerpf(apex.y, to.y, v * v))


static func curse_total_time() -> float:
	return CURSE_RISE_TIME + CURSE_FALL_TIME


static func enemy_hit_point(e: Node2D) -> Vector2:
	return e.global_position + Vector2(0, -8)


const FORM_SHADER_CODE := """shader_type canvas_item;
uniform float nightmare : hint_range(0.0, 1.0) = 0.0;
uniform float ghost_alpha : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// Hadime'nin yeşil gözleri (g > 0.3, r ve b'den belirgin baskın) - çizmeler koyu yeşil, eşik altında kalır.
	float eye = step(0.3, c.g) * step(c.r * 1.4, c.g) * step(c.b, 0.12);
	vec3 dark = mix(vec3(0.05, 0.03, 0.08), vec3(0.22, 0.11, 0.30), lum);
	vec3 nm = mix(dark, vec3(0.55, 1.0, 0.35), eye);
	c.rgb = mix(c.rgb, nm, nightmare);
	c.a *= ghost_alpha;
	COLOR = c;
}
"""
static var _form_shader: Shader = null


static func _shader() -> Shader:
	if _form_shader == null:
		_form_shader = Shader.new()
		_form_shader.code = FORM_SHADER_CODE
	return _form_shader


static func warm_shader() -> Shader:
	return _shader()


static func apply_form(anim: CanvasItem, nightmare: bool, ghost: bool) -> void:
	if anim == null or not is_instance_valid(anim):
		return
	if not nightmare and not ghost:
		if anim.material != null and anim.has_meta("hadime_form_mat") and anim.material == anim.get_meta("hadime_form_mat"):
			anim.material = null
		return
	var mat: ShaderMaterial = anim.get_meta("hadime_form_mat") if anim.has_meta("hadime_form_mat") else null
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _shader()
		anim.set_meta("hadime_form_mat", mat)
	if anim.material != mat:
		anim.material = mat
	mat.set_shader_parameter("nightmare", 1.0 if nightmare else 0.0)
	mat.set_shader_parameter("ghost_alpha", GHOST_ALPHA if ghost else 1.0)


static func set_loop_fx(host: Node, node_name: String, scene_path: String, on: bool) -> void:
	var fx: Node = host.get_node_or_null(node_name)
	if on:
		if fx == null or fx.is_queued_for_deletion():
			if fx != null:
				fx.name = node_name + "_old"
			fx = scene(scene_path).instantiate()
			fx.name = node_name
			host.add_child(fx)
	elif fx != null and not fx.is_queued_for_deletion():
		fx.name = node_name + "_old"
		if fx.has_method("stop"):
			fx.call("stop")
		else:
			fx.queue_free()


static func set_nightmare_aura(host: Node, on: bool) -> void:
	set_loop_fx(host, AURA_NODE, FX_NIGHTMARE_AURA, on)


static func set_levitate_fx(host: Node, on: bool) -> void:
	set_loop_fx(host, LEVITATE_NODE, FX_LEVITATE, on)


static func spawn_corpse(host: Node2D, source_anim: AnimatedSprite2D, clip: String, world_pos: Vector2) -> Node2D:
	remove_corpse(host)
	var corpse := Node2D.new()
	corpse.name = CORPSE_NODE
	corpse.top_level = true
	corpse.show_behind_parent = true
	host.add_child(corpse)
	corpse.scale = host.global_scale
	corpse.global_position = world_pos
	var spr := AnimatedSprite2D.new()
	spr.name = "Body"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.sprite_frames = source_anim.sprite_frames
	spr.scale = source_anim.scale
	spr.offset = source_anim.offset
	spr.position = source_anim.position
	corpse.add_child(spr)
	if spr.sprite_frames and spr.sprite_frames.has_animation(clip):
		spr.animation = clip
		spr.frame = maxi(0, spr.sprite_frames.get_frame_count(clip) - 1)
		spr.pause()
	return corpse


static func get_corpse(host: Node) -> Node2D:
	var c: Node = host.get_node_or_null(CORPSE_NODE)
	if c != null and not c.is_queued_for_deletion():
		return c as Node2D
	return null


static func remove_corpse(host: Node) -> void:
	var c: Node = host.get_node_or_null(CORPSE_NODE)
	if c != null:
		for child in c.get_children():
			if child.name != "Body":
				child.reparent(host, false)
		c.name = CORPSE_NODE + "_old"
		c.queue_free()


static func spawn_fx(root: Node, kind: String, opts: Dictionary) -> void:
	if root == null or not is_instance_valid(root):
		return
	match kind:
		"curse":
			var fx: Node2D = scene(FX_CURSE).instantiate() as Node2D
			root.add_child(fx)
			fx.call("setup", Vector2(opts.get("from", Vector2.ZERO)), Vector2(opts.get("to", Vector2.ZERO)),
					opts.get("target", null), opts.get("on_land", Callable()))


static func spawn_black_hole(root: Node, world_pos: Vector2, authoritative: bool, pull_authority: bool, on_tick: Callable,
		opts: Dictionary = {}) -> Node2D:
	if root == null or not is_instance_valid(root):
		return null
	var hole: Node2D = scene(FX_BLACK_HOLE).instantiate() as Node2D
	hole.set("authoritative", authoritative)
	hole.set("pull_authority", pull_authority)
	hole.set("on_tick", on_tick)
	hole.set("radius_mult", float(opts.get("radius_mult", 1.0)))
	hole.set("moving", bool(opts.get("moving", false)))
	hole.set("front_low", bool(opts.get("front_low", false)))
	hole.set("owner_peer", int(opts.get("owner_peer", 0)))
	hole.set("on_end", opts.get("on_end", Callable()))
	root.add_child(hole)
	hole.global_position = world_pos
	return hole
