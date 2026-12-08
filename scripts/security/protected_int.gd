extends RefCounted


const Guard := preload("res://scripts/security/security_guard.gd")

static var _rng: RandomNumberGenerator = _make_rng()

var tag: String = ""
var _enc: int = 0
var _key: int = 0
var _chk: int = 0


static func _make_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r


func _init(tag_name: String = "", initial: int = 0) -> void:
	tag = tag_name
	set_value(initial)


static func _checksum(enc: int, key: int) -> int:
	return ((enc * 40503) ^ (key * 65599) ^ 0x5bd1e995) + ((enc >> 7) ^ (key << 3))


func set_value(v: int) -> void:
	_key = _rng.randi() | (_rng.randi() << 32)
	_enc = v ^ _key
	_chk = _checksum(_enc, _key)


func get_value() -> int:
	if _chk != _checksum(_enc, _key):
		Guard.report("korumalı değer bozuldu: %s" % tag)
		set_value(0)
		return 0
	return _enc ^ _key


func add(delta: int) -> int:
	var v: int = get_value() + delta
	set_value(v)
	return v
