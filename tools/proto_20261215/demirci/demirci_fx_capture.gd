extends SceneTree

## Bram efekt prototipi cekimi (fx_proto.gd): gercek player.tscn (kok olcek 0.5, kamera zoom 2 = oyun), her yetenek x 3 secenek,
## zaman elle adimlanir (0,1 sn). Gizli masaustunde: demirci_fx_run.ps1. Cikti DMC_DIR/<Q|E|R>_<A|B|C>_<kare>.png.

const HOME := Vector2(3000.0, 3000.0)
const DEMIRCI := 17
const VARS := ["A", "B", "C"]
const SKILLS := {"Q": 3.4, "E": 3.0, "R": 3.0}
const FOES := {"Q": [Vector2(58, -18), Vector2(-62, 26)], "E": [Vector2(200, -20), Vector2(-60, 22)], "R": [Vector2(210, -60), Vector2(-220, 50)]}
const DT := 0.1
const ProtoScript := preload("res://tools/proto_20261215/demirci/fx_proto.gd")

var _dir: String = OS.get_environment("DMC_DIR")
var _world: Node2D
var _cam: Camera2D
var _players: Array = []
var _fx: Array = []
var _foes: Array = []
var _anim_pos: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _pose(p: Node2D, skill: String, t: float) -> void:
	var a: AnimatedSprite2D = p.get("anim")
	var nm: String = "idle_down"
	var f: int = int(t * 4.0) % 4
	if skill == "Q" and t < 0.35:
		nm = "roar_down"
		f = mini(2, int(t / 0.35 * 3.0))
	elif skill == "E" and t < 0.33:
		nm = "slam_down"
		f = mini(3, int(t / 0.33 * 4.0))
	elif skill == "R" and t < 0.6:
		nm = "power_down"
		f = mini(3, int(t / 0.6 * 4.0))
	a.animation = nm
	a.frame = f
	a.pause()
	var g: AnimatedSprite2D = a.get_node_or_null("ProtoGlow")
	if g:
		g.animation = nm
		g.frame = f
		g.pause()


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", DEMIRCI)
	gm.set("selected_character", int(chars.DEFS[DEMIRCI]["skill"]))
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	var bg := ColorRect.new()
	bg.color = Color(0.20, 0.36, 0.22)
	bg.position = Vector2(-2000, -2000)
	bg.size = Vector2(20000, 10000)
	bg.z_index = -100
	_world.add_child(bg)
	var enemy_scene: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn")
	for i in VARS.size():
		var base: Vector2 = HOME + Vector2(i * 3000.0, 0.0)
		for gx in range(-14, 15):
			for gy in range(-9, 10):
				var dot := ColorRect.new()
				dot.color = Color(0.17, 0.31, 0.19)
				dot.size = Vector2(3, 3)
				dot.position = base + Vector2(gx * 40, gy * 40)
				dot.z_index = -99
				_world.add_child(dot)
		var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
		_world.add_child(p)
		p.global_position = base
		p.scale = Vector2(0.5, 0.5)
		_players.append(p)
		var fl: Array = []
		for off: Vector2 in [Vector2(85, -30), Vector2(-100, 40)]:
			var e: Node2D = enemy_scene.instantiate()
			fl.append(e)
			_world.add_child(e)
			e.global_position = base + off
			e.set("speed", 0.0)
			e.set("max_health", 9.0e6)
			e.set("health", 9.0e6)
		_foes.append(fl)
	await _frames(20)
	for i in _players.size():
		var p: Node2D = _players[i]
		p.set_physics_process(false)
		p.set_process(false)
		var pc: Camera2D = p.get_node_or_null("Camera2D")
		if pc:
			pc.enabled = false
		var a: AnimatedSprite2D = p.get("anim")
		var g := AnimatedSprite2D.new()
		g.name = "ProtoGlow"
		g.sprite_frames = a.sprite_frames
		g.centered = a.centered
		g.offset = a.offset
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		g.modulate.a = 0.0
		a.add_child(g)
		var pair: Array = []
		_anim_pos = a.position
		for layer: String in ["back", "addb", "front", "addf"]:
			var n: Node2D = ProtoScript.new()
			n.set("variant", VARS[i])
			n.set("layer", layer)
			n.set("P", a.scale.x)
			n.set("F", a.position + Vector2(0.0, (41.0 - 24.0 + a.offset.y) * a.scale.x))
			n.z_index = -1 if layer in ["back", "addb"] else 1
			p.add_child(n)
			pair.append(n)
		_fx.append(pair)
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2.0, 2.0)
	_cam.position_smoothing_enabled = false
	_world.add_child(_cam)
	_cam.make_current()
	for skill: String in SKILLS:
		var n_frames: int = int(round(float(SKILLS[skill]) / DT))
		for i in _players.size():
			for e: Node2D in _foes[i]:
				e.call("_remove_burn_status_fx")
		for f in n_frames:
			var t: float = f * DT
			for i in _players.size():
				var p: Node2D = _players[i]
				var base: Vector2 = p.global_position
				var offs: Array = (FOES[skill] as Array).duplicate()
				if skill == "E":
					offs[0] = (offs[0] as Vector2).lerp(Vector2(52, -20), clampf((t - 0.4) / 2.0, 0.0, 1.0))
				for j in _foes[i].size():
					var e: Node2D = _foes[i][j]
					e.global_position = base + offs[j]
					if skill == "E" and t >= 0.35 and (offs[j] as Vector2).length() < 80.0:
						e.call("_spawn_burn_status_fx")
				_pose(p, skill, t)
				var cfx: Dictionary = {}
				for n: Node2D in _fx[i]:
					n.set("skill", skill)
					n.set("t", t)
					n.set("foes", offs)
					n.queue_redraw()
					cfx = n.call("char_fx")
				var a: AnimatedSprite2D = p.get("anim")
				var gl: AnimatedSprite2D = a.get_node("ProtoGlow")
				a.modulate = cfx["mod"]
				a.position = _anim_pos + (cfx["shake"] as Vector2) * a.scale.x
				gl.modulate = cfx["glow"]
				var gs: float = cfx["gscale"]
				gl.scale = Vector2(gs, gs)
				gl.position = Vector2(0.0, (41.0 - 24.0 + a.offset.y) * (1.0 - gs))
				_cam.global_position = base + Vector2(0, -6)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_dir.path_join("%s_%s_%02d.png" % [skill, VARS[i], f]))
		print("KARE %s %d" % [skill, n_frames])
	print("BITTI")
	quit()
