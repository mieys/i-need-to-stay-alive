extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

var _saved_weapons: Array = []
var _prev_scene: Node = null


func _begin(keys: Array) -> Node2D:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = []
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	for k in keys:
		_buy(p, str(k))
	return p


func _buy(p: Node2D, key: String) -> void:
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(key, 1, 0))
	assert(p.buy_weapon_copy(key, 1), "%s alınabilmeli" % key)


func _end(p: Node) -> void:
	p.queue_free()
	GameManager.owned_weapons = _saved_weapons
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func _trait_path(w: Node) -> String:
	var b: Node = w.get("enchant_behavior")
	return b.get_script().resource_path if b != null else ""


func _keys(p: Node) -> Array:
	return p.owned_weapon_nodes.map(func(w: Node) -> String: return str(w.get_meta("shop_key", "")))


func test_mirror_copies_have_the_same_trait_and_stats_as_their_source() -> void:
	var p: Node2D = _begin(["fire_staff", "lightning_staff", "yay"])
	p.call("_skill_talon_mirror_form")
	assert(p.owned_weapon_nodes.size() == 6)
	for i in range(3):
		var src: Node = p.owned_weapon_nodes[i]
		var copy: Node = p.owned_weapon_nodes[i + 3]
		assert(_trait_path(src) != "" and _trait_path(copy) == _trait_path(src),
				"%s kopyasının özelliği aynı olmalı: %s / %s" % [_keys(p)[i], _trait_path(src), _trait_path(copy)])
		assert(copy.get("enchant_stats") == src.get("enchant_stats") or str(src.get_meta("combo_sig", "")) != "")
		assert((copy.get("enchant_behavior").get("combos") as Array).is_empty(), "kopya kombo taşımaz")
	assert(p.owned_weapon_nodes[3].get("enchant_behavior").replaces_shot(), "ateş asası kopyası da alev püskürtür")
	p.call("_end_talon_mirror_form")
	assert(p.owned_weapon_nodes.size() == 3)
	_end(p)


func test_buying_and_selling_during_mirror_form_keeps_slots_in_order() -> void:
	var p: Node2D = _begin(["dagger"])
	p.call("_skill_talon_mirror_form")
	assert(p.get_max_owned_weapons() == 3 and p.get_weapon_display_slots() == 6)
	_buy(p, "fire_staff")
	assert(_keys(p) == ["dagger", "fire_staff", "dagger"], "yeni silah asıl yuvaya girer: %s" % str(_keys(p)))
	assert(_trait_path(p.owned_weapon_nodes[1]) != "", "formda alınan silah özelliğini alır")
	_buy(p, "yay")
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry("tabanca", 1, 0))
	assert(not p.buy_weapon_copy("tabanca", 1), "formdayken 4. kalıcı silah alınamaz")
	GameManager.owned_weapons.pop_back()
	assert(p.remove_owned_weapon(0))
	GameManager.owned_weapons.remove_at(0)
	assert(_keys(p) == ["fire_staff", "yay"], "satılan silahın kopyası da gider: %s" % str(_keys(p)))
	p.call("_end_talon_mirror_form")
	assert(_keys(p) == ["fire_staff", "yay"])
	_end(p)


func test_upgrading_the_source_during_mirror_form_updates_the_copy() -> void:
	var p: Node2D = _begin(["fire_staff"])
	p.call("_skill_talon_mirror_form")
	p.apply_enchant_choice({"type": "plus", "slot": 0})
	var src: Node = p.owned_weapon_nodes[0]
	var copy: Node = p.owned_weapon_nodes[1]
	assert(copy.get("enchant_stats") == src.get("enchant_stats"))
	assert(copy.get("enchant_glow_tier") == src.get("enchant_glow_tier"))
	p.call("_end_talon_mirror_form")
	_end(p)


func test_remote_side_draws_the_copy_beam_next_to_the_original() -> void:
	var rp: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	rp._start_beam_vfx("lightning", Vector2(100.0, 0.0), {})
	var primary: Node = rp._beam_fx
	rp._mirror_beam_vfx("beam_start", Vector2(0.0, 100.0), {"mc": 7, "ws": 3})
	rp._mirror_beam_vfx("rbeam_start", Vector2(0.0, -100.0), {"mc": 8, "ws": 4})
	assert(rp._beam_fx == primary and is_instance_valid(primary), "kopya asıl ışını silmez")
	assert(rp._mirror_beams.size() == 2)
	rp._mirror_beam_vfx("beam_update", Vector2(0.0, 120.0), {"mc": 7})
	rp._mirror_beam_vfx("rbeam_update", Vector2(0.0, -120.0), {"mc": 8})
	rp._mirror_beam_vfx("rbeam_hit", Vector2.ZERO, {"mc": 8, "ps": [Vector2.ONE]})
	rp._mirror_beam_vfx("beam_stop", Vector2.ZERO, {"mc": 7})
	assert(rp._mirror_beams.size() == 1 and rp._beam_fx == primary and not primary.is_queued_for_deletion())
	rp._expire_mirror_beams(true)
	assert(rp._mirror_beams.is_empty())
	rp.queue_free()
