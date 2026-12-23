extends RefCounted


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const FoodDropScript := preload("res://scripts/food_drop.gd")
const ShieldOrbScript := preload("res://scripts/shield_orb_drop.gd")

const SRC := "s:evcil_paskalya"
enum S { IDLE, GO, DIG, GIVE }
const ACT_FOLLOW := 0
const ACT_GO := 4
const ACT_DIG := 5
const ACT_GIVE := 7
const WALK_SPEED := 120.0
const RUN_SPEED := 230.0
const SEEK_RADIUS := 220.0
const MIN_SPOT_DIST := 40.0
const LEASH := 320.0
const GO_GIVE_UP := 6.0
const GIVE_GIVE_UP := 5.0
const SPOT_REACH := 8.0
const GIVE_REACH := 16.0
const TREE_TRIES := 32
const TREE_FRONT := Vector2(0.0, 7.0)
const NOD_RATE := 9.0
const NOD_DEPTH := 2.0
const THINK := 0.3

var pet: Node2D = null
var state: int = S.IDLE
var basket: Array = []
var given: int = 0
var cooldown: float = PetCatalog.PASKALYA_FIRST_FORAGE
var _gift_cd: float = 0.0
var _t: float = 0.0
var _think: float = 0.0
var _spot: Vector2 = Vector2.ZERO
var _give_item: String = ""


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_t += delta
	if pet.is_puppet:
		return _drive_puppet(delta)
	_gift_cd = maxf(0.0, _gift_cd - delta)
	var active: bool = _active()
	match state:
		S.IDLE:
			if not active:
				return false
			cooldown -= delta * PetCatalog.cd_rate(pet.owner_body)
			_think -= delta
			if _think > 0.0:
				return false
			_think = THINK
			if _try_give():
				return true
			if cooldown <= 0.0 and basket.size() < PetCatalog.PASKALYA_BASKET_MAX:
				var spot: Variant = _find_spot()
				if spot != null:
					_spot = spot as Vector2
					_enter(S.GO)
					pet.send_act(ACT_GO, _spot, 0.0)
					return true
				cooldown = 3.0
			return false
		S.GO:
			if not active or _leashed():
				_back()
				return false
			if _try_give():
				return true
			if pet.walk_to(_spot, WALK_SPEED, delta, SPOT_REACH) or (_t > GO_GIVE_UP and pet.global_position.distance_to(_spot) < 30.0):
				_enter(S.DIG)
				pet.send_act(ACT_DIG, pet.global_position, 0.0)
			elif _t > GO_GIVE_UP:
				cooldown = 3.0
				_back()
			return true
		S.DIG:
			if not active or _leashed():
				_back()
				return false
			pet.hold()
			pet.nod = -absf(sin(_t * NOD_RATE)) * NOD_DEPTH
			if _t >= PetCatalog.PASKALYA_DIG_TIME:
				basket.append(roll_item(randf()))
				BalanceLogScript.on_util(SRC, "found")
				cooldown = PetCatalog.PASKALYA_FORAGE_EVERY
				_back()
				return false
			return true
		S.GIVE:
			if not active:
				_back()
				return false
			var o: Vector2 = pet.owner_body.global_position
			if pet.walk_to(o, RUN_SPEED, delta, GIVE_REACH) or _t > GIVE_GIVE_UP:
				_hand_over()
				_back()
				return false
			return true
	return false


func remote(code: int, pos: Vector2, _val: float) -> void:
	_t = 0.0
	pet.nod = 0.0
	match code:
		ACT_GO:
			_spot = pos
			state = S.GO
		ACT_DIG:
			_spot = pos
			state = S.DIG
		ACT_GIVE:
			state = S.GIVE
		_:
			state = S.IDLE


func _drive_puppet(delta: float) -> bool:
	match state:
		S.GO:
			if _t > GO_GIVE_UP + 2.0:
				state = S.IDLE
				return false
			pet.walk_to(_spot, WALK_SPEED, delta, SPOT_REACH)
			return true
		S.DIG:
			if _t > PetCatalog.PASKALYA_DIG_TIME + 2.0:
				state = S.IDLE
				pet.nod = 0.0
				return false
			if pet.global_position.distance_to(_spot) > 3.0:
				pet.walk_to(_spot, WALK_SPEED, delta, 2.0)
			else:
				pet.hold()
			pet.nod = -absf(sin(_t * NOD_RATE)) * NOD_DEPTH
			return true
		S.GIVE:
			if _t > GIVE_GIVE_UP or pet.walk_to(pet.owner_body.global_position, RUN_SPEED, delta, GIVE_REACH):
				state = S.IDLE
				return false
			return true
	return false


func _enter(s: int) -> void:
	state = s
	_t = 0.0


func _back() -> void:
	pet.nod = 0.0
	_enter(S.IDLE)
	pet.send_act(ACT_FOLLOW, pet.global_position, 0.0)


func _try_give() -> bool:
	if _gift_cd > 0.0 or basket.is_empty():
		return false
	var item: String = pick_for_need(basket, _hp_ratio(), _mana_ratio())
	if item == "":
		return false
	_give_item = item
	_enter(S.GIVE)
	pet.nod = 0.0
	pet.send_act(ACT_GIVE, pet.owner_body.global_position, 0.0)
	return true


func _hand_over() -> void:
	var i: int = basket.find(_give_item)
	if i < 0:
		return
	basket.remove_at(i)
	_gift_cd = PetCatalog.PASKALYA_GIVE_GAP
	given += 1
	BalanceLogScript.on_util(SRC, "given")
	apply_item(pet.owner_body, _give_item)
	_give_item = ""


static func pick_for_need(items: Array, hp_ratio: float, mana_ratio: float) -> String:
	if hp_ratio < PetCatalog.PASKALYA_HP_TRIGGER:
		for k: String in ["food2", "food1", "buff"]:
			if items.has(k):
				return k
	if mana_ratio < PetCatalog.PASKALYA_MANA_TRIGGER and items.has("potion"):
		return "potion"
	return ""


static func roll_item(r: float) -> String:
	var total: float = 0.0
	for k: String in PetCatalog.PASKALYA_LOOT:
		total += float(PetCatalog.PASKALYA_LOOT[k])
	var acc: float = 0.0
	var want: float = clampf(r, 0.0, 0.999999) * total
	for k: String in PetCatalog.PASKALYA_LOOT:
		acc += float(PetCatalog.PASKALYA_LOOT[k])
		if want < acc:
			return k
	return "food1"


static func apply_item(o: Node, item: String) -> void:
	if o == null or not is_instance_valid(o):
		return
	var mult: float = PetCatalog.consumable_mult(o)
	match item:
		"food1", "food2":
			var tier: int = 2 if item == "food2" else 1
			var mh: float = float(o.get("max_health")) if o.get("max_health") != null else 100.0
			var amount: float = float(FoodDropScript.FOOD_TIER_HEAL_PERCENT[tier]) * mh * mult
			if o.has_method("heal"):
				o.call("heal", amount, false, StringName(SRC))
		"potion":
			var ms: float = float(o.get("item_shield_max")) if o.get("item_shield_max") != null else 0.0
			var amount: float = float(ShieldOrbScript.TIER_SHIELD_PERCENT[1]) * ms * mult
			if amount <= 0.0:
				return
			if o.has_method("show_received_shield_number"):
				o.call("show_received_shield_number", amount)
			if o.has_method("heal_shield"):
				o.call("heal_shield", amount, true, false, StringName(SRC))
		"buff":
			if o.has_method("apply_temp_speed_boost"):
				o.call("apply_temp_speed_boost", PetCatalog.PASKALYA_BUFF_SPEED * mult, PetCatalog.PASKALYA_BUFF_TIME, false)


func _hp_ratio() -> float:
	var o: Node2D = pet.owner_body
	var h: Variant = o.get("health")
	var m: Variant = o.get("max_health")
	if h == null or m == null or float(m) <= 0.0:
		return 1.0
	return float(h) / float(m)


func _mana_ratio() -> float:
	var o: Node2D = pet.owner_body
	var h: Variant = o.get("item_shield_hp")
	var m: Variant = o.get("item_shield_max")
	if h == null or m == null or float(m) <= 0.0:
		return 1.0
	return float(h) / float(m)


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))


func _leashed() -> bool:
	return pet.global_position.distance_to(pet.owner_body.global_position) > LEASH


func _find_spot() -> Variant:
	var o: Vector2 = pet.owner_body.global_position
	var forest: TileMapLayer = GameManager.get_forest_layer()
	if forest != null:
		TerrainCollisionScript.ensure(forest)
		var cells: Array = TerrainCollisionScript.by_category.get("trees", [])
		if not cells.is_empty():
			for i in TREE_TRIES:
				var p: Vector2 = TerrainCollisionScript.cell_world_base(cells[randi() % cells.size()]) + TREE_FRONT
				var d: float = p.distance_to(o)
				if d >= MIN_SPOT_DIST and d <= SEEK_RADIUS and not _blocked(p):
					return p
	for i in 12:
		var p: Vector2 = o + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 120.0)
		if not _blocked(p):
			return p
	return null


static func _blocked(p: Vector2) -> bool:
	return GameManager.is_position_blocked_by_terrain(p) or GameManager.is_position_blocked_by_walls(p)
