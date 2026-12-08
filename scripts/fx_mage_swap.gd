extends Node2D


const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const FPS := 15.0

var target_set: int = 0


func _ready() -> void:
	var p: Node = get_parent()
	var flip: bool = BuyucuFxScript.facing_left(p)
	var n: int = clampi(target_set, 0, 1)
	BuyucuFxScript.char_layer(self, p, "q_back_%d" % n, -1, FPS, flip)
	var front: Node = BuyucuFxScript.char_layer(self, p, "q_front_%d" % n, 2, FPS, flip)
	front.tree_exited.connect(queue_free)
