extends SceneTree

var _a := 0
var _draw_us := 0
var _sim_us := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var caster := Node2D.new()
	scene.add_child(caster)
	for i in 40:
		var e := Node2D.new()
		e.add_to_group("enemies")
		scene.add_child(e)
		e.global_position = Vector2(200, 0).rotated(i * 0.6)
	var sw := Node2D.new()
	sw.set_script(load("res://scripts/vampir_bat_swarm.gd"))
	sw.set("authoritative", true)
	sw.set("caster", caster)
	sw.set("bat_count", 24)
	scene.add_child(sw)
	sw.set_physics_process(false)
	for l: Node2D in [sw.get("_back"), sw.get("_front")]:
		var cb: Callable = l.draw.get_connections()[0]["callable"]
		l.draw.disconnect(cb)
		l.draw.connect(func() -> void: _a = Time.get_ticks_usec())
		l.draw.connect(cb)
		l.draw.connect(func() -> void: _draw_us += Time.get_ticks_usec() - _a)
	var n := 600
	for f in n:
		var t := Time.get_ticks_usec()
		sw.call("_physics_process", 1.0 / 60.0)
		_sim_us += Time.get_ticks_usec() - t
		await process_frame
	print("MALIYET 24 yarasa: mantik %.3f ms, cizim %.3f ms / kare" % [_sim_us / 1000.0 / n, _draw_us / 1000.0 / n])
	quit()
