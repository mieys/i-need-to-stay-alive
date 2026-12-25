extends SceneTree

## Evcil / ruhani onizleme senaryolarinin goruntulu denetimi. SENARYO_PLAN="pet:fok,spirit:can" SENARYO_SURE=sn SENARYO_ARA=sn SENARYO_TAG=ad
## -> tools/antrenman/out/senaryo/<tag>_<tur>_<anahtar>.png (kare kare tek sayfa) + olay satirlari.

const W := 700
const H := 560
const CELL := Vector2i(700, 320)
const COLS := 3

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/antrenman/out/senaryo")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	(load("res://scripts/meta_progress.gd") as GDScript).call("set_path_override", "user://senaryo_cekim.cfg")
	var tag: String = OS.get_environment("SENARYO_TAG")
	var span: float = maxf(2.0, OS.get_environment("SENARYO_SURE").to_float())
	var gap: float = maxf(0.1, OS.get_environment("SENARYO_ARA").to_float())
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	current_scene = host
	var sc: Control = (load("res://scripts/character_showcase.gd") as GDScript).new()
	host.add_child(sc)
	sc.position = Vector2.ZERO
	var boy: int = OS.get_environment("SENARYO_BOY").to_int()
	sc.size = Vector2(W, boy if boy > 0 else H)
	for step: String in OS.get_environment("SENARYO_PLAN").split(",", false):
		var p: PackedStringArray = step.split(":")
		var cid: int = int(p[2]) if p.size() > 2 else 1
		sc.call("show_demo", cid, p[0], p[1])
		var guard: float = 0.0
		while sc.call("demo_player") == null or sc.get("_building") or str((sc.get("_running") as Dictionary).get("key", "")) != p[1]:
			await _wait(0.1)
			guard += 0.1
			if guard > 90.0:
				print("SENARYO %s acilmadi" % step)
				quit(1)
				return
		var story: Dictionary = (load("res://scripts/showcase_scenarios.gd") as GDScript).call("get_for", p[0], p[1])
		var len: float = span if OS.get_environment("SENARYO_SURE") != "0" else float(story.get("sure", 8.0))
		await _film(sc, "%s_%s_%s" % [tag, p[0], p[1]], len, gap if OS.get_environment("SENARYO_SURE") != "0" else len / 12.0)
	quit(0)


func _film(sc: Control, name: String, span: float, gap: float) -> void:
	var n: int = int(ceil(span / gap))
	var rows: int = int(ceil(float(n) / COLS))
	var cw: int = CELL.x
	var ch: int = CELL.y
	var sheet := Image.create(cw * COLS, ch * rows, false, Image.FORMAT_RGBA8)
	var t0: int = Time.get_ticks_msec()
	for i in range(n):
		while Time.get_ticks_msec() - t0 < int(gap * 1000.0 * (i + 1)):
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = (sc.get("_vp") as SubViewport).get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var band: int = mini(img.get_height(), roundi(float(img.get_width()) * CELL.y / CELL.x))
		img = img.get_region(Rect2i(0, (img.get_height() - band) / 2, img.get_width(), band))
		img.resize(cw, ch, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % COLS) * cw, (i / COLS) * ch))
		var pl: Node2D = sc.call("demo_player")
		if pl != null:
			var alive: Array = sc.call("demo_foes")
			print("SENARYO %s t=%.1f can=%d/%d kalkan=%d/%d yaratik=%d ruh=%s konum=%s" % [name, (Time.get_ticks_msec() - t0) / 1000.0, pl.get("health"), pl.get("max_health"),
				pl.get("item_shield_hp"), pl.get("item_shield_max"), alive.size(), pl.get("spirit_state"), pl.global_position.round()])
	sheet.save_png(_out.path_join(name + ".png"))
	print("SENARYO_SAYFA %s" % name)
