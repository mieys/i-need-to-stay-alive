extends SceneTree

## Madde 899 doğrulaması: GERÇEK player.tscn (oyundaki 0.5 kök ölçeği) gerçek _finalize_death yolundan ölür (ağır darbe,
## farklı yönlerden) -> ertelenen _try_gib -> PlayerGibs sahnede; + remote_player.tscn kuklası apply_gib ("gib" paketi yolu).
## Üst satır: Talon (soldan), Lyra (sağdan), Flint (yukarıdan), Seraphine (aşağıdan); alt satır: kukla Ulric (sağ üstten) +
## hafif darbeyle ölen Talon (parçalanMAMALI). Çıktı out/dogrula_XX.png. Çalıştırma: oyun_dogrula_run.ps1 (gizli masaüstü).

const CHARS: Array[int] = [1, 4, 9, 10]
const DIRS: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)] ## saldırganın durduğu yan
const ZOOM := 3.0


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
	p.set("max_health", 100.0)
	p.set("health", 100.0)
	return p


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var nm: Node = root.get_node("NetworkManager")
	nm.set("is_multiplayer_active", false)
	var vp := SubViewport.new()
	vp.size = Vector2i(900, 560)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.4784, 0.6784, 0.3333)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	vp.add_child(bg)
	var world := Node2D.new()
	vp.add_child(world)
	var players: Array = []
	for i in 4:
		players.append(_make_player(gm, world, CHARS[i], Vector2(-105.0 + 70.0 * i, -35.0)))
	var light: Node2D = _make_player(gm, world, 1, Vector2(-35.0, 50.0))
	var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	r.set("peer_id", 1234)
	world.add_child(r)
	r.scale = Vector2(0.5, 0.5)
	r.global_position = Vector2(-105.0, 50.0)
	r.set("char_id", 12)
	(r.get("anim") as AnimatedSprite2D).sprite_frames = load("res://assets/characters/shaman_frames.tres") as SpriteFrames
	(r.get("anim") as AnimatedSprite2D).play(&"idle_down")
	await process_frame
	for c: Node in vp.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(ZOOM, ZOOM)
	cam.position = Vector2(0.0, 5.0)
	world.add_child(cam)
	cam.make_current()
	await _wait_frames(20)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/parcalanma/out")
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join("dogrula_00.png"))
	## Ölümler: gerçek take_damage -> die() yolu diriltme hakkı sorgusu (await) yaptığı için doğrudan kalıcı ölüm dalı çağrılır.
	## Oyunda yerel oyuncu = GameManager.selected_char_id; burada 4 yerel oyuncu olduğu için her ölümden önce kendi karakteri seçilir
	## ve ertelenen _try_gib bir karede biter (yoksa hepsi son seçilenin şapka ayarını okur - 1. doğrulamadaki hata).
	for i in 4:
		var p: Node2D = players[i]
		gm.set("selected_char_id", CHARS[i])
		var src := Node2D.new()
		world.add_child(src)
		src.global_position = p.global_position + DIRS[i] * 40.0
		p.call("_note_killing_blow", 70.0, src)
		p.set("health", 0.0)
		p.call("_finalize_death")
		await process_frame
	gm.set("selected_char_id", 1)
	light.call("_note_killing_blow", 5.0, null)
	light.set("health", 0.0)
	light.call("_finalize_death")
	r.call("apply_gib", &"hurt_down", 1, 4242, Vector2(-0.7, 0.7))
	for k in range(1, 30):
		await _wait_frames(5 if k < 24 else 60)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("dogrula_%02d.png" % k))
	var n := 0
	for c in world.get_children():
		if c is PlayerGibs:
			n += 1
	print("SHOT parcalar ", n, " (beklenen 5: 4 agir + kukla)")
	for p: Node2D in players + [light, r]:
		print("SHOT beden ", p.name, " gorunur=", (p.get("anim") as AnimatedSprite2D).visible)
	quit()
