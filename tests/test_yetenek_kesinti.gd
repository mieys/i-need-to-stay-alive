extends "res://tests/yetenek_kesinti_ortak.gd"

## Yetenek ortasında ölüm: düşme + kalkma ve kalıcı ölüm. Betik hatası çıkmamalı, kalıcı ölümde süren yetenek kapanmalı,
## sonrasında oyuncu eski haline dönmeli. Ayrı dosyalar paralel koşucunun süre sınırı için.


func test_yetenek_ortasinda_dusme_ve_kalkma() -> void:
	await _sweep("dusme")


func test_yetenek_ortasinda_kalici_olum() -> void:
	await _sweep("kalici")
