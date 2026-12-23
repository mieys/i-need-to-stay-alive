extends Node

const SecureCfg: GDScript = preload("res://scripts/security/secure_cfg.gd")

var _tmp: String = ""


func _begin() -> void:
	_tmp = "user://test_bozulma_%d.cfg" % Time.get_ticks_usec()
	for shards in [321, 400]:
		var cfg := ConfigFile.new()
		cfg.set_value("meta", "shards", shards)
		SecureCfg.save_cfg(cfg, _tmp, "meta", true)


func _end() -> void:
	for suffix in ["", ".bak", ".bozuk", ".tmp"]:
		if FileAccess.file_exists(_tmp + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp + suffix))


func _overwrite(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _shards(res: Dictionary) -> int:
	return int((res["cfg"] as ConfigFile).get_value("meta", "shards", -1))


func _expect_backup(bytes: PackedByteArray, label: String) -> void:
	_begin()
	_overwrite(_tmp, bytes)
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(bool(res["restored"]) and _shards(res) == 321, "%s: yedeğe dönülmeli, gelen %d" % [label, _shards(res)])
	_end()


func test_empty_file_uses_the_backup() -> void:
	_expect_backup(PackedByteArray(), "boş dosya")


func test_zero_filled_file_uses_the_backup() -> void:
	var zeros := PackedByteArray()
	zeros.resize(700)
	_expect_backup(zeros, "sıfır dolu dosya")


func test_garbage_file_uses_the_backup() -> void:
	_expect_backup("asdfgh".to_utf8_buffer(), "çöp dosya")


func test_interrupted_replace_reads_the_finished_tmp() -> void:
	_begin()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_tmp), ProjectSettings.globalize_path(_tmp + ".tmp"))
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.OK and _shards(res) == 400, "en yeni kayıt .tmp'den gelmeli, gelen %d" % _shards(res))
	assert(FileAccess.file_exists(_tmp) and not FileAccess.file_exists(_tmp + ".tmp"), ".tmp yerine konmalı")
	_end()


func test_missing_file_without_tmp_stays_missing() -> void:
	_begin()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.MISSING, "bilerek silinen kayıt yedekten geri gelmemeli")
	_overwrite(_tmp + ".tmp", "yarim".to_utf8_buffer())
	res = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.MISSING, "mühürsüz .tmp okunmaz")
	_end()


func test_forged_tmp_is_not_recovered() -> void:
	_begin()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	var f := FileAccess.open_encrypted(_tmp + ".tmp", FileAccess.WRITE, SecureCfg._enc_key("meta"))
	f.store_pascal_string(SecureCfg.MAGIC)
	f.store_pascal_string("[meta]\nshards=999999\n")
	f.store_pascal_string("00")
	f.close()
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.MISSING, "imzası tutmayan .tmp yüklenmez")
	assert(not FileAccess.file_exists(_tmp), "sahte .tmp asıl dosya olmaz")
	_end()


func test_tmp_of_another_file_kind_is_not_recovered() -> void:
	_begin()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_tmp), ProjectSettings.globalize_path(_tmp + ".tmp"))
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "records", true)
	assert(int(res["status"]) == SecureCfg.Status.MISSING, "başka dosya türünün anahtarıyla açılmaz")
	_end()


func test_old_plain_save_with_content_still_opens() -> void:
	_begin()
	_overwrite(_tmp, "[meta]\n\nshards=77\n".to_utf8_buffer())
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.LEGACY and _shards(res) == 77, "eski düz kayıt taşınmak üzere okunur")
	_end()


func test_sealed_save_with_wrong_signature_uses_the_backup_not_its_content() -> void:
	_begin()
	var f := FileAccess.open_encrypted(_tmp, FileAccess.WRITE, SecureCfg._enc_key("meta"))
	f.store_pascal_string(SecureCfg.MAGIC)
	f.store_pascal_string("[meta]\nshards=999999\n")
	f.store_pascal_string("00")
	f.close()
	var res: Dictionary = SecureCfg.load_cfg(_tmp, "meta", true)
	assert(bool(res["restored"]) and _shards(res) == 321, "kurcalanan değer alınmaz, gelen %d" % _shards(res))
	_end()
