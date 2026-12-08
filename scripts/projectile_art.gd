extends RefCounted


const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const DIR := "res://assets/weapons/mermi/"
const WORLD_PX := WeaponTierArt.WORLD_PX
const LAUNCH_FRAMES := 3
const LAUNCH_FPS := 30.0

const ART := {
	"arrow_projectile": {"name": "ok", "bf": 1, "bfps": 1.0, "tf": 2, "tfps": 25.0, "tox": -21.5},
	"dart_projectile": {"name": "kabarcik", "bf": 6, "bfps": 18.0, "tf": 0, "tfps": 1.0, "tox": 0.0, "wpx": 1.0, "rot": false,
		"muzzle": "res://scenes/fx_namlu_kabarcik.tscn", "impact_body": true},
	"tabanca_projectile": {"name": "tabanca", "bf": 1, "bfps": 1.0, "tf": 2, "tfps": 25.0, "tox": -16.5},
	"tufek_projectile": {"name": "tufek", "bf": 1, "bfps": 1.0, "tf": 2, "tfps": 25.0, "tox": -30.5},
	"pompali_projectile": {"name": "pompali", "bf": 1, "bfps": 1.0, "tf": 0, "tfps": 1.0, "tox": 0.0},
	"makineli_projectile": {"name": "tabanca", "bf": 1, "bfps": 1.0, "tf": 2, "tfps": 25.0, "tox": -16.5},
	"arcane_projectile": {"name": "kaos", "bf": 4, "bfps": 16.0, "tf": 4, "tfps": 20.0, "tox": -18.0, "wpx": 1.0,
		"muzzle": "res://scenes/fx_namlu_kaos.tscn", "impact_body": true},
	"ice_bolt_projectile": {"name": "buz", "bf": 4, "bfps": 12.0, "tf": 2, "tfps": 12.0, "tox": -23.5},
}

const FLAME_OFFSET_X := -10.0
const FLAME_FPS := 15.0
const FISEK_TAIL := [Vector2(-2.0, 3.0), Vector2(-3.55, 4.55), Vector2(-4.23, 5.23), Vector2(-4.9, 5.9), Vector2(-5.58, 6.58)]

static var _cache: Dictionary = {}


static func has_art(scene_key: String) -> bool:
	return ART.has(scene_key)


static func world_px(scene_key: String) -> float:
	return float((ART.get(scene_key, {}) as Dictionary).get("wpx", WORLD_PX))


static func rotates(scene_key: String) -> bool:
	return bool((ART.get(scene_key, {}) as Dictionary).get("rot", true))


static func impact_on_body(scene_key: String) -> bool:
	return bool((ART.get(scene_key, {}) as Dictionary).get("impact_body", false))


static func muzzle_path(scene_key: String) -> String:
	return str((ART.get(scene_key, {}) as Dictionary).get("muzzle", ""))


static func _frames(tex: Texture2D, n: int, anims: Array) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	var w: int = int(tex.get_width() / n)
	var h: int = tex.get_height()
	for a in anims:
		var nm := StringName(a[0])
		sf.add_animation(nm)
		sf.set_animation_speed(nm, float(a[3]))
		sf.set_animation_loop(nm, bool(a[4]))
		for i in range(int(a[1]), int(a[1]) + int(a[2])):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * w, 0, w, h)
			sf.add_frame(nm, at)
	return sf


static func body_frames(scene_key: String) -> SpriteFrames:
	var k := "body:" + scene_key
	if not _cache.has(k):
		var cfg: Dictionary = ART[scene_key]
		var tex: Texture2D = load(DIR + str(cfg["name"]) + "_govde.png")
		_cache[k] = _frames(tex, int(cfg["bf"]), [["fly", 0, int(cfg["bf"]), float(cfg["bfps"]), true]])
	return _cache[k]


static func trail_frames(scene_key: String) -> SpriteFrames:
	var k := "trail:" + scene_key
	if not _cache.has(k):
		var cfg: Dictionary = ART[scene_key]
		var tex: Texture2D = load(DIR + str(cfg["name"]) + "_iz.png")
		var tf: int = int(cfg["tf"])
		_cache[k] = _frames(tex, LAUNCH_FRAMES + tf, [["launch", 0, LAUNCH_FRAMES, LAUNCH_FPS, false],
				["fly", LAUNCH_FRAMES, tf, float(cfg["tfps"]), true]])
	return _cache[k]


static func fisek_flame_frames() -> SpriteFrames:
	if not _cache.has("flame"):
		_cache["flame"] = _frames(load(DIR + "fisek_alev.png"), 3, [["loop", 0, 3, FLAME_FPS, true]])
	return _cache["flame"]


static func fisek_tail(tier: int) -> Vector2:
	return FISEK_TAIL[clampi(tier, 1, FISEK_TAIL.size()) - 1]


static func apply(proj: Node2D, scene_key: String, trail_tint: Color = Color.WHITE) -> Dictionary:
	var cfg: Dictionary = ART[scene_key]
	var body: Node2D = null
	var anim := proj.get_node_or_null("Anim") as AnimatedSprite2D
	var bullet := proj.get_node_or_null("Bullet") as Sprite2D
	if anim:
		anim.sprite_frames = body_frames(scene_key)
		anim.offset = Vector2.ZERO
		anim.centered = true
		body = anim
	elif bullet and int(cfg["bf"]) > 1:
		var art := AnimatedSprite2D.new()
		art.name = "ArtBody"
		art.sprite_frames = body_frames(scene_key)
		art.centered = true
		bullet.visible = false
		proj.add_child(art)
		art.play("fly")
		body = art
	elif bullet:
		bullet.texture = load(DIR + str(cfg["name"]) + "_govde.png")
		bullet.offset = Vector2.ZERO
		bullet.centered = true
		body = bullet
	if body:
		body.scale = Vector2.ONE * WeaponTierArt.PUPPET_ICON_SCALE * (world_px(scene_key) / WORLD_PX)
		body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body.visible = false
	if int(cfg["tf"]) <= 0:
		return {"body": body, "trail": null}
	var trail := AnimatedSprite2D.new()
	trail.name = "ArtTrail"
	trail.sprite_frames = trail_frames(scene_key)
	trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trail.show_behind_parent = true
	trail.centered = true
	trail.offset = Vector2(float(cfg["tox"]), 0.0)
	trail.modulate = trail_tint
	trail.visible = false
	proj.add_child(trail)
	trail.play("launch")
	trail.animation_finished.connect(func() -> void:
		if is_instance_valid(trail) and trail.animation == &"launch":
			trail.play("fly"))
	return {"body": body, "trail": trail}
