extends Node

## Cila planı madde 1: odaya girişte yalnız LOBBY_PROTOCOL değil denge sürümü de karşılaştırılır (build_key).
## Aynı anahtar girer; farklı BALANCE_REV ve eski exe'nin yalnız "lobi-73" yollaması reddedilir.

const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")


## Host'un cevap kapısını ağsız sürer (gönderen kimliği doğrudan çağrıda 0): oyuncu kabul edildiyse true.
func _admits(key: String) -> bool:
	var old_host: bool = NetworkManager.is_host
	var old_password: String = NetworkManager.room_password
	NetworkManager.is_host = true
	NetworkManager.room_password = ""
	NetworkManager._admitted.erase(0)
	NetworkManager._auth_nonce[0] = {"nonce": "n", "deadline": Time.get_ticks_msec() + 10000}
	NetworkManager._rpc_auth_response("", key, "surum_testi")
	var admitted: bool = NetworkManager._admitted.has(0)
	assert(not NetworkManager._auth_nonce.has(0), "cevap tek seferlik")
	NetworkManager._admitted.erase(0)
	NetworkManager.is_host = old_host
	NetworkManager.room_password = old_password
	return admitted


func test_build_key_holds_protocol_and_balance_rev() -> void:
	var key: String = NetworkManager.build_key()
	assert(key == "%s/%d" % [NetworkManager.LOBBY_PROTOCOL, BalanceLogScript.BALANCE_REV], "anahtar: %s" % key)


func test_only_the_same_build_is_admitted() -> void:
	assert(_admits(NetworkManager.build_key()), "aynı sürüm girer")
	var older: String = "%s/%d" % [NetworkManager.LOBBY_PROTOCOL, BalanceLogScript.BALANCE_REV - 1]
	assert(not _admits(older), "eski denge sürümü giremez: %s" % older)
	assert(not _admits(NetworkManager.LOBBY_PROTOCOL), "yalnız protokol yollayan eski exe giremez")
	assert(not _admits("lobi-72/%d" % BalanceLogScript.BALANCE_REV), "eski protokol giremez")
