extends "res://scripts/projectile.gd"
## Mavi Küre hasar mermisi (madde 1136, "Yıldız Tozu"): dönen dört kollu mavi yıldız + ışık + ışıldayan toz izi.
## Uzak istemcide de aynı betik koşar (network_spawned), görüntü her yerde burada üretilir.


const YinYang := preload("res://scripts/yinyang_book.gd")
const LightScript := preload("res://scripts/yinyang_light.gd")
const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const STAR_ARMS := 3
const CRIT_ARMS := 4
const GLOW_R := 9.0
const CRIT_GLOW_R := 11.0
const DUST_EVERY := 0.022
const TWINKLE_CHANCE := 0.25

var yy_rcp_peer: int = -1
var player_node: Node2D = null

var _yy_target: Node2D = null
var _yy_rcp: Node2D = null
var _yy_t: float = 0.0
var _yy_inited: bool = false
var _yy_start: Vector2 = Vector2.ZERO
var _yy_drift: Vector2 = Vector2.RIGHT
var _star: Node2D = null
var _glow: Sprite2D = null
var _dust_acc: float = 0.0


func _ready() -> void:
	super._ready()
	for n in ["Dark", "Light"]:
		var s: Node = get_node_or_null(n)
		if s:
			remove_child(s)
			s.queue_free()
	monitoring = false


func yy_setup(target: Node2D, rcp: Node2D) -> void:
	_yy_target = target
	_yy_rcp = rcp
	yy_rcp_peer = YinYang.peer_of(rcp) if rcp != null else 0


func _yy_init() -> void:
	_yy_inited = true
	_yy_start = global_position
	_yy_drift = direction if direction.length() > 0.01 else Vector2.RIGHT
	if get_meta("network_spawned", false):
		if int(get_meta("home_id", 0)) > 0:
			_yy_target = NetworkManager.find_enemy_by_net_id(int(get_meta("home_id"))) as Node2D
		_yy_rcp = YinYang.node_for_peer(get_tree(), yy_rcp_peer) if yy_rcp_peer > 0 else null
	else:
		if player_node == null and is_instance_valid(source_weapon):
			player_node = source_weapon.get_parent() as Node2D
		if yy_rcp_peer == -1:
			_yy_rcp = YinYang.pick_recipient(player_node, YinYang.recipient_range(source_weapon))
			yy_rcp_peer = YinYang.peer_of(_yy_rcp) if _yy_rcp != null else 0
	_star = Node2D.new()
	_star.name = "Star"
	_star.z_as_relative = false
	_star.z_index = YinYang.Z_FRONT
	_star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_star.draw.connect(_draw_star)
	add_child(_star)
	_glow = YT.make_glow(_star)
	_sync_star()
	var light: Node2D = LightScript.new()
	light.set("start", _yy_start)
	light.set("drift", _yy_drift)
	light.set("rcp", _yy_rcp if yy_rcp_peer != 0 else null)
	light.set("enemy", _yy_target if yy_rcp_peer == 0 else null)
	light.set("owner_node", player_node)
	light.set("crit", is_crit)
	get_tree().current_scene.add_child(light)


func _sync_star() -> void:
	if _star == null:
		return
	YT.set_glow(_glow, global_position, CRIT_GLOW_R if is_crit else GLOW_R, YT.C2, 0.45)
	_star.queue_redraw()


func _draw_star() -> void:
	_star.draw_set_transform_matrix(_star.get_global_transform().affine_inverse())
	YT.star(_star, global_position, _yy_t, CRIT_ARMS if is_crit else STAR_ARMS)


func _emit_dust(delta: float) -> void:
	_dust_acc += delta
	if _dust_acc < DUST_EVERY:
		return
	_dust_acc = 0.0
	var tree := get_tree()
	YT.emit(tree, {"pos": global_position + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)),
		"vel": Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)), "life": 0.36, "kind": YT.DOT})
	if randf() < TWINKLE_CHANCE:
		YT.emit(tree, {"pos": global_position, "life": 0.3, "kind": YT.TWINKLE})


func _physics_process(delta: float) -> void:
	if _impacted:
		if _star:
			_star.visible = false
		return
	if not _yy_inited:
		_yy_init()
	_yy_t += delta
	if _yy_t < YinYang.RISE:
		var o: Array = YinYang.rise_offsets(_yy_t, _yy_drift)
		global_position = _yy_start + (o[0] as Vector2)
		_star.z_index = YinYang.Z_FRONT + (1 if float(o[2]) > 0.0 else 0)
		_sync_star()
		_emit_dust(delta)
		return
	if not monitoring:
		monitoring = true
		_star.z_index = YinYang.Z_FRONT
	if is_instance_valid(_yy_target) and _yy_target.get("is_dead") != true:
		direction = (EnemyAim.point(_yy_target) - global_position).normalized()
	if not ProjectileRangeScript.within(self):
		queue_free()
		return
	position += direction * speed * delta
	_sync_star()
	_emit_dust(delta)
	_ew_poll_hits()


func _on_body_entered(body: Node) -> void:
	if not _yy_inited or _yy_t < YinYang.RISE:
		return
	var before: int = _hit_bodies.size()
	super._on_body_entered(body)
	if get_meta("network_spawned", false) or before != 0 or _hit_bodies.size() != 1:
		return
	if is_instance_valid(source_weapon):
		YinYang.resolve_hit(source_weapon, body, _yy_rcp, yy_rcp_peer == 0)
