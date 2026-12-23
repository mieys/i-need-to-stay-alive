extends RefCounted


const PetCatalog := preload("res://scripts/pet_catalog.gd")

const SRC := "s:evcil_kaplumbaga"
const ACT_SHELL := 11
const TUCK_TIME := 0.06
const PEEK_TIME := 1.25
const HOLD_TIME := 1.4

var pet: Node2D = null
var timer: float = 0.0
var state_t: float = -1.0


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	if not pet.is_puppet and timer > 0.0:
		timer = maxf(0.0, timer - delta * PetCatalog.cd_rate(pet.owner_body))
	if state_t < 0.0:
		return false
	state_t += delta
	if state_t >= HOLD_TIME:
		state_t = -1.0
		pet.clip = ""
		return false
	pet.hold()
	pet.clip = "tuck_" if state_t < TUCK_TIME or state_t > PEEK_TIME else "shell_"
	return true


func ready_to_act() -> bool:
	return timer <= 0.0 and not pet.is_puppet


func on_shield_restored() -> void:
	timer = PetCatalog.KAPLUMBAGA_COOLDOWN
	state_t = 0.0
	pet.send_act(ACT_SHELL, pet.global_position, 0.0)


func remote(code: int, _pos: Vector2, _val: float) -> void:
	if code != ACT_SHELL:
		return
	state_t = 0.0
	var o: Node2D = pet.owner_body
	if not is_instance_valid(o) or o.get("is_dead") == true:
		return
	var sv: Variant = o.get("shield_visual")
	if sv != null and is_instance_valid(sv):
		sv.open_shell(false)
