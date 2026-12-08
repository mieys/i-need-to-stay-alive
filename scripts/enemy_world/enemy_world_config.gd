extends RefCounted


static var _resolved: bool = false
static var _enabled: bool = false


static func enabled() -> bool:
	if not _resolved:
		_resolved = true
		_enabled = ClassDB.class_exists("EnemyWorld")
		if not _enabled:
			push_error("EnemyWorld eklentisi yüklü değil (gdextension/enemy_world bu platform için derlenmemiş?) - yaratıklar hareket etmeyecek")
		print("[Yaratık sistemi] ", "C++ EnemyWorld" if _enabled else "EKLENTİ YOK")
	return _enabled


static func puppets_enabled() -> bool:
	return OS.get_environment("ENEMY_WORLD_PUPPET") != "0"


static func set_enabled_for_tests(value: bool) -> void:
	_resolved = true
	_enabled = value and ClassDB.class_exists("EnemyWorld")
