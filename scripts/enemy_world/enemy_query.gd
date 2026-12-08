extends RefCounted


const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")

const BODY_PAD := 140.0
const MOVE_SLACK := 24.0


static func candidates(tree: SceneTree, center: Vector2, radius: float) -> Array:
	if radius > 0.0 and radius < INF:
		var near: Variant = EnemyWorldBridgeScript.enemies_near(tree, center, radius + MOVE_SLACK)
		if near != null:
			return near
	return tree.get_nodes_in_group("enemies")


static func active(tree: SceneTree) -> bool:
	return EnemyWorldBridgeScript.fog_world(tree) != null
