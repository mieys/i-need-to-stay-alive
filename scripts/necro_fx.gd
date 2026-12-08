extends RefCounted


const NecroUnits := preload("res://scripts/necro_units.gd")
const ArrowScript := preload("res://scripts/necro_arrow.gd")
const NecroSfx := preload("res://scripts/necro_sfx.gd")

const FX_FPS := 14.0

static var _frames_cache: Dictionary = {}


static func strip_frames(key: String) -> SpriteFrames:
	if _frames_cache.has(key):
		return _frames_cache[key]
	var row: Array = NecroUnits.FX[key]
	var tex: Texture2D = load(row[0])
	var sf := SpriteFrames.new()
	sf.add_animation(&"play")
	sf.set_animation_loop(&"play", false)
	sf.set_animation_speed(&"play", FX_FPS)
	for i in int(row[3]):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * int(row[1]), 0, int(row[1]), int(row[2]))
		sf.add_frame(&"play", at)
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	_frames_cache[key] = sf
	return sf


static func arrow_texture(ghost: bool) -> Texture2D:
	var key: String = "ghost_arrow" if ghost else "arrow"
	var sf: SpriteFrames = strip_frames(key)
	return sf.get_frame_texture(&"play", 0)


static func _one_shot(tree: SceneTree, key: String, pos: Vector2, bottom_anchor: bool) -> AnimatedSprite2D:
	if tree == null or tree.current_scene == null:
		return null
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = strip_frames(key)
	spr.scale = Vector2.ONE * NecroUnits.WORLD_SCALE
	spr.z_as_relative = false
	spr.z_index = 2
	if bottom_anchor:
		spr.offset = Vector2(0.0, -float(NecroUnits.FX[key][2]) * 0.5)
	tree.current_scene.add_child(spr)
	spr.global_position = pos
	spr.animation_finished.connect(spr.queue_free)
	spr.play(&"play")
	return spr


static func spawn_fire(tree: SceneTree, pos: Vector2, remote: bool = false) -> void:
	_one_shot(tree, "fire", pos, true)
	NecroSfx.play(tree, &"fire", pos, remote)


static func spawn_reborn(tree: SceneTree, pos: Vector2) -> void:
	_one_shot(tree, "reborn", pos, true)


const CastBoltScript := preload("res://scripts/fx_necro_cast_bolt.gd")

static func spawn_bolts(tree: SceneTree, froms: Array, tos: Array, impact: bool) -> void:
	if tree == null or tree.current_scene == null:
		return
	for i in mini(froms.size(), tos.size()):
		var b: Node2D = CastBoltScript.new()
		b.setup(Vector2(froms[i]), Vector2(tos[i]), impact)
		tree.current_scene.add_child(b)


const CommandFxScript := preload("res://scripts/fx_necro_command.gd")


static func begin_command(tree: SceneTree, caster: Node2D, units: Array, dir: Vector2) -> Node2D:
	for u: Node in units:
		u.begin_hold(dir)
	if tree == null or tree.current_scene == null:
		return null
	var fx: Node2D = CommandFxScript.new()
	fx.setup(caster, dir)
	tree.current_scene.add_child(fx)
	return fx


static func release_command(fx: Variant, kind: String, units: Array, dir: Vector2, tos: Array) -> void:
	if is_instance_valid(fx):
		fx.release()
	var hits: Dictionary = {}
	for i in units.size():
		var u: Node = units[i]
		u.begin_hold(dir)
		if kind == "warrior":
			u.begin_charge(Vector2(tos[i]), hits)
		else:
			u.begin_barrage()


static func spawn_arrow(tree: SceneTree, from: Vector2, to: Vector2, ghost: bool, owner_player: Node = null,
		damage: float = 0.0, pierce: int = 0, max_dist: float = 360.0) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	var a: Node2D = ArrowScript.new()
	a.setup(from, to, ghost, owner_player, damage, pierce, max_dist)
	tree.current_scene.add_child(a)
	NecroSfx.play(tree, &"arrow", from, owner_player == null)
	return a
