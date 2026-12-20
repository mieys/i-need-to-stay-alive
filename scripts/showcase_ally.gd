extends RemotePlayer

const SceneRes := preload("res://scenes/remote_player.tscn")
const GROUP := &"gosteri_muttefik"
const FAKE_PEER := 9001
const MAX_HP := 400.0
const MAX_SHIELD := 160.0
const FLOOR_RATIO := 0.35
const SYNC_SEC := 0.1
const HURT_MSEC := 250

var home: Vector2 = Vector2.ZERO
var spot: Vector2 = Vector2.ZERO
var face: String = "left"
var guarded: bool = false
var healed_total: float = 0.0
var shielded_total: float = 0.0
var redirected_total: float = 0.0
var _redirect_to: Node = null
var _redirect_pct: float = 0.0
var _redirect_end_msec: int = 0
var _hurt_until_msec: int = 0
var _sync_t: float = 0.0


static func create(cid: int, at: Vector2) -> Node2D:
	var rp: Node2D = SceneRes.instantiate() as Node2D
	rp.set_script(load("res://scripts/showcase_ally.gd"))
	rp.set("home", at)
	rp.set("spot", at)
	rp.position = at
	rp.set_meta(&"gosteri_char", cid)
	return rp


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	set_meta(&"gosteri", true)
	var cid: int = int(get_meta(&"gosteri_char", 2))
	setup(FAKE_PEER, cid, str(Characters.get_def(cid).get("name", "")))
	max_health = MAX_HP
	health = MAX_HP
	item_shield_max = MAX_SHIELD
	item_shield_hp = MAX_SHIELD
	snap_to_network_position(home)
	_push_state()


func appear(on: bool) -> void:
	visible = on
	home = spot if on else spot + Vector2(-3000.0, 0.0)
	snap_to_network_position(home)
	_push_state()


func wound(ratio: float, shield_ratio: float = 0.5) -> void:
	health = maxf(1.0, max_health * ratio)
	item_shield_hp = item_shield_max * shield_ratio
	_push_state()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = SYNC_SEC
		_push_state()


func _redirect_active() -> bool:
	return _redirect_pct > 0.0 and Time.get_ticks_msec() < _redirect_end_msec and is_instance_valid(_redirect_to)


func _push_state() -> void:
	var anim_name: String = ("hurt_" if Time.get_ticks_msec() < _hurt_until_msec else "idle_") + face
	if anim and anim.sprite_frames and not anim.sprite_frames.has_animation(anim_name):
		anim_name = "idle_" + face
	update_position_and_anim_from_net(home, anim_name)
	update_extra_state_from_net(health, max_health, item_shield_hp, item_shield_max, false, false, [], {
		"barrier_link_active": _redirect_active(),
		"shield_bubble_visible": item_shield_hp > 0.0,
		"mana_shield_on": true,
	})


func take_damage(amount: float, source: Node2D = null) -> void:
	if amount <= 0.0 or is_dead or guarded:
		return
	if _redirect_active():
		var moved: float = amount * _redirect_pct
		amount -= moved
		redirected_total += moved
		if _redirect_to.has_method("take_redirected_damage"):
			_redirect_to.call("take_redirected_damage", moved)
	var soak: float = minf(item_shield_hp, amount)
	item_shield_hp -= soak
	amount -= soak
	health = maxf(max_health * FLOOR_RATIO, health - amount)
	_hurt_until_msec = Time.get_ticks_msec() + HURT_MSEC
	if source != null and is_instance_valid(source):
		face = "right" if source.global_position.x >= global_position.x else "left"
	_push_state()


func take_paladin_barrier_damage(amount: float, attacker: Node2D = null) -> void:
	take_damage(amount, attacker)


func take_redirected_damage(amount: float) -> void:
	take_damage(amount)


func take_special_damage(amount: float, source: Node2D, _kind: String) -> void:
	take_damage(amount, source)


func collect_gold(_amount: int) -> void:
	pass


func add_xp(_amount: float) -> void:
	pass


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var got: float = minf(max_health - health, amount)
	if got <= 0.0:
		return
	show_support_number(got, false)
	healed_total += got
	super.heal(got)
	_push_state()


func heal_shield(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var got: float = minf(item_shield_max - item_shield_hp, amount)
	if got <= 0.0:
		return
	show_support_number(got, true)
	shielded_total += got
	super.heal_shield(got)
	_push_state()


func set_damage_redirect(protector: Node, percent: float, duration: float) -> void:
	_redirect_to = protector
	_redirect_pct = percent
	_redirect_end_msec = Time.get_ticks_msec() + int(duration * 1000.0)
	_push_state()
