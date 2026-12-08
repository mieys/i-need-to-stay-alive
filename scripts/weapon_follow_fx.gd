class_name WeaponFollowFx
extends RefCounted


const GlintScript := preload("res://scripts/weapon_tip_glint.gd")
const WeaponTipScript := preload("res://scripts/weapon_tip.gd")


static func spawn_glint(host: Node, icon: Node2D, forward_deg: float) -> void:
	if host == null or icon == null or not is_instance_valid(icon) or not host.is_inside_tree():
		return
	var g: Node2D = GlintScript.new()
	g.top_level = true
	host.add_child(g)
	g.setup(icon, forward_deg)
