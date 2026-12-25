extends RefCounted

const CharAnimScript := preload("res://scripts/char_anim.gd")
const VampirMathScript := preload("res://scripts/vampir_math.gd")
const PixieMathScript := preload("res://scripts/pixie_math.gd")
const NinjaMathScript := preload("res://scripts/ninja_math.gd")

const MOUNTS: Array[Vector4] = [Vector4(3.0, -3.0, -42.0, 0.85), Vector4(-3.0, -3.0, -138.0, 0.85), Vector4(0.0, -0.5, -166.0, 0.80)]
const LOCAL_PER_WORLD := 2.0
const PIXIE_FORM_LIFT := 14.0
const STEP_BOB := 0.55
const STEP_HZ := 8.0 / 3.0
const MOVING_SPEED := 25.0
const SIDE_SQUEEZE := 0.35
const SIDE_LEAN := 0.30
const SIDE_BACK_X := 3.5
const SPRITE_NAME := &"AnimatedSprite2D"

const SHADE_TINT := Color(0.66, 0.67, 0.74, 1.0)


static func dim_color(dim: float) -> Color:
	return Color.WHITE.lerp(SHADE_TINT, clampf(dim, 0.0, 1.0))


static func up_to_tip_deg(key: String) -> float:
	match key:
		"uzunkilic", "dagger", "katana":
			return 180.0
		"yay":
			return 90.0
	return 0.0


static func is_upright(key: String) -> bool:
	return key == "kalkan" or key == "yinyang" or key == "civi"


static func face_of(owner: Node) -> String:
	var spr: Node = owner.get_node_or_null(NodePath(SPRITE_NAME)) if owner != null else null
	if spr is AnimatedSprite2D:
		return CharAnimScript.dir_of(str((spr as AnimatedSprite2D).animation))
	return "down"


static func pose(kind: int, face: String, owner_vel: Vector2, now: float, key: String) -> Dictionary:
	var m: Vector4 = MOUNTS[clampi(kind, 0, MOUNTS.size() - 1)]
	var dx: float = m.x
	var dy: float = m.y
	var up: float = m.z
	var front: bool = false
	match face:
		"up":
			front = true
		"down":
			dx = -dx
			up = 180.0 - up
		_:
			var back: float = 1.0 if face == "left" else -1.0
			var v := Vector2.from_angle(deg_to_rad(up))
			v.x = v.x * SIDE_SQUEEZE + back * SIDE_LEAN
			up = rad_to_deg(v.angle())
			dx = back * SIDE_BACK_X + dx * 0.25
	if owner_vel.length() >= MOVING_SPEED:
		dy -= STEP_BOB * absf(sin(PI * now * STEP_HZ))
	var upright: bool = is_upright(key)
	return {"pos": Vector2(dx, dy) * LOCAL_PER_WORLD, "tip": deg_to_rad(up + up_to_tip_deg(key)), "scale": m.w,
			"front": front, "upright": upright}


static func flipped_forward(icon: Node2D, fwd_rad: float) -> Vector2:
	var v := Vector2.from_angle(fwd_rad)
	if "flip_h" in icon and bool(icon.get("flip_h")):
		v.x = -v.x
	if "flip_v" in icon and bool(icon.get("flip_v")):
		v.y = -v.y
	return v


static func icon_rel_tip(icon: Node2D, fwd_rad: float) -> float:
	return icon.transform.basis_xform(flipped_forward(icon, fwd_rad)).angle()


static func root_rotation(mp: Dictionary, icon: Node2D, fwd_rad: float) -> float:
	if bool(mp.get("upright", false)):
		return -icon.rotation
	return float(mp["tip"]) - icon_rel_tip(icon, fwd_rad)


static func ensure_sprite(owner: Node2D, existing: Sprite2D) -> Sprite2D:
	if existing != null and is_instance_valid(existing):
		return existing
	var s := Sprite2D.new()
	s.name = "WeaponOnBack"
	s.visible = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	owner.add_child(s)
	return s


static func place(back: Sprite2D, owner: Node2D, icon: Node2D, mp: Dictionary, base_scale: Vector2, fwd_rad: float, visible: bool) -> void:
	if back == null or not is_instance_valid(back):
		return
	var spr: CanvasItem = owner.get_node_or_null(NodePath(SPRITE_NAME)) as CanvasItem
	if not visible or icon == null or not is_instance_valid(icon) or (spr != null and not spr.visible) \
			or (spr is AnimatedSprite2D and VampirMathScript.is_bat_anim(str((spr as AnimatedSprite2D).animation))):
		back.visible = false
		return
	var form_lift: float = 0.0
	if spr is AnimatedSprite2D and PixieMathScript.body_size(owner) > 1.01 and String((spr as AnimatedSprite2D).animation).begins_with(PixieMathScript.FLY_PREFIX):
		if not bool(mp["front"]):
			back.visible = false
			return
		form_lift = PIXIE_FORM_LIFT
	_sync_art(back, icon)
	back.position = (mp["pos"] as Vector2) + Vector2(0.0, PixieMathScript.hover_lift(owner) - form_lift)
	var art_angle: float = flipped_forward(icon, fwd_rad).angle()
	back.rotation = 0.0 if bool(mp.get("upright", false)) else float(mp["tip"]) - art_angle
	back.scale = base_scale.abs() * float(mp["scale"])
	back.modulate = (spr.modulate if spr != null else Color.WHITE) * SHADE_TINT
	if spr != null:
		var si: int = spr.get_index()
		var bi: int = back.get_index()
		var front: bool = bool(mp["front"]) and not NinjaMathScript.wears_katana(spr)
		if front and bi < si:
			owner.move_child(back, si)
		elif not front and bi > si:
			owner.move_child(back, si)
	back.visible = true


static func _sync_art(back: Sprite2D, icon: Node2D) -> void:
	if icon is Sprite2D:
		var s := icon as Sprite2D
		var art: Texture2D = s.get_meta(&"back_tex", s.texture)
		if back.texture != art:
			back.texture = art
		if back.hframes != s.hframes or back.vframes != s.vframes:
			back.frame = 0
			back.hframes = s.hframes
			back.vframes = s.vframes
		back.frame = clampi(s.frame, 0, s.hframes * s.vframes - 1)
		back.region_enabled = s.region_enabled
		back.region_rect = s.region_rect
		back.offset = s.offset
		back.centered = s.centered
		back.flip_h = s.flip_h
		back.flip_v = s.flip_v
	elif icon is AnimatedSprite2D:
		var a := icon as AnimatedSprite2D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation) and a.sprite_frames.get_frame_count(a.animation) > 0:
			var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, 0)
			if back.texture != tex:
				back.texture = tex
		if back.hframes != 1 or back.vframes != 1:
			back.frame = 0
			back.hframes = 1
			back.vframes = 1
		back.offset = a.offset
		back.centered = a.centered
		back.flip_h = a.flip_h
		back.flip_v = a.flip_v
	if back.material != icon.material:
		back.material = icon.material
