extends RefCounted


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const ChestDropScript := preload("res://scripts/chest_drop.gd")
const Loc := preload("res://scripts/localization.gd")

const SRC := "s:evcil_cin"
const ACT_GIFT := 6
const HOP_TIME := 0.6
const HOP_HEIGHT := 10.0
const GIFT_TEXT_COLOR := Color(1.0, 0.8, 0.45)

var pet: Node2D = null
var timer: float = PetCatalog.CIN_FIRST_CHEST
var _hop: float = 0.0


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_animate(delta)
	if pet.is_puppet or not _active():
		return false
	timer -= delta * PetCatalog.cd_rate(pet.owner_body)
	if timer <= 0.0:
		timer = PetCatalog.CIN_CHEST_INTERVAL
		_give()
	return false


func remote(code: int, _pos: Vector2, _val: float) -> void:
	if code == ACT_GIFT:
		_hop = HOP_TIME


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	return not (o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"))


func _animate(delta: float) -> void:
	if _hop <= 0.0:
		return
	_hop = maxf(0.0, _hop - delta)
	pet.lift = sin((1.0 - _hop / HOP_TIME) * PI) * HOP_HEIGHT


func _give() -> void:
	_hop = HOP_TIME
	BalanceLogScript.on_util(SRC, "chest")
	pet.send_act(ACT_GIFT, pet.global_position, 0.0)
	give_to_owner(pet.get_tree())
	var o: Node2D = pet.owner_body
	if o.has_method("_spawn_floating_text"):
		o.call("_spawn_floating_text", Loc.t("+1 sandık"), GIFT_TEXT_COLOR, true)


static func give_to_owner(tree: SceneTree) -> int:
	var tier: int = chest_tier(tree)
	GameManager.add_pending_chest(tier)
	GameManager.add_pending_chest_gold(false, ChestDropScript.chest_gold_share(randi_range(ChestDropScript.CHEST_GOLD_MIN, ChestDropScript.CHEST_GOLD_MAX), 1))
	return tier


static func chest_tier(tree: SceneTree) -> int:
	var sp: Node = tree.get_first_node_in_group("enemy_spawner") if tree != null else null
	var t: int = int(sp.call("_current_tier")) if sp != null and sp.has_method("_current_tier") else int(GameManager.run_max_tier)
	return Enemy.chest_tier_for_enemy_tier(maxi(1, t))
