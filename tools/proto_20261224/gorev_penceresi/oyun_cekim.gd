extends SceneTree

const OUT := "res://tools/proto_20261224/gorev_penceresi/out/oyun_%s.png"


func _initialize() -> void:
	create_timer(55.0).timeout.connect(func() -> void: quit(3))
	_run.call_deferred()


func wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(n: String) -> void:
	await wait(12)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % n))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var Q: GDScript = load("res://scripts/menu_quests.gd")
	var C: GDScript = load("res://scripts/contracts.gd")
	var now: int = Q.local_now()
	var day: Array = Q.defs("day", now)
	var week: Array = Q.defs("week", now)
	for phone: bool in [false, true]:
		Q.set_path_override("user://cekim_q.cfg")
		C.set_path_override("user://cekim_c.cfg")
		Q._save({"progress": {day[2]["id"]: int(day[2]["target"] * 0.6), week[1]["id"]: 3}, "ready": {day[1]["id"]: 20}, "paid": {day[0]["id"]: now}})
		C._save({"progress": {"dk_kills": 120, "any_kills": 1500}, "ready": {"dk_time": 30}, "done": {"dk_boss": now}})
		if phone:
			load("res://scripts/mobile_ui.gd").enabled = true
		change_scene_to_file("res://scenes/main_menu.tscn")
		await wait(30)
		load("res://scripts/localization.gd").apply("tr")
		var p: Control = current_scene.find_child("QuestPanel", true, false)
		p.show_tab(0)
		await wait(60)
		var sfx: String = "_tel" if phone else ""
		print("AK ", sfx, " ", p.get_global_rect(), " kart ", current_scene.find_child("LastPick" if phone else "TreeCard", true, false).get_global_rect())
		await shot("gunluk" + sfx)
		if phone:
			continue
		var b: Button = p.find_child("Claim", true, false)
		b.pressed.emit()
		await wait(5)
		await shot("alindi")
		p.show_tab(1)
		await shot("hafta")
		p.show_tab(2)
		await shot("harita")
		current_scene._set_menu_parts_visible(false)
		print("AK gizli: ", not p.visible, " kart gizli: ", not current_scene.find_child("TreeCard*", true, false).visible)
		current_scene._set_menu_parts_visible(true)
		load("res://scripts/localization.gd").apply("en")
		p.show_tab(0)
		await shot("en")
	quit()
