extends Node2D

const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")

@export var sheet: String = ""
@export var fps: float = 15.0
@export var layer_z: int = 0
@export var char_attached: bool = false


func _ready() -> void:
	var s: Node = null
	if char_attached:
		s = BuyucuFxScript.char_layer(self, get_parent(), sheet, layer_z, fps)
	else:
		var sp: Sprite2D = BuyucuFxScript.Sheet.new()
		sp.centered = true
		sp.z_index = layer_z
		sp.scale = Vector2.ONE * BuyucuFxScript.PX
		add_child(sp)
		s = sp.call("setup", [[sheet, false]], fps)
	if s != null:
		s.tree_exited.connect(queue_free)
