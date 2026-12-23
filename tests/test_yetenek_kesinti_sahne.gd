extends "res://tests/yetenek_kesinti_ortak.gd"

## Yetenek ortasında eve giriş, hedeflerin silinmesi, oyuncunun silinmesi.


func test_yetenek_ortasinda_eve_giris() -> void:
	await _sweep("ev")


func test_yetenek_ortasinda_hedef_silinmesi() -> void:
	await _sweep("hedef")


func test_yetenek_ortasinda_oyuncu_silinmesi() -> void:
	await _sweep("oyuncu")
