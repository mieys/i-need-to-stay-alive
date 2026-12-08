extends SceneTree

## Madde 896 doğrulaması: GERÇEK player.tscn (yerel oyuncu, kendi _process'i sync çağırır) + remote_player.tscn (kukla,
## update_extra_state_from_net yolu) - shader gerçek renderer'da derleniyor mu, kaplama gövdeyle aynı kareyi gösteriyor mu.
## Satır 1: Talon / Lyra / Flint / Seraphine (yerel oyuncu, can %20); satır 2: Talon can %100 / %60 / %35 / %10; satır 3: kukla
## (peer 1234, varsayılan karakter, can %25). Oyuncunun kancası _physics_process'te - fizik AÇIK kalmalı. Çıktı out/dogrula_XX.png.

const CHARS: Array[int] = [1, 4, 9, 10]
const HPS: Array[float] = [1.0, 0.6, 0.35, 0.10]
const ZOOM := 3.0


func _initialize() -> void:
	_run.call_deferred()


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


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
	var hosts: Array = []
	for row in 2:
		for i in 4:
			var cid: int = CHARS[i] if row == 0 else 1
			gm.set("selected_char_id", cid)
			gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get("DEFS")[cid].get("skill", 1))
			var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
			world.add_child(p)
			p.scale = Vector2(0.5, 0.5) ## main.tscn'deki gibi
			p.global_position = Vector2(-90.0 + 60.0 * i, -45.0 + 60.0 * row)
			p.set("max_health", 100.0)
			p.set("health", 20.0 if row == 0 else 100.0 * HPS[i])
			hosts.append(p)
	var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	r.set("peer_id", 1234)
	world.add_child(r)
	r.scale = Vector2(0.5, 0.5)
	r.global_position = Vector2(-90.0, 75.0)
	await process_frame
	for c: Node in vp.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(ZOOM, ZOOM)
	cam.position = Vector2(-5.0, 0.0)
	world.add_child(cam)
	cam.make_current()
	if r.has_method("update_extra_state_from_net"):
		r.call("update_extra_state_from_net", 25.0, 100.0, 0.0, 0.0, false, false, [], {})
	await _wait_frames(10)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/yarali_beden/out")
	for k in 8:
		await _wait_frames(15) ## ~0,25 sn: idle 4 fps
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("dogrula_%02d.png" % k))
	for h: Node in hosts + [r]:
		var o = h.get_meta(&"low_hp_wounds") if h.has_meta(&"low_hp_wounds") else null
		var body: AnimatedSprite2D = h.get("anim")
		if o == null:
			print("SHOT kaplama YOK ", h.name, " hp=", h.get("health"))
		else:
			print("SHOT kaplama ", h.name, " vis=", o.visible, " anim=", o.animation, "/", body.animation, " frame=", o.frame, "/", body.frame,
				" dmg=", (o.material as ShaderMaterial).get_shader_parameter("damage"), " body_mat=", body.material)
	print("SHOT bitti")
	quit()
