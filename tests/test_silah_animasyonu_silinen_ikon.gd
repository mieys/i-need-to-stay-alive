extends Node

## Silah ikonu, kritik animasyonu sürerken silinirse (uzak oyuncunun silah ikonları yeniden kurulunca) motor
## "Lambda capture at index 0 was freed" satırı basmamalı.

const Anim: GDScript = preload("res://scripts/weapon_crit_anim.gd")
const WeaponCatalogScript: GDScript = preload("res://scripts/weapon_catalog.gd")


class Capture extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text: String = code + " " + rationale
		if text.contains("Lambda capture"):
			lines.append(text)


func _run(melee: bool) -> Array[String]:
	var cap := Capture.new()
	OS.add_logger(cap)
	for key: String in WeaponCatalogScript.KEYS:
		if Anim.kind_of(key) == "":
			continue
		for wait: int in [1, 4, 9]:
			var host := Node2D.new()
			add_child(host)
			var icon := Node2D.new()
			host.add_child(icon)
			if melee:
				Anim.play_melee(host, icon, key, Vector2.RIGHT, Vector2.ZERO, Vector2(40, 0), 0.0, 0.0, Vector2.ONE, 0.1)
			else:
				Anim.play_ranged(host, icon, key, Vector2.RIGHT, Vector2.ZERO, Vector2.ONE, 6.0)
			for i in wait:
				await get_tree().process_frame
			icon.free()
			await get_tree().create_timer(0.5).timeout
			host.free()
	OS.remove_logger(cap)
	return cap.lines


func test_ranged_crit_animation_survives_a_freed_icon() -> void:
	var lines: Array[String] = await _run(false)
	assert(lines.is_empty(), "uzak silah: %d satır" % lines.size())


func test_melee_crit_animation_survives_a_freed_icon() -> void:
	var lines: Array[String] = await _run(true)
	assert(lines.is_empty(), "yakın silah: %d satır" % lines.size())
