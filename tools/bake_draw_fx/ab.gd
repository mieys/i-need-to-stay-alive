extends SceneTree

## Sahne A/B: AB_SCENES="etiket=res://x.tscn,etiket2=res://y.tscn", AB_N (eşzamanlı kopya, ölü olan yeniden doğar), AB_ROUNDS (ardışık tur).
## Çıktı: "AB <etiket> mean=.. p50=.. p95=.. ms (CPU kare süresi, vsync kapalı)". Sıra tur tur karışık (gürültüyü dağıtır).
var _n: int = int(OS.get_environment("AB_N")) if OS.get_environment("AB_N") != "" else 40
var _rounds: int = int(OS.get_environment("AB_ROUNDS")) if OS.get_environment("AB_ROUNDS") != "" else 3
var _scene: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _measure(ps: PackedScene, sec: float) -> Array:
	var made: Array = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	var out: Array = []
	var f := 0
	while float(Time.get_ticks_usec() - t0) / 1e6 < sec:
		await process_frame
		var now := Time.get_ticks_usec()
		if f > 15:
			out.append(float(now - last) / 1000.0)
		last = now
		f += 1
		for i in range(made.size() - 1, -1, -1):
			if not is_instance_valid(made[i]) or made[i].is_queued_for_deletion():
				made.remove_at(i)
		while made.size() < _n:
			var inst: Node2D = ps.instantiate()
			_scene.add_child(inst)
			inst.global_position = Vector2(randf_range(-300, 300), randf_range(-160, 160))
			inst.rotation = randf() * TAU
			made.append(inst)
	for m in made:
		if is_instance_valid(m):
			m.queue_free()
	await process_frame
	return out


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
	_scene = Node2D.new()
	root.add_child(_scene)
	var cam := Camera2D.new()
	_scene.add_child(cam)
	cam.make_current()
	var items: Array = []
	for kv in OS.get_environment("AB_SCENES").split(",", false):
		var p: PackedStringArray = kv.split("=")
		items.append([p[0], load(p[1]) as PackedScene])
	var acc: Dictionary = {}
	for it in items:
		acc[it[0]] = []
	for r in range(_rounds):
		for it in items:
			var a: Array = await _measure(it[1], 3.0)
			acc[it[0]].append_array(a)
	for it in items:
		var a: Array = acc[it[0]]
		a.sort()
		var s := 0.0
		for v in a:
			s += v
		print("AB %s n=%d mean=%.3f p50=%.3f p95=%.3f" % [it[0], _n, s / maxf(1.0, a.size()), a[a.size() / 2], a[int(a.size() * 0.95)]])
	quit()
