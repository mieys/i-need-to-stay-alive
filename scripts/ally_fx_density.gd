extends RefCounted

const MODE_FULL := 0
const MODE_REDUCED := 1
const MODE_MINIMAL := 2

const GROUP := &"ally_personal_fx"

const FX_ALPHA: Array = [1.0, 0.6, 0.35]
const PROJ_ALPHA: Array = [1.0, 0.8, 0.6]
const TIP_ALPHA: Array = [1.0, 0.5, 0.0]
const CASING_ON: Array = [true, false, false]

const AUTO_START := 18
const AUTO_FULL := 48
const AUTO_EXTRA_FX := 0.7
const AUTO_EXTRA_PROJ := 0.85

const PERSONAL_SCENES: Dictionary = {
	"fx_matthew_fox_strike": true, "fx_matthew_claw_slash": true, "fx_dog_bite": true, "fx_matthew_spark": true, "fx_matthew_shield_cast": true,
	"fx_talon_chains": true, "fx_talon_dash": true, "fx_evo_talon_ward": true, "fx_evo_talon_block": true,
	"fx_evo_assasin_evade": true, "fx_evo_blood_shield": true, "fx_evo_buyucu_enchant": true, "fx_evo_cooldown_reset": true,
	"fx_evo_gain": true, "fx_evo_shield_refill": true, "fx_evo_spin_spark": true, "fx_evo_kunai_hit": true,
	"fx_evo_blood_burst": true, "fx_evo_bat_swoop": true,
	"fx_assasin_dash": true, "fx_assasin_shadow_hit": true, "fx_assasin_slash": true,
	"fx_buyucu_fastfire": true, "fx_buyucu_surge_wave": true, "fx_buyucu_el_lanet": true, "fx_buyucu_el_hortum": true, "fx_buyucu_el_buz": true,
	"fx_buyucu_tornado_hit": true, "fx_buyucu_meteor_channel": true, "fx_mage_swap": true, "fx_arcane_blast": true,
	"fx_blood_splatter": true,
}

static var _env_mode: int = -2


static func mode() -> int:
	if _env_mode == -2:
		var env: String = OS.get_environment("ALLY_FX_MODE")
		_env_mode = clampi(int(env), 0, 2) if not env.is_empty() else -1
	if _env_mode >= 0:
		return _env_mode
	return clampi(UISound.ally_fx_mode, 0, 2)


static func is_personal_scene(scene_path: String) -> bool:
	return PERSONAL_SCENES.has(scene_path.get_file().get_basename())


static func load_factor(tree: SceneTree) -> float:
	if tree == null:
		return 0.0
	var n: int = tree.get_node_count_in_group(GROUP)
	return clampf(float(n - AUTO_START) / float(AUTO_FULL - AUTO_START), 0.0, 1.0)


static func caster_in_form(caster: Node) -> bool:
	return caster != null and is_instance_valid(caster) and caster.has_method("is_in_form") and bool(caster.call("is_in_form"))


static func alpha_for(kind: String, tree: SceneTree) -> float:
	var m: int = mode()
	if m == MODE_FULL:
		return 1.0
	var base: float = float((PROJ_ALPHA if kind == "proj" else FX_ALPHA)[m])
	var extra: float = AUTO_EXTRA_PROJ if kind == "proj" else AUTO_EXTRA_FX
	return base * lerpf(1.0, extra, load_factor(tree))


static func mult_for(node: Node, caster: Node, kind: String = "fx") -> float:
	if node == null or not is_instance_valid(node):
		return 1.0
	if mode() == MODE_FULL or caster_in_form(caster):
		return 1.0
	node.add_to_group(GROUP)
	var tree: SceneTree = node.get_tree() if node.is_inside_tree() else Engine.get_main_loop() as SceneTree
	return alpha_for(kind, tree)


static func soften(node: Node, caster: Node, kind: String = "fx") -> void:
	if node == null or not is_instance_valid(node) or not (node is CanvasItem):
		return
	var a: float = mult_for(node, caster, kind)
	if a < 1.0:
		(node as CanvasItem).modulate.a *= a


const BURN_FLAME_CAP: Array = [0, 12, 6]


static func burn_flame_cap() -> int:
	return int(BURN_FLAME_CAP[mode()])


static func tip_alpha(caster: Node) -> float:
	var m: int = mode()
	if m == MODE_FULL or caster_in_form(caster):
		return 1.0
	return float(TIP_ALPHA[m])


static func casing_allowed(caster: Node) -> bool:
	var m: int = mode()
	return m == MODE_FULL or caster_in_form(caster) or bool(CASING_ON[m])
