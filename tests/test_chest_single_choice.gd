extends Node

const ChestMenuScene: PackedScene = preload("res://scenes/chest_menu.tscn")


func test_a_second_click_in_the_same_frame_does_not_pay_twice() -> void:
	var menu: CanvasLayer = ChestMenuScene.instantiate()
	add_child(menu)
	var before: int = GameManager.gold
	menu._on_sat_pressed("", 30)
	menu._on_sat_pressed("", 30)
	assert(GameManager.gold == before + 30, "sandık bir kez satılır: %d" % (GameManager.gold - before))
	await get_tree().process_frame
	GameManager.gold = before
