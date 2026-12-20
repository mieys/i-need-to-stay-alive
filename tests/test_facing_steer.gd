extends Node

## Madde 1100 (2026-12-09): çapraz yürürken bakış yönü eskiden hiç güncellenmiyordu (1.3 eşiği) -> yetenek karakteri
## yukarı çevirip oyuncu sol+aşağı basınca karakter geri geri yürüyordu. CharAnim.steer_facing: çaprazda mevcut yön
## basılan iki bileşenden biriyse korunur (titreme yok), değilse yatay bileşene döner.

const CharAnim := preload("res://scripts/char_anim.gd")
const D := 0.70710678


func test_cardinal_always_turns() -> void:
	assert(CharAnim.steer_facing("up", Vector2.DOWN) == "down", "aşağı")
	assert(CharAnim.steer_facing("right", Vector2.LEFT) == "left", "sola")
	assert(CharAnim.steer_facing("left", Vector2(1.0, 0.2)) == "right", "baskın yatay")


func test_diagonal_keeps_matching_facing() -> void:
	assert(CharAnim.steer_facing("left", Vector2(-D, D)) == "left", "sol+aşağı: sol korunur")
	assert(CharAnim.steer_facing("down", Vector2(-D, D)) == "down", "sol+aşağı: aşağı korunur")


func test_diagonal_fixes_backwards_facing() -> void:
	assert(CharAnim.steer_facing("up", Vector2(-D, D)) == "left", "yetenek yukarı çevirdi, sol+aşağı -> sol")
	assert(CharAnim.steer_facing("right", Vector2(-D, -D)) == "left", "sağa bakarken sol+yukarı -> sol")
	assert(CharAnim.steer_facing("down", Vector2(D, -D)) == "right", "aşağı bakarken sağ+yukarı -> sağ")


func test_no_input_keeps_facing() -> void:
	assert(CharAnim.steer_facing("up", Vector2.ZERO) == "up", "durunca yön kalır")


func test_player_uses_steer_facing() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	assert(src.contains("facing = CharAnim.steer_facing(facing, input_direction)"), "player._update_facing steer_facing kullanır")
