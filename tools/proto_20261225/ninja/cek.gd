extends SceneTree

const PX := 0.903
const D := "res://tools/proto_20261225/ninja/sayfa/"
const CROP := Vector2(350, 236)
const MOBS := ["enemy_goblin1", "enemy_iskelet1", "enemy_ork1", "enemy_mantar1"]
const DARK := "shader_type canvas_item; uniform float k = 1.0; void fragment(){ vec4 c = texture(TEXTURE, UV); float red = step(0.42, c.r) * step(c.g, 0.3); vec3 d = mix(vec3(0.07,0.04,0.12) + c.rgb * 0.16, vec3(0.95,0.12,0.2), red); COLOR = vec4(d, c.a * k); }"

var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var part: String = OS.get_environment("PX_PART")
var player: Node2D
var main: Node2D
var a: AnimatedSprite2D
var tex := {}
var clip := "idle"
var face := "right"
var clip_t := 0.0
var alpha := 1.0
var beat := 0
var n := 0
var tag := ""
var f := 0
var home := Vector2(1620, 610)
var vel := Vector2.ZERO
var fx: Array = []


class Late extends Node:
	var cb: Callable
	func _process(d: float) -> void:
		cb.call(d)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 20000:
		print("NINJA takildi")
		quit(1)
	return false


func late(d: float) -> void:
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		l.set("visible", false)
	clip_t += d
	player.global_position += vel * d
	var nm: String = clip + "_" + face
	var c: int = a.sprite_frames.get_frame_count(nm)
	var i: int = int(clip_t * a.sprite_frames.get_animation_speed(nm))
	a.animation = nm
	a.frame = i % c if a.sprite_frames.get_animation_loop(nm) else mini(i, c - 1)
	if hold >= 0:
		a.frame = hold
	a.modulate = Color(1, 1, 1, alpha)
	for x: Dictionary in fx.duplicate():
		x["t"] += d
		var s: Sprite2D = x["s"]
		var k: int = int(float(x["t"]) * float(x["fps"]))
		if k >= s.hframes:
			s.queue_free()
			fx.erase(x)
		else:
			s.frame = k


func play(c: String) -> void:
	clip = c
	clip_t = 0.0


func sheet(nm: String, fr: int) -> Sprite2D:
	if not tex.has(nm):
		var im := Image.new()
		im.load(ProjectSettings.globalize_path(D + nm + ".png"))
		tex[nm] = ImageTexture.create_from_image(im)
	var s := Sprite2D.new()
	s.texture = tex[nm]
	s.hframes = fr
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * PX
	main.add_child(s)
	return s


func shot(nm: String, fr: int, pos: Vector2, fps: float, z: int = 6, flip: bool = false, rot: float = 0.0) -> Sprite2D:
	var s := sheet(nm, fr)
	s.global_position = pos
	s.z_index = z
	s.flip_h = flip
	s.rotation = rot
	fx.append({"s": s, "t": 0.0, "fps": fps})
	return s


func ghost(k: float) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sh := Shader.new()
	sh.code = DARK
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("k", k)
	g.material = m
	main.add_child(g)
	g.global_transform = a.global_transform
	g.offset = a.offset
	g.centered = a.centered
	g.z_index = 1
	return g


func step(cnt: int = 1) -> void:
	for i in cnt:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame
		f += 1
		if tag != "" and f % 3 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ct: Transform2D = player.get_viewport().get_canvas_transform()
			var r: float = float(img.get_width()) / root.get_visible_rect().size.x
			var c: Vector2 = ct * home * r
			var s: Vector2 = CROP * ct.get_scale().x * r
			img.get_region(Rect2i(Vector2i(c - s * 0.5), Vector2i(s))).save_png("%s/%s_%04d.png" % [_out, tag, n])
			n += 1


func mobs(ps: Array, hp: float) -> Array:
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	await step(3)
	var r: Array = []
	for i in ps.size():
		var e: Node2D = (load("res://scenes/creatures/%s.tscn" % MOBS[i % 4]) as PackedScene).instantiate()
		main.add_child(e)
		e.global_position = home + ps[i]
		e.set("max_health", hp)
		e.set("health", hp)
		r.append(e)
	return r


func alive(e: Variant) -> bool:
	return is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and float(e.get("health")) > 0.0


func hit(e: Node2D, dmg: float, crit: bool) -> void:
	shot("kesik", 5, e.global_position + Vector2(0, -8), 24.0, 4, randf() < 0.5, randf_range(-0.7, 0.7)).scale = Vector2.ONE * 0.6
	e.call("take_damage", dmg, crit)


func part_e() -> void:
	home = Vector2(1620, 610)
	player.global_position = home + Vector2(-66, 14)
	player.z_index = 5
	var ps: Array = []
	for i in 12:
		ps.append(Vector2(-14 + 26 * (i % 6) + (i / 6) * 12, -12 + 50 * (i / 6) + 9 * sin(i * 2.3)))
	var es: Array = await mobs(ps, 24.0)
	for i in es.size():
		if i % 4 == 2:
			es[i].set("max_health", 80.0)
			es[i].set("health", 80.0)
	play("idle")
	tag = "e"
	await step(18)
	var from: Vector2 = player.global_position
	var g := ghost(0.78)
	shot("duman", 9, from + Vector2(0, 2), 16.0, 0)
	play("dash")
	var to: Vector2 = from + Vector2(150, 0)
	shot("hat", 6, (from + to) * 0.5 + Vector2(0, -12), 15.0, 3)
	var done: Array = []
	for i in 9:
		player.global_position = from.lerp(to, 1.0 - pow(1.0 - (i + 1) / 9.0, 2.0))
		if i == 5:
			play("strike")
			var y := shot("yay", 7, to + Vector2(-8, -8), 17.0, 6)
			y.scale = Vector2.ONE * PX
		for e: Variant in es:
			if alive(e) and not done.has(e) and absf(e.global_position.x - player.global_position.x) < 46.0:
				done.append(e)
				hit(e, 26.0, true)
		await step()
	for i in 26:
		for e: Variant in es:
			if alive(e) and not done.has(e) and i < 8 and e.global_position.distance_to(player.global_position) < 70.0:
				done.append(e)
				hit(e, 26.0, true)
		await step()
	play("idle")
	await step(26)
	shot("duman", 9, player.global_position + Vector2(0, -4), 18.0, 6)
	var g2 := ghost(0.6)
	player.global_position = from
	g.queue_free()
	face = "right"
	shot("duman", 9, from + Vector2(0, -4), 18.0, 6)
	for i in 14:
		(g2.material as ShaderMaterial).set_shader_parameter("k", 0.6 * (1.0 - i / 14.0))
		await step()
	g2.queue_free()
	await step(36)
	player.z_index = 0
	tag = ""


var gas: Sprite2D
var hold := -1
var puffs: Array = []
var wind := Vector2.ZERO
var adv := Vector2.ZERO


func gas_at(p: Vector2) -> float:
	var d := 0.0
	for x: Dictionary in puffs:
		var v: Vector2 = p - x["p"]
		v.y *= 1.35
		d += x["w"] * exp(-v.length_squared() / (x["r"] * x["r"]))
	return 1.0 - exp(-d * 1.15)


func gas_burst(c: Vector2) -> void:
	for i in 112:
		var an: float = i * 2.39996 + randf_range(-0.2, 0.2)
		var q: float = sqrt((i + 0.5) / 112.0)
		var o: Vector2 = Vector2(cos(an) * 74.0, sin(an) * 43.0) * q + Vector2(0, -20.0 * (1.0 - q))
		puffs.append({"p": c, "v": o * 9.0, "q": q, "r": 3.0, "w": 1.0, "t": 0.0, "life": randf_range(5.7, 6.5) - 0.5 * q, "R": lerpf(19.0, 14.0, q) + randf_range(-4.0, 4.0), "j": randf_range(-0.2, 0.2), "k": randf_range(0.65, 1.4), "ph": randf() * TAU, "p2": o.y + randf_range(-26.0, 26.0)})
	puffs.shuffle()
	puffs.sort_custom(func(m: Dictionary, n2: Dictionary) -> bool: return m["p2"] < n2["p2"])


func gas_step(dt: float, t: float) -> void:
	if vel.length() > 5.0:
		wind = wind.move_toward(vel.normalized() * 29.0, 60.0 * dt)
	adv += wind * dt
	for x: Dictionary in puffs.duplicate():
		x["t"] += dt
		var tt: float = x["t"]
		var u: float = tt / x["life"]
		var sw := Vector2(cos(tt * 1.3 + x["ph"]), sin(tt * 1.7 + x["ph"])) * 5.0
		x["v"] = (x["v"] as Vector2).lerp(wind * x["k"] + sw, 1.0 - exp(-9.0 * dt))
		var rel: Vector2 = x["p"] - (player.global_position + Vector2(0, -8))
		var k: float = exp(-rel.length_squared() / 1300.0)
		x["v"] += (vel * 3.2 + rel.normalized() * vel.length() * 0.5) * k * dt * 2.0
		x["p"] += x["v"] * dt
		x["r"] = x["R"] * minf(1.0, 0.3 + tt * 5.5) * (1.0 + 0.16 * exp(-pow((tt - 0.2) * 9.0, 2.0))) * (1.0 + 0.05 * sin(tt * 2.1 + x["ph"])) * (1.0 + 0.085 * tt) * minf(1.0, (1.0 - u) * 5.0)
		x["w"] = clampf((1.0 - u) * 5.0, 0.0, 1.0)
		if u >= 1.0:
			puffs.erase(x)
	var sz := Vector2(420, 270)
	var o: Vector2 = ((home / PX) - sz * 0.5).floor()
	gas.global_position = o * PX
	var arr := PackedVector4Array()
	arr.resize(120)
	for i in puffs.size():
		var q: Vector2 = (puffs[i]["p"] as Vector2) / PX - o
		arr[i] = Vector4(q.x, q.y, puffs[i]["r"] / PX, floorf(clampf((puffs[i]["q"] * 0.36 + 0.25 * smoothstep(0.1, 5.5, float(puffs[i]["t"])) + puffs[i]["j"]) * 6.0 * smoothstep(-0.25, 0.4, float(puffs[i]["t"])) + 0.35, 0.0, 5.0)))
	var m: ShaderMaterial = gas.material
	m.set_shader_parameter("b", arr)
	m.set_shader_parameter("cnt", puffs.size())
	m.set_shader_parameter("size", sz)
	m.set_shader_parameter("adv", adv / PX)
	m.set_shader_parameter("t", t)
	m.set_shader_parameter("al", lerpf(0.62, 0.4, smoothstep(2.5, 6.2, t)))


func part_q() -> void:
	home = Vector2(1640, 605)
	player.global_position = home + Vector2(-62, 6)
	player.z_index = 4
	var c0: Vector2 = player.global_position
	var ps: Array = []
	for i in 16:
		var an: float = i * TAU / 16.0
		ps.append(c0 - home + Vector2(cos(an) * (96 + 18 * (i % 3)), sin(an) * (70 + 12 * (i % 2))))
	for i in 6:
		ps.append(c0 - home + Vector2(118 + 20 * (i % 3), -22 + 44 * (i / 3)))
	var es: Array = await mobs(ps, 46.0)
	gas = Sprite2D.new()
	var im := Image.create(420, 270, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	gas.texture = ImageTexture.create_from_image(im)
	gas.centered = false
	gas.scale = Vector2.ONE * PX
	gas.z_index = 3
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://tools/proto_20261225/ninja/gaz.gdshader"))
	m.shader = sh
	var pal := PackedVector3Array()
	for hx: String in ["b9f27c", "62b85e", "3c7a5a", "3a4a63", "2e3350", "232540"]:
		var cc := Color(hx)
		pal.append(Vector3(cc.r, cc.g, cc.b))
	m.set_shader_parameter("pal", pal)
	gas.material = m
	main.add_child(gas)
	play("idle")
	face = "right"
	tag = part
	await step(16)
	var bomb := sheet("sbomba", 5)
	bomb.scale = Vector2.ONE * 0.8
	bomb.z_index = 5
	for i in 19:
		clip = "strike" if i < 17 else "power"
		hold = 0 if i < 5 else (1 if i < 14 else (2 if i < 17 else 1))
		var hand: Vector2 = [Vector2(7, 0), Vector2(5, -7), Vector2(11, 4)][hold] if i < 17 else Vector2(6, 14)
		bomb.global_position = a.global_transform * (a.offset + hand) + Vector2(-2, -2) * 0.8
		bomb.frame = int(i / 3) % 5
		await step()
	var slam: Vector2 = a.global_transform * (a.offset + Vector2(6, 15))
	bomb.queue_free()
	gas_burst(slam)
	var tint := {}
	for i in 396:
		var t: float = i / 60.0
		if i == 24:
			hold = -1
			play("idle")
		gas_step(1.0 / 60.0, t)
		var ins_me: bool = gas_at(player.global_position + Vector2(0, -6)) > 0.35
		alpha = move_toward(alpha, 0.4 if ins_me else 1.0, 0.05)
		player.set("is_invisible", ins_me)
		if i == 66:
			play("run")
			vel = Vector2(82, 0)
		if i == 116:
			vel = Vector2.ZERO
			play("idle")
		if i == 215:
			play("run")
			face = "down"
			vel = Vector2(40, 40)
		if i == 233:
			vel = Vector2.ZERO
			play("idle")
		for e: Variant in es:
			if alive(e):
				if not tint.has(e) and gas_at(e.global_position + Vector2(0, -6)) > 0.35:
					tint[e] = 0
				if tint.has(e):
					tint[e] += 1
					(e as Node2D).modulate = Color(0.6, 1.0, 0.68)
					if tint[e] % 30 == 1 and tint[e] < 240:
						e.call("take_damage", 6.5, false)
		await step()
	player.set("is_invisible", false)
	alpha = 1.0
	await step(8)
	tag = ""


func load_tex(nm: String) -> Texture2D:
	if not tex.has(nm):
		var im := Image.new()
		im.load(ProjectSettings.globalize_path(D + nm + ".png"))
		tex[nm] = ImageTexture.create_from_image(im)
	return tex[nm]


func part_r() -> void:
	home = Vector2(1620, 600)
	player.global_position = home
	player.z_index = 4
	face = "down"
	var ps: Array = []
	for i in 20:
		var an: float = i * 2.39996
		var q: float = 48.0 + 5.2 * i
		ps.append(Vector2(cos(an) * q, sin(an) * q * 0.62))
	var es: Array = await mobs(ps, 60.0)
	play("idle")
	tag = "r"
	await step(18)
	play("power")
	await step(12)
	var sh: Array = []
	for i in 8:
		var s := sheet("shuriken", 1)
		s.scale = Vector2.ONE * 0.74
		s.rotation = i * 0.7
		s.z_index = 5
		var an2: float = (i + 0.5) * TAU / 8.0
		sh.append({"s": s, "to": Vector2(cos(an2), sin(an2)) * 98.0, "hit": [], "p": Vector2.ZERO})
	var org: Vector2 = home + Vector2(0, -10)
	for i in 160:
		var gone := 0
		for j in sh.size():
			var x: Dictionary = sh[j]
			if not is_instance_valid(x["s"]):
				gone += 1
				continue
			var s: Sprite2D = x["s"]
			var u: float
			if i < 20:
				u = 1.0 - pow(1.0 - i / 20.0, 2.2)
			elif i < 84:
				u = 1.0
			else:
				if i == 84:
					x["hit"] = []
				u = 1.0 - pow(clampf((i - 84) / 24.0, 0.0, 1.0), 2.0)
			var p: Vector2 = org + (x["to"] as Vector2) * u
			if i >= 20 and i < 84:
				p.y += sin(i * 0.12 + j) * 1.5
			s.global_position = p
			s.rotation += 0.16 if i >= 20 and i < 84 else 0.42
			var mv: Vector2 = p - (x["p"] as Vector2)
			if i > 1 and mv.length() > 1.6:
				var tr := shot("iz", 1, p - mv.normalized() * 13.0, 14.0, 4, false, mv.angle())
				tr.modulate.a = 0.4
			x["p"] = p
			if i < 20 or i > 84:
				for e: Variant in es:
					if alive(e) and not x["hit"].has(e) and e.global_position.distance_to(p + Vector2(0, 8)) < 17.0:
						x["hit"].append(e)
						hit(e, 32.0, false)
			if i > 86 and u <= 0.02:
				s.queue_free()
		if i == 30:
			play("idle")
		if i == 82:
			play("power")
		if i == 118:
			play("idle")
		await step()
	await step(20)
	tag = ""


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", 36)
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	main = current_scene as Node2D
	main.set("_run_end_recorded", true)
	await step(120)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await step(50)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	player = main.get_node("Player") as Node2D
	player.global_position = home
	await step(5)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	a = player.get_node("AnimatedSprite2D")
	a.sprite_frames = load("res://assets/characters/ninja_frames.tres")
	for w: Variant in player.get("owned_weapon_nodes"):
		if is_instance_valid(w):
			(w as Node2D).visible = false
	for w: Node in player.find_children("*WeaponBack*", "", true, false) + player.find_children("*BackMount*", "", true, false):
		w.set("visible", false)
	var cam := Camera2D.new()
	main.add_child(cam)
	cam.zoom = Vector2(2, 2)
	cam.global_position = home
	cam.make_current()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var lt := Late.new()
	lt.cb = late
	lt.process_priority = 1000
	main.add_child(lt)
	await step(60)
	if part.contains("e"):
		await part_e()
	if part.contains("q"):
		face = "right"
		await part_q()
	if part.contains("r"):
		await part_r()
	print("NINJA bitti ", n)
	quit()
