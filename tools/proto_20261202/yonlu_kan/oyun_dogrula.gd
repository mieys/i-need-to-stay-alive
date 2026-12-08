extends SceneTree

## Madde 905 doğrulaması: GERÇEK player.tscn (0.5 kök ölçeği) gerçek take_damage(amount, source) yolundan 3'er kez farklı
## yönlerden vurulur -> fx_blood_splatter (hit_dir props) -> ground_blood (A/B rastgele). Sağ alttaki remote_player.tscn
## kuklası ise NetworkManager.broadcast_player_vfx("skill_scene", props.hit_dir) yolundan (diğer oyuncunun ekranı) kanar.
## Sahne kökü = world (current_scene; ground_blood oraya, "Harita"nın hemen arkasına girer). Çıktı out/dogrula_XX.png.
## Çalıştırma: oyun_dogrula_run.ps1 (gizli masaüstü).

const CHARS: Array[int] = [1, 9, 4]
const POS: Array[Vector2] = [Vector2(-70, -42), Vector2(70, -42), Vector2(-70, 48)]
const RP_POS := Vector2(70, 48)
## Saldırganın durduğu yan (oyuncuya göre), her oyuncu için 3 darbe; kukla için de 3.
const SIDES: Array = [
	[Vector2(-1, 0), Vector2(0.6, -0.8), Vector2(0, 1)],
	[Vector2(1, 0), Vector2(-0.3, -1), Vector2(-0.8, 0.6)],
	[Vector2(-0.7, -0.7), Vector2(1, 0.25), Vector2(-0.2, 1)],
	[Vector2(0.7, -0.7), Vector2(-1, 0), Vector2(0, -1)],
]
const ZOOM := 3.0
## Madde 906: hasar büyüklüğü - azami can 1000; Talon ufak (%1,5), Flint orta (%10), Lyra büyük (%30); kukla güç 0,5.
const DMG: Array[float] = [15.0, 100.0, 300.0]
const RP_POWER := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func _make_player(gm: Node, world: Node2D, cid: int, pos: Vector2) -> Node2D:
	gm.set("selected_char_id", cid)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get("DEFS")[cid].get("skill", 1))
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	world.add_child(p)
	p.scale = Vector2(0.5, 0.5) ## main.tscn'deki gibi
	p.global_position = pos
	p.set("max_health", 1000.0)
	p.set("health", 1000.0)
	return p


func _snap(out: String, k: int) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("dogrula_%02d.png" % k))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var nm: Node = root.get_node("NetworkManager")
	nm.set("is_multiplayer_active", false)
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var world := Node2D.new()
	world.name = "World"
	root.add_child(world)
	current_scene = world
	var harita := Node2D.new()
	harita.name = "Harita"
	world.add_child(harita)
	var bg := ColorRect.new()
	bg.color = Color(0.4784, 0.6784, 0.3333)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	harita.add_child(bg)
	var players: Array = []
	for i in CHARS.size():
		players.append(_make_player(gm, world, CHARS[i], POS[i]))
	var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	r.set("peer_id", 1234)
	world.add_child(r)
	r.scale = Vector2(0.5, 0.5)
	r.global_position = RP_POS
	r.set("char_id", 12)
	(r.get("anim") as AnimatedSprite2D).sprite_frames = load("res://assets/characters/shaman_frames.tres") as SpriteFrames
	(r.get("anim") as AnimatedSprite2D).play(&"idle_down")
	await process_frame
	for c: Node in world.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(ZOOM, ZOOM)
	cam.position = Vector2(0.0, 3.0)
	world.add_child(cam)
	cam.make_current()
	for p: Node2D in players:
		p.set("item_shield_hp", 0.0)
		p.set("mana_shield_on", false)
	await _wait_frames(20)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/yonlu_kan/out")
	await _snap(out, 0)
	var k := 1
	for hit in 3:
		for i in players.size():
			var p: Node2D = players[i]
			var src := Node2D.new()
			world.add_child(src)
			src.global_position = p.global_position + (SIDES[i][hit] as Vector2).normalized() * 40.0
			p.call("take_damage", DMG[i], src)
			src.queue_free()
		## Kukla: diğer oyuncunun ekranı - kasterin yolladığı paketle aynı (scene_path + position + props.hit_dir).
		var hd: Vector2 = -(SIDES[3][hit] as Vector2).normalized()
		nm.call("broadcast_player_vfx", 1234, "skill_scene", RP_POS,
			{"scene_path": "res://scenes/fx_blood_splatter.tscn", "position": hd * 8.0, "props": {"hit_dir": hd, "hit_power": RP_POWER}})
		for f in 6:
			await _wait_frames(2)
			await _snap(out, k)
			k += 1
		await _wait_frames(20)
	await _wait_frames(30)
	await _snap(out, k)
	var shapes := {}
	for n in world.get_children():
		if n.name.begins_with("GroundBlood"):
			var s: int = int(n.get("shape"))
			shapes[s] = int(shapes.get(s, 0)) + 1
	print("SHOT kareler ", k + 1, " lekeler (0 yuvarlak/1 yelpaze/2 fiskirma) ", shapes)
	quit()
