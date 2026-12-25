extends RefCounted


const NM := preload("res://scripts/ninja_math.gd")
const Gas := preload("res://scripts/ninja_gas.gd")
const Ring := preload("res://scripts/ninja_ring.gd")
const CharAnimScript := preload("res://scripts/char_anim.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const SHADOW: Shader = preload("res://shaders/ninja_shadow.gdshader")
const ARC: Texture2D = preload("res://assets/fx/ninja/yay.png")
const LINE: Texture2D = preload("res://assets/fx/ninja/hat.png")
const CUT: Texture2D = preload("res://assets/fx/ninja/kesik.png")
const PUFF: Texture2D = preload("res://assets/fx/ninja/duman.png")
const BOMB: Texture2D = preload("res://assets/fx/ninja/bomba.png")

const SLASH_DELAY := 0.09
const SHADOW_K := 0.78
const FEET_PUFF := Vector2(0.0, 2.0)
const STRAY_MAX_CUTS := 12


class Shot extends Sprite2D:
	var fps := 20.0
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t < 0.0:
			return
		visible = true
		var k: int = int(t * fps)
		if k >= hframes:
			queue_free()
		else:
			frame = k


class Shade extends Sprite2D:
	var left := 0.0
	var fade := 0.0
	var top := 0.78

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0 and fade <= 0.0:
			fade = 0.001
		if fade > 0.0:
			fade += delta
			var k: float = 1.0 - fade / 0.25
			if k <= 0.0:
				queue_free()
			else:
				(material as ShaderMaterial).set_shader_parameter("k", top * k)

	func drop() -> void:
		if fade <= 0.0:
			fade = 0.001


class HandBomb extends Sprite2D:
	var body: AnimatedSprite2D
	var face := "down"
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t >= 0.317 or not is_instance_valid(body):
			queue_free()
			return
		frame = int(t * 20.0) % 5
		var f: int = body.frame if String(body.animation).begins_with("bomb_") else int(t * 20.0)
		global_position = body.global_transform * (body.offset + NM.hand_offset(face, f)) + Vector2(-1.6, -1.6)


class Stray extends Node2D:
	var dir := Vector2.RIGHT
	var gone := 0.0
	var rot := 0.0
	var at := Vector2.ZERO
	var last := Vector2.ZERO
	var on_hit := Callable()
	var seen := {}

	func _process(delta: float) -> void:
		var dt: float = minf(delta, 0.05)
		at += dir * NM.PASSIVE_SPEED * dt
		gone += NM.PASSIVE_SPEED * dt
		rot += Ring.FLY_SPIN * dt
		if gone >= NM.PASSIVE_RANGE + 60.0:
			queue_free()
			return
		modulate.a = clampf((NM.PASSIVE_RANGE + 60.0 - gone) / 60.0, 0.0, 1.0)
		queue_redraw()

	func _physics_process(_delta: float) -> void:
		if not on_hit.is_valid():
			return
		var n: int = maxi(1, ceili(last.distance_to(at) / Ring.STEP))
		for i in range(1, n + 1):
			for e in Ring._near(get_tree(), last.lerp(at, float(i) / float(n)) + Ring.FOOT):
				var id: int = (e as Node).get_instance_id()
				if not seen.has(id):
					seen[id] = true
					on_hit.call(e)
		last = at

	func _draw() -> void:
		Ring.paint_star(self, at, rot, dir * NM.PASSIVE_SPEED)


static func _scene_of(host: Node) -> Node:
	return host.get_tree().current_scene if host != null and is_instance_valid(host) and host.is_inside_tree() else null


static func _flat(n: Node2D, z: int) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.z_as_relative = false
	n.z_index = z


static func shot(scene: Node, tex: Texture2D, frames: int, at: Vector2, fps: float, z: int, rot: float = 0.0, size: float = NM.PX, delay: float = 0.0, flip_v: bool = false) -> void:
	if scene == null:
		return
	var s := Shot.new()
	s.texture = tex
	s.hframes = frames
	s.fps = fps
	s.t = -delay
	s.visible = delay <= 0.0
	s.rotation = rot
	s.flip_v = flip_v
	s.scale = Vector2.ONE * size
	_flat(s, z)
	scene.add_child(s)
	s.global_position = at


static func shade(host: Node2D, hold: float, k: float = SHADOW_K) -> Node2D:
	var scene: Node = _scene_of(host)
	var body: AnimatedSprite2D = host.get("anim") as AnimatedSprite2D if scene != null else null
	if body == null or body.sprite_frames == null or not body.sprite_frames.has_animation(body.animation):
		return null
	var s := Shade.new()
	s.texture = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	s.left = hold
	s.top = k
	var m := ShaderMaterial.new()
	m.shader = SHADOW
	m.set_shader_parameter("k", k)
	s.material = m
	s.centered = body.centered
	s.offset = body.offset
	s.flip_h = body.flip_h
	_flat(s, 0)
	scene.add_child(s)
	s.global_transform = body.global_transform
	return s


static func slash(scene: Node, at: Vector2, dir: Vector2, wide: float, delay: float = 0.0) -> void:
	shot(scene, ARC, 7, at - dir * 8.0 + Vector2(0.0, -8.0), 17.0, 6, dir.angle(), NM.PX * wide, delay, dir.x < -0.01)


static func dash(host: Node2D, from: Vector2, to: Vector2, dir: Vector2, wide: float) -> Node2D:
	var scene: Node = _scene_of(host)
	if scene == null:
		return null
	var s: Node2D = shade(host, NM.E_SHADOW_TIME + 0.4)
	shot(scene, PUFF, 9, from + FEET_PUFF, 16.0, 0)
	var line: float = clampf(from.distance_to(to) / NM.E_DISTANCE, 0.25, 1.6)
	if line > 0.3:
		shot(scene, LINE, 6, (from + to) * 0.5 + Vector2(0.0, -12.0), 15.0, 3, dir.angle(), NM.PX * line, 0.0, dir.x < -0.01)
	slash(scene, to, dir, wide, SLASH_DELAY)
	return s


static func back(host: Node2D, from: Vector2, to: Vector2, cut_too: bool, wide: float) -> void:
	var scene: Node = _scene_of(host)
	if scene == null:
		return
	shot(scene, PUFF, 9, from + Vector2(0.0, -4.0), 18.0, 6)
	shot(scene, PUFF, 9, to + Vector2(0.0, -4.0), 18.0, 6)
	if cut_too:
		slash(scene, to, Vector2.RIGHT, wide)
		slash(scene, to, Vector2.LEFT, wide, 0.05)


static func cuts(host: Node2D, points: PackedVector2Array) -> void:
	var scene: Node = _scene_of(host)
	for i in mini(points.size(), NM.NET_MAX_CUTS):
		shot(scene, CUT, 5, points[i] + Vector2(0.0, -8.0), 24.0, 4, randf_range(-0.7, 0.7) + (PI if randf() < 0.5 else 0.0), 0.6)


static func hand_bomb(host: Node2D, face: String) -> void:
	var scene: Node = _scene_of(host)
	var body: AnimatedSprite2D = host.get("anim") as AnimatedSprite2D if scene != null else null
	if body == null:
		return
	var b := HandBomb.new()
	b.texture = BOMB
	b.hframes = 5
	b.body = body
	b.face = face
	b.scale = Vector2.ONE * 0.8
	_flat(b, 5)
	scene.add_child(b)
	b.global_position = body.global_transform * (body.offset + NM.hand_offset(face, 0))


static func slam_point(host: Node2D, face: String) -> Vector2:
	var body: AnimatedSprite2D = host.get("anim") as AnimatedSprite2D
	return body.global_transform * (body.offset + NM.hand_offset(face, 6)) if body != null else host.global_position + Vector2(0.0, 12.0)


static func stray(host: Node2D, from: Vector2, dir: Vector2, on_hit: Callable = Callable()) -> void:
	var scene: Node = _scene_of(host)
	if scene == null:
		return
	var s := Stray.new()
	s.dir = dir.normalized()
	s.at = from + Ring.LIFT
	s.last = s.at
	s.on_hit = on_hit
	_flat(s, 5)
	scene.add_child(s)


static func nearest(tree: SceneTree, at: Vector2, ok: Callable) -> Node2D:
	var best: Node2D = null
	var best_d: float = NM.PASSIVE_RANGE * NM.PASSIVE_RANGE
	for e in EnemyQueryScript.candidates(tree, at, NM.PASSIVE_RANGE):
		if not ok.call(e):
			continue
		var d: float = (e as Node2D).global_position.distance_squared_to(at)
		if d < best_d:
			best_d = d
			best = e
	return best


static func _vec(v: Variant, or_else: Vector2) -> Vector2:
	return v if v is Vector2 and (v as Vector2).is_finite() else or_else


static func remote_event(rp: Node2D, op: String, pos: Vector2, data: Dictionary) -> void:
	if not is_instance_valid(rp) or not rp.is_inside_tree() or not pos.is_finite():
		return
	var state: Dictionary = rp.get_meta(&"ninja_fx", {})
	var shadow: Variant = state.get("shadow")
	var ring: Variant = state.get("ring")
	var wide: float = clampf(float(data.get("w", 1.0)), 0.5, 2.0)
	match op:
		"slam":
			var face: String = str(data.get("f", "down"))
			hand_bomb(rp, face if NM.HANDS.has(face) else "down")
		"gas":
			Gas.spawn(rp, pos, _vec(data.get("d"), Vector2.RIGHT), int(data.get("s", 1)), clampf(float(data.get("z", 1.0)), 0.5, 2.0), clampf(float(data.get("l", NM.Q_GAS_TIME)), 1.0, 12.0))
		"dash":
			if is_instance_valid(shadow):
				shadow.call("drop")
			var to: Vector2 = _vec(data.get("t"), pos)
			to = pos + (to - pos).limit_length(NM.NET_MAX_DASH)
			state["shadow"] = dash(rp, pos, to, _vec(data.get("d"), Vector2.RIGHT).normalized(), wide)
			if is_instance_valid(state["shadow"]):
				(state["shadow"] as Node2D).global_position += pos - rp.global_position
		"back", "gone":
			if is_instance_valid(shadow):
				shadow.call("drop")
			state.erase("shadow")
			if op == "back":
				back(rp, _vec(data.get("f"), pos), pos, bool(data.get("c", false)), wide)
		"cuts":
			cuts(rp, PackedVector2Array(data.get("p", PackedVector2Array())))
		"ring":
			if is_instance_valid(ring):
				ring.call("cancel")
			state["ring"] = Ring.spawn(rp, pos, false, int(data.get("n", NM.R_COUNT)), bool(data.get("o", false)))
		"ring_add":
			if is_instance_valid(ring):
				ring.call("add_stray", pos)
		"ring_back", "ring_off":
			if is_instance_valid(ring):
				ring.call("recall" if op == "ring_back" else "cancel")
			state.erase("ring")
		"stray":
			stray(rp, pos, _vec(data.get("d"), Vector2.RIGHT))
	rp.set_meta(&"ninja_fx", state)
