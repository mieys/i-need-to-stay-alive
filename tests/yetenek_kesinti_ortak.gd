extends Node

## test_yetenek_kesinti.gd ve test_yetenek_kesinti_sahne.gd ortak gövdesi: her karakter x her yetenek (Q / E / R, bütün evrimler alınmış).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const DummyScene: PackedScene = preload("res://scenes/creatures/enemy_slime1.tscn")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const SLOTS: Array = ["skill", "skill2", "skill3"]
const HELD_FLAGS: Array = ["_dmc_e_active", "_hadime_q_active", "_hadime_nightmare_active", "_shaman_golem_active", "_oakley_holding",
	"_cadi_broom_active", "_cadi_q_active", "_pembe_r_active", "_pembe_e_active", "_matthew_ball_active", "_vampir_bats_active",
	"_vampir_bat_form_active"]
const STATE_FLAGS: Array = ["is_invisible", "is_shielded", "is_stunned", "is_indoors", "is_in_merchant_zone", "in_limbo", "_menu_input_locked",
	"_paladin_movement_locked", "_talon_dashing", "_evo_dash_lock", "_korsan_leaping", "_matthew_q_dashing", "is_buyucu_channeling",
	"_shaman_golem_jumping", "_pembe_charging"]

var _dummies: Array = []
var _saved_tps: int = 60
var _saved_steps: int = 8


func _fast() -> void:
	_saved_tps = Engine.physics_ticks_per_second
	_saved_steps = Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = 4.0


func _slow() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = _saved_tps
	Engine.max_physics_steps_per_frame = _saved_steps


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _spawn(cid: int, set_idx: int) -> Node:
	GameManager.reset()
	GameManager.selected_char_id = cid
	GameManager.selected_character = int(Characters.get_def(cid)["skill"])
	GameManager.selected_spiritual = "adc"
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.global_position = Vector2(1000.0, 1000.0)
	p.level = 20
	p.max_health = 100000.0
	p.health = 100000.0
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	for k in ["tabanca", "uzunkilic"]:
		p.buy_weapon_copy(k, 1, true)
	for sl in SLOTS:
		for d in SkillEvolutions.slot_list(cid, sl):
			p.apply_skill_evolution(str(d["id"]))
	for i in 5:
		var e: Node2D = DummyScene.instantiate()
		e.set("speed", 0.0)
		e.set("max_health", 1.0e9)
		add_child(e)
		e.global_position = p.global_position + Vector2.from_angle(TAU * float(i) / 5.0 + 0.3) * 95.0
		e.set("health", 1.0e9)
		e.set("contact_damage", 0.0)
		_dummies.append(e)
	await _frames(12)
	if set_idx == 1:
		p._skill_buyucu_switch_variation()
		await _frames(30)
	p.necro_souls = 25
	return p


func _clear() -> void:
	for a in SLOTS:
		Input.action_release(a)
	for c in get_children():
		c.queue_free()
	_dummies.clear()
	await _frames(3)


func _snapshot(p: Node) -> Dictionary:
	var out: Dictionary = {
		"modulate": p.modulate, "layer": p.collision_layer, "mask": p.collision_mask,
		"col_off": (p.get_node("CollisionShape2D") as CollisionShape2D).disabled, "anim_scale": p.anim.scale,
		"max_health": p.max_health, "damage_taken_mult": p.damage_taken_mult, "speed_mult": p.skill_speed_multiplier,
		"speed2_mult": p.skill2_speed_multiplier, "weapons": p.owned_weapon_nodes.size(),
	}
	for f in STATE_FLAGS:
		out[f] = p.get(f)
	return out


func _compare(p: Node, base: Dictionary, tag: String, fails: Array) -> void:
	var now: Dictionary = _snapshot(p)
	for k in base:
		var a: Variant = base[k]
		var b: Variant = now[k]
		var same: bool = a == b
		if typeof(a) == TYPE_FLOAT:
			same = is_equal_approx(a, b)
		elif typeof(a) == TYPE_COLOR:
			same = (a as Color).is_equal_approx(b)
		elif typeof(a) == TYPE_VECTOR2:
			same = (a as Vector2).is_equal_approx(b)
		if not same:
			fails.append("%s: %s %s -> %s" % [tag, k, a, b])
	for w in p.owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		for prop in ["fire_rate_multiplier", "rage_multiplier", "aoe_radius_multiplier"]:
			if not is_equal_approx(float(w.get(prop)), 1.0):
				fails.append("%s: silah %s = %s" % [tag, prop, w.get(prop)])


func _expire_timers(p: Node) -> void:
	for s in SLOTS:
		var sv: String = "skill_state" if s == "skill" else s + "_state"
		var tv: String = "skill_timer" if s == "skill" else s + "_timer"
		if str(p.get(sv)) != "ready" and float(p.get(tv)) > 0.05:
			p.set(tv, 0.05)


func _toggle_off(p: Node) -> void:
	if p._hadime_q_active:
		p._hadime_end_q()
	if p._cadi_q_active:
		p._cadi_end_q()
	if p._buyucu_meteor_channel_active:
		p._buyucu_meteor_channel_timer = 0.05


func _case(cid: int, slot: String, kind: String, set_idx: int, fails: Array) -> void:
	var tag: String = "karakter %d %s %s%s" % [cid, slot, kind, " (2. set)" if set_idx == 1 else ""]
	var p: Node = await _spawn(cid, set_idx)
	var base: Dictionary = _snapshot(p)
	Input.action_press(slot)
	await _frames(30)
	var home: Vector2 = p.global_position
	match kind:
		"hedef":
			for e in _dummies:
				e.queue_free()
			_dummies.clear()
		"oyuncu":
			p.queue_free()
		"dusme":
			p._go_down()
		"kalici":
			GameManager.revives_remaining = 0
			p.die()
		"ev":
			p.is_indoors = true
			p.global_position = Vector2(60000.0, 0.0)
	await _frames(20)
	Input.action_release(slot)
	await _frames(20)
	if kind == "oyuncu":
		await _frames(200)
		await _clear()
		return
	if kind == "kalici":
		if not p.is_dead or p.is_downed:
			fails.append("%s: kalıcı ölüm olmadı" % tag)
		for f in HELD_FLAGS:
			if f != "_pembe_e_active" and p.get(f) == true:
				fails.append("%s: kalıcı ölümde %s açık kaldı" % [tag, f])
		if p._buyucu_cast_kind >= 0:
			fails.append("%s: kalıcı ölümde büyü hazırlığı sürüyor" % tag)
		var pile: Node = p.get_node_or_null("DemirciBuldozer")
		if pile != null and bool(pile.get("running")):
			fails.append("%s: kalıcı ölümde buldozer yığını sürüyor" % tag)
	match kind:
		"dusme":
			p._complete_revive()
		"kalici":
			p.revive_from_permadeath()
		"ev":
			p.is_indoors = false
			p.global_position = home
	await _frames(20)
	_toggle_off(p)
	for i in 2:
		_expire_timers(p)
		await _frames(40)
	await _frames(60)
	p.is_revive_invulnerable = false
	p.anim.modulate = Color.WHITE
	for s in SLOTS:
		var sv: String = "skill_state" if s == "skill" else s + "_state"
		if str(p.get(sv)) == "active":
			fails.append("%s: %s 'active' takılı" % [tag, sv])
	_compare(p, base, tag, fails)
	await _clear()


func _sweep(kind: String) -> void:
	_fast()
	var fails: Array = []
	for cid in Characters.DEFS.keys():
		for slot in SLOTS:
			await _case(int(cid), str(slot), kind, 0, fails)
			if int(cid) == 4:
				await _case(int(cid), str(slot), kind, 1, fails)
	_slow()
	for f in fails:
		printerr("KESINTI ", f)
	assert(fails.is_empty(), "%d kesinti kusuru, ilki: %s" % [fails.size(), str(fails[0]) if not fails.is_empty() else ""])
