extends Node

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const AtmosphereScript: GDScript = preload("res://scripts/atmosphere.gd")
const UiAnimScript: GDScript = preload("res://scripts/ui_anim.gd")
const DamlaScript: GDScript = preload("res://scripts/damla_islatma.gd")


class Catcher extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			errors.append(rationale if rationale != "" else code)


func _deferred_after_free(owner_obj: Object, method: StringName, extra: Array) -> Array[String]:
	var c := Catcher.new()
	OS.add_logger(c)
	var n := Node2D.new()
	add_child(n)
	var args: Array = [method, n]
	args.append_array(extra)
	owner_obj.callv("call_deferred", args)
	n.free()
	await get_tree().process_frame
	await get_tree().process_frame
	OS.remove_logger(c)
	return c.errors


func test_vision_fog_manage_fx_survives_a_node_freed_before_the_deferred_call() -> void:
	var fog: Object = VisionFogScript.new()
	var errors: Array[String] = await _deferred_after_free(fog, &"_manage_fx", [])
	fog.free()
	assert(errors.is_empty(), "ertelenen _manage_fx silinen FX için motor hatası basmamalı: %s" % str(errors))


func test_atmosphere_attach_glow_survives_a_node_freed_before_the_deferred_call() -> void:
	var atmo: Object = AtmosphereScript.new()
	var errors: Array[String] = await _deferred_after_free(atmo, &"_attach_glow", [{}])
	atmo.free()
	assert(errors.is_empty(), "ertelenen _attach_glow silinen düğüm için motor hatası basmamalı: %s" % str(errors))


func test_ui_anim_root_child_survives_a_node_freed_before_the_deferred_call() -> void:
	var anim: Object = UiAnimScript.new()
	var errors: Array[String] = await _deferred_after_free(anim, &"_on_root_child", [])
	anim.free()
	assert(errors.is_empty(), "ertelenen _on_root_child silinen düğüm için motor hatası basmamalı: %s" % str(errors))


func test_slime_drop_keeps_flying_quietly_when_its_target_is_freed() -> void:
	var holder := Node2D.new()
	add_child(holder)
	var target := Node2D.new()
	add_child(target)
	target.global_position = Vector2(60.0, 0.0)
	var c := Catcher.new()
	OS.add_logger(c)
	DamlaScript.throw(holder, [target], true)
	await get_tree().process_frame
	target.free()
	await get_tree().create_timer(DamlaScript.FLIGHT + DamlaScript.SPLASH_LIFE + 0.2).timeout
	OS.remove_logger(c)
	holder.free()
	assert(c.errors.is_empty(), "hedef uçuş sırasında silinince motor hatası basılmamalı: %s" % str(c.errors.slice(0, 3)))


func test_beam_cleanup_timer_is_quiet_when_the_beam_freed_itself() -> void:
	var was: Node = get_tree().current_scene
	get_tree().current_scene = self
	var proto := Node2D.new()
	proto.name = "Isin"
	var scene := PackedScene.new()
	scene.pack(proto)
	proto.free()
	var c := Catcher.new()
	OS.add_logger(c)
	load("res://scripts/mission_player_copy.gd")._spawn_beam_fx(scene, Vector2.ZERO, Vector2(10.0, 0.0))
	get_node("Isin").free()
	await get_tree().create_timer(0.8).timeout
	OS.remove_logger(c)
	get_tree().current_scene = was
	assert(c.errors.is_empty(), "kendi silinen ışın için hata basmamalı: %s" % str(c.errors))


class FakeBoss extends Node2D:
	var ability_move_lock: float = 0.0

	func emit_ability_vfx(_name: String, _data: Dictionary) -> void:
		pass


func test_delayed_boss_shots_are_quiet_when_the_target_left() -> void:
	var kit: RefCounted = load("res://scripts/kardes_boss.gd").new()
	var boss := FakeBoss.new()
	add_child(boss)
	kit.e = boss
	var target := Node2D.new()
	add_child(target)
	kit._begin_fireballs(target)
	target.free()
	var c := Catcher.new()
	OS.add_logger(c)
	for item: Dictionary in kit._queue:
		(item["fn"] as Callable).call()
	OS.remove_logger(c)
	boss.free()
	assert(c.errors.is_empty(), "ayrılan hedef için hata basmamalı: %s" % str(c.errors))


func test_showcase_late_bind_is_quiet_when_the_layer_is_already_gone() -> void:
	var sc: Control = (load("res://scripts/character_showcase.gd") as GDScript).new()
	add_child(sc)
	var layer := CanvasLayer.new()
	add_child(layer)
	var c := Catcher.new()
	OS.add_logger(c)
	sc.call_deferred("_bind_late", layer)
	layer.free()
	await get_tree().process_frame
	await get_tree().process_frame
	OS.remove_logger(c)
	sc.free()
	assert(c.errors.is_empty(), "silinen katman geç bağlanırken hata basmaz: %s" % str(c.errors))


func test_showcase_leaving_the_tree_with_its_stage_is_quiet() -> void:
	var wrapper := Node.new()
	get_tree().root.add_child(wrapper)
	var sc: Control = (load("res://scripts/character_showcase.gd") as GDScript).new()
	wrapper.add_child(sc)
	var stage := Node2D.new()
	get_tree().root.add_child(stage)
	sc.set("_main", stage)
	var c := Catcher.new()
	OS.add_logger(c)
	get_tree().root.remove_child(wrapper)
	OS.remove_logger(c)
	wrapper.free()
	await get_tree().process_frame
	await get_tree().process_frame
	var freed: bool = not is_instance_valid(stage)
	assert(c.errors.is_empty() and freed, "gösteri ağaçtan çıkarken sahnesini hatasız bırakır: %s %s" % [str(freed), str(c.errors)])


func test_remote_bow_without_a_held_arrow_still_redraws() -> void:
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate() as Node2D
	add_child(puppet)
	puppet.setup(78, 5, "Dost")
	puppet.call("update_weapon_visuals", ["yay"])
	var icon: AnimatedSprite2D = (puppet.get("_weapon_icons") as Array)[0]
	var held: Node = icon.get_node_or_null("HeldArrow")
	if held != null:
		icon.remove_child(held)
		held.free()
	var c := Catcher.new()
	OS.add_logger(c)
	puppet.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": 1.0, "direction_y": 0.0, "hold_duration": 0.0})
	await get_tree().create_timer(0.3).timeout
	OS.remove_logger(c)
	var playing: String = String(icon.animation)
	puppet.free()
	assert(c.errors.is_empty() and playing == "draw", "ok yokken de yay gerilir: %s %s" % [playing, str(c.errors)])


func test_remote_bow_redraw_is_quiet_when_the_weapons_are_rebuilt() -> void:
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate() as Node2D
	add_child(puppet)
	puppet.setup(77, 5, "Dost")
	puppet.call("update_weapon_visuals", ["yay"])
	var icon: Node2D = (puppet.get("_weapon_icons") as Array)[0]
	assert(icon is AnimatedSprite2D and (icon as AnimatedSprite2D).sprite_frames.has_animation("draw"), "kurulum: yay germe klibi")
	var c := Catcher.new()
	OS.add_logger(c)
	puppet.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": 1.0, "direction_y": 0.0, "hold_duration": 0.0})
	puppet.call("update_weapon_visuals", ["dagger"])
	await get_tree().create_timer(0.4).timeout
	OS.remove_logger(c)
	puppet.free()
	assert(c.errors.is_empty(), "silah değişince germe zamanlayıcısı hata basmamalı: %s" % str(c.errors))
