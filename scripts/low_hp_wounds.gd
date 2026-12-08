extends AnimatedSprite2D


const SHADER: Shader = preload("res://shaders/low_hp_wounds.gdshader")
const META := &"low_hp_wounds"
const START_RATIO := 0.75
const FULL_RATIO := 0.10

var _host: Node2D = null
var _body: AnimatedSprite2D = null
var _damage: float = 0.0
var _mat: ShaderMaterial
var _shown_key: String = ""


static func damage_for_ratio(ratio: float) -> float:
	return clampf((START_RATIO - ratio) / (START_RATIO - FULL_RATIO), 0.0, 1.0)


static func damage_for(host: Node) -> float:
	if bool(host.get("is_dead")) or bool(host.get("is_downed")):
		return 0.0
	var mh: float = float(host.get("max_health"))
	if mh <= 0.0:
		return 0.0
	return damage_for_ratio(float(host.get("health")) / mh)


static func sync(host: Node2D) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var cur = host.get_meta(META) if host.has_meta(META) else null
	if cur != null and not is_instance_valid(cur):
		cur = null
	var dmg: float = damage_for(host)
	if cur == null:
		if dmg <= 0.0:
			return
		var body = host.get("anim")
		if body == null or not is_instance_valid(body) or not (body is AnimatedSprite2D):
			return
		cur = (load("res://scripts/low_hp_wounds.gd") as GDScript).new()
		cur.set("_host", host)
		cur.set("_body", body)
		(body as AnimatedSprite2D).add_child(cur)
		host.set_meta(META, cur)
	cur.call("set_damage", dmg)


func _ready() -> void:
	name = "LowHpWounds"
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("seed", float(_seed_for(_host)))
	material = _mat
	use_parent_material = false
	visible = false
	set_process(false)


func set_damage(dmg: float) -> void:
	if is_equal_approx(dmg, _damage) and is_processing() == (dmg > 0.0):
		return
	_damage = dmg
	_mat.set_shader_parameter("damage", dmg)
	set_process(dmg > 0.0)
	if dmg <= 0.0:
		visible = false
	else:
		_follow()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if _body == null or not is_instance_valid(_body) or _body.sprite_frames == null:
		visible = false
		return
	if _body.material != null:
		visible = false
		return
	if sprite_frames != _body.sprite_frames:
		sprite_frames = _body.sprite_frames
	if animation != _body.animation:
		animation = _body.animation
	var fr: int = _body.frame
	if frame != fr:
		frame = fr
	offset = _body.offset
	centered = _body.centered
	flip_h = _body.flip_h
	flip_v = _body.flip_v
	var key: String = str(sprite_frames.get_instance_id()) + "|" + String(animation) + "|" + str(fr)
	if key != _shown_key:
		_shown_key = key
		var tex: Texture2D = sprite_frames.get_frame_texture(animation, fr)
		var rest: Texture2D = sprite_frames.get_frame_texture(animation, 0)
		_mat.set_shader_parameter("region_pos", _region_pos(tex))
		var sheet: Texture2D = _sheet_of(tex)
		_mat.set_shader_parameter("sheet", sheet)
		_mat.set_shader_parameter("rest_region_pos", _region_pos(rest) if _sheet_of(rest) == sheet else _region_pos(tex))
		if tex != null:
			_mat.set_shader_parameter("frame_size", tex.get_size())
		_mat.set_shader_parameter("mirror", -1.0 if String(animation).ends_with("_left") else 1.0)
	visible = true


static func _seed_for(host: Node) -> int:
	if host == null:
		return 0
	var pid: int = 1
	if "peer_id" in host:
		pid = int(host.get("peer_id"))
	elif NetworkManager.is_multiplayer_active and host.multiplayer != null:
		pid = host.multiplayer.get_unique_id()
	return absi(pid) % 50


static func _sheet_of(tex: Texture2D) -> Texture2D:
	if tex is AtlasTexture:
		return (tex as AtlasTexture).atlas
	return tex


static func _region_pos(tex: Texture2D) -> Vector2:
	if tex is AtlasTexture:
		return (tex as AtlasTexture).region.position
	return Vector2.ZERO
