extends Node


const NODE_NAME := "SuEfekti"
const WATER_PATH := "Su/Su"
const WATER_NOCOL_PATH := "Su/Su collisionsuz"
const TEX_ORIGIN := Vector2(-576, -384)
const TEX_WORLD_SIZE := Vector2(5248, 4864)
const MESAFE_TEXEL := 2
const AKIS_TEXEL := 4
const MESAFE_TEX := "res://assets/map/su_mesafe.png"
const AKIS_TEX := "res://assets/map/su_akis.png"
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const SHADER_PATH := "res://scenes/su.gdshader"

var _mat: ShaderMaterial = null


static func make_material(cfg: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	if cfg.has("renk"):
		mat.set_shader_parameter("sabit_renk", true)
		mat.set_shader_parameter("su_rengi", cfg["renk"])
	if cfg.has("sirt"):
		mat.set_shader_parameter("sirt_renk", cfg["sirt"])
	apply_murk(mat, cfg)
	return mat


static func apply_murk(mat: ShaderMaterial, cfg: Dictionary) -> void:
	var murk: Variant = cfg.get("bulanik", null)
	mat.set_shader_parameter("bulanik", murk is Dictionary)
	if murk is Dictionary:
		for k: String in (murk as Dictionary):
			mat.set_shader_parameter(k, (murk as Dictionary)[k])


const TILES_SHADER_PATH := "res://scenes/bataklik_su_susu.gdshader"


static func _setup_water_tiles(harita: Node, cfg: Dictionary) -> void:
	if not cfg.has("bulanik"):
		return
	for path: String in cfg.get("su_karolari", []):
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer == null:
			continue
		var sm := layer.material as ShaderMaterial
		var has_murk := false
		if sm != null and sm.shader != null:
			for u: Dictionary in sm.shader.get_shader_uniform_list():
				if u["name"] == "bulanik":
					has_murk = true
					break
		if not has_murk:
			sm = ShaderMaterial.new()
			sm.shader = load(TILES_SHADER_PATH)
			layer.material = sm
			layer.use_parent_material = false
		if cfg.has("renk"):
			sm.set_shader_parameter("su_rengi", cfg["renk"])
		apply_murk(sm, cfg)


static func attach(harita: Node) -> Node:
	if harita == null or harita.get_node_or_null(NODE_NAME) != null:
		return null
	var cfg: Dictionary = MapProfilesScript.current().get("su_doku", {})
	var water := harita.get_node_or_null(str(cfg.get("katman", WATER_PATH))) as TileMapLayer
	if water == null:
		return null
	if not (water.material is ShaderMaterial) or (water.material as ShaderMaterial).shader == null \
			or (water.material as ShaderMaterial).shader.resource_path != SHADER_PATH:
		if not cfg.has("renk") and not (water.material is ShaderMaterial):
			return null
		water.material = make_material(cfg)
		water.use_parent_material = false
	elif cfg.has("renk"):
		(water.material as ShaderMaterial).set_shader_parameter("sabit_renk", true)
		(water.material as ShaderMaterial).set_shader_parameter("su_rengi", cfg["renk"])
		if cfg.has("sirt"):
			(water.material as ShaderMaterial).set_shader_parameter("sirt_renk", cfg["sirt"])
		apply_murk(water.material as ShaderMaterial, cfg)
	_setup_water_tiles(harita, cfg)
	var mesafe := load(str(cfg.get("mesafe", MESAFE_TEX))) as Texture2D
	var akis := load(str(cfg.get("akis", AKIS_TEX))) as Texture2D
	if mesafe == null or akis == null:
		push_warning("WaterFx: su dokuları yok - tools/gen_su_dokusu.gd çalıştır")
		return null
	var mat := water.material as ShaderMaterial
	mat.set_shader_parameter("su_mesafe", mesafe)
	mat.set_shader_parameter("su_akis", akis)
	var xf: Transform2D = (harita as Node2D).global_transform if harita is Node2D else Transform2D.IDENTITY
	var tex_origin: Vector2 = cfg.get("origin", TEX_ORIGIN)
	var tex_size: Vector2 = cfg.get("size", TEX_WORLD_SIZE)
	mat.set_shader_parameter("doku_origin", xf * tex_origin)
	mat.set_shader_parameter("doku_size", tex_size * xf.get_scale())
	var nocol := harita.get_node_or_null(WATER_NOCOL_PATH) as TileMapLayer
	if nocol != null:
		nocol.material = mat
	var fx: Node = (load("res://scripts/water_fx.gd") as GDScript).new()
	fx.name = NODE_NAME
	fx._mat = mat
	harita.add_child(fx)
	return fx


func _ready() -> void:
	UISound.graphics_changed.connect(_apply)
	_apply()


func _apply() -> void:
	if _mat != null:
		_mat.set_shader_parameter("dalgacik_acik", UISound.gfx_ground_detail)


func _exit_tree() -> void:
	if UISound.graphics_changed.is_connected(_apply):
		UISound.graphics_changed.disconnect(_apply)
