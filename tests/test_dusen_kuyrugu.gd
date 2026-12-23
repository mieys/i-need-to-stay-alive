extends Node


const SpawnerScript := preload("res://scripts/enemy_spawner.gd")

var _spawned: int = 0


class Dropper extends Node:
	var hits: int = 0

	func enqueue() -> void:
		Enemy._queue_drop_spawn(func() -> void: hits += 1)


func test_drops_left_from_the_previous_run_do_not_spawn_in_the_new_one() -> void:
	Enemy._drop_spawn_queue.clear()
	Enemy._queue_drop_spawn(func() -> void: _spawned += 1)
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	Enemy.drain_drop_spawn_queue()
	assert(_spawned == 0, "önceki koşunun düşeni yeni koşuda doğmamalı: %d" % _spawned)
	sp.free()


func test_freed_owner_is_skipped_and_the_rest_still_drops() -> void:
	Enemy._drop_spawn_queue.clear()
	var gone := Dropper.new()
	var alive := Dropper.new()
	gone.enqueue()
	alive.enqueue()
	gone.free()
	Enemy.drain_drop_spawn_queue()
	assert(alive.hits == 1 and Enemy._drop_spawn_queue.is_empty(), "sahibi yaşayan düşen doğar: %d" % alive.hits)
	alive.free()
