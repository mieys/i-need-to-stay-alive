extends Node2D

const WeaponShader: Shader = preload("res://shaders/talon_form_weapon.gdshader")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const ComboBoom := preload("res://scripts/combo_boom.gd")
const EnchantSprite := preload("res://scripts/fx_enchant_sprite.gd")

const FLIGHT := 0.3
const STAGGER := 0.07
const SPIN := 14.0
const LIFT := 26.0
const MAX_SHARDS := 10
const BOOM_SHEET := "kb_hava"
const BOOM_RADIUS := 70.0
const BOOM_TINT := Color(0.60, 0.25, 0.31)
const BOOM_ALPHA := 0.82

var _shards: Array = []
var _sprites: Array[Sprite2D] = []
var _landed: Array[bool] = []
var _booms: Array[AnimatedSprite2D] = []
var _on_land: Callable = Callable()
var _t: float = 0.0


static func spawn(tree: SceneTree, shards: Array, on_land: Callable = Callable()) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	var n: Node2D = (load("res://scripts/fx_talon_shatter.gd") as GDScript).new()
	n.call("_setup", shards, on_land)
	tree.current_scene.add_child(n)
	return n


static func valid_shard(s: Variant) -> bool:
	return s is Array and s.size() == 6 and s[0] is String and s[1] is Vector2 and s[2] is Vector2 \
			and (s[3] is float or s[3] is int) and (s[4] is float or s[4] is int) and s[5] is bool


func _setup(shards: Array, on_land: Callable) -> void:
	z_index = 9
	_on_land = on_land
	var mat := ShaderMaterial.new()
	mat.shader = WeaponShader
	for s: Variant in shards.slice(0, MAX_SHARDS):
		if not valid_shard(s):
			continue
		var spr := Sprite2D.new()
		spr.texture = WeaponTierArt.texture(s[0])
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.material = mat
		spr.flip_h = s[5]
		spr.scale = Vector2.ONE * clampf(float(s[4]), 0.1, 6.0)
		spr.position = s[1]
		spr.rotation = float(s[3])
		add_child(spr)
		_shards.append(s)
		_sprites.append(spr)
		_landed.append(false)


func _process(delta: float) -> void:
	_t += delta
	var left: int = 0
	for i in range(_shards.size()):
		if _landed[i]:
			continue
		var k: float = clampf((_t - STAGGER * i) / FLIGHT, 0.0, 1.0)
		var from: Vector2 = _shards[i][1]
		var to: Vector2 = _shards[i][2]
		var spr: Sprite2D = _sprites[i]
		spr.position = from.lerp(to, k * k) + Vector2(0.0, -sin(k * PI) * LIFT)
		spr.rotation = float(_shards[i][3]) + SPIN * FLIGHT * k * (1.0 if to.x >= from.x else -1.0)
		if k < 1.0:
			left += 1
			continue
		_landed[i] = true
		spr.visible = false
		_boom(to)
		if _on_land.is_valid():
			_on_land.call(to)
	if left == 0 and not _booms.any(func(b: AnimatedSprite2D) -> bool: return b.is_playing()):
		queue_free()


func _boom(pos: Vector2) -> void:
	var b := AnimatedSprite2D.new()
	b.sprite_frames = EnchantSprite.frames(BOOM_SHEET)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = WeaponShader
	mat.set_shader_parameter("tint", BOOM_TINT)
	mat.set_shader_parameter("tint_k", 1.0)
	mat.set_shader_parameter("flatten", 1.0)
	mat.set_shader_parameter("alpha", BOOM_ALPHA)
	mat.set_shader_parameter("sheen", 0.0)
	b.material = mat
	b.position = pos
	b.rotation = PI * 0.5 * float(randi() % 4)
	b.scale = Vector2.ONE * BOOM_RADIUS / float(ComboBoom.VIS[BOOM_SHEET])
	b.animation_finished.connect(b.hide)
	add_child(b)
	_booms.append(b)
	b.play(&"play")
	EnchantSprite._play_oneshot_sfx(get_tree(), pos, ComboBoom.SFX, ComboBoom.SFX_DB, 1.0)
