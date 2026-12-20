extends Node

const WeaponHitFx := preload("res://scripts/weapon_hit_fx.gd")

var _made: Array[Node] = []


func _cleanup() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func _new_fx_nodes(before: Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for c in get_children():
		if not before.has(c) and c is Node2D and not _made.has(c):
			out.append(c as Node2D)
	return out


func test_projectile_impact_is_smaller() -> void:
	assert(WeaponHitFx.SCALE < 1.0)
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	for path in ["res://scenes/tabanca_projectile.tscn", "res://scenes/arrow_projectile.tscn", "res://scenes/fire_projectile.tscn"]:
		var proj: Node2D = (load(path) as PackedScene).instantiate() as Node2D
		add_child(proj)
		_made.append(proj)
		var base: Vector2 = ((proj.get("impact_scene") as PackedScene).instantiate() as Node2D).scale
		var want: Vector2 = base * float(proj.get("impact_scale")) * WeaponHitFx.SCALE
		var before: Array = get_children()
		proj.call("_spawn_impact")
		var fx: Array[Node2D] = _new_fx_nodes(before)
		assert(fx.size() == 1, "%s isabet efekti" % path)
		assert(fx[0].scale.is_equal_approx(want), "%s küçük: %s != %s" % [path, fx[0].scale, want])
		assert(fx[0].visible == WeaponHitFx.ENABLED, "%s görünürlük ayara uyar" % path)
		_made.append(fx[0])
	get_tree().current_scene = prev
	_cleanup()


func test_melee_and_net_payloads_use_scale() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/weapon.gd")
	assert(src.contains("fx.scale *= aoe_radius_multiplier * WeaponHitFx.SCALE"))
	assert(src.contains("\"scale_mult\": aoe_radius_multiplier * WeaponHitFx.SCALE"))
	assert(src.contains("WeaponHitFx.NET_KEY:"))
	var net: String = FileAccess.get_file_as_string("res://scripts/network_manager.gd")
	assert(net.contains("extra_data.has(\"%s\")" % WeaponHitFx.NET_KEY))
	assert(net.count("weapon_hit_fx.gd\").apply(") == 2, "uzak isabet + uzak yakın dövüş aynı ayara uyar")
	assert(src.count("WeaponHitFx.apply(fx)") == 2)
