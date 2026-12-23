extends Node

const SecureCfg: GDScript = preload("res://scripts/security/secure_cfg.gd")
const ProgressReset: GDScript = preload("res://scripts/progress_reset.gd")


func _sealed(path: String, shards: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", shards)
	SecureCfg.save_cfg(cfg, path, "meta", true)


func _clean(path: String, marker: String) -> void:
	for p: String in [path, path + ".bak", path + ".bozuk", path + ".tmp", path + ProgressReset.BACKUP_SUFFIX, marker]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _run_reset(keep_main: bool) -> void:
	var stamp: int = Time.get_ticks_usec()
	var path: String = "user://test_reset_%d.cfg" % stamp
	var marker: String = "user://test_reset_marker_%d.cfg" % stamp
	_sealed(path, 100)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".tmp"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	if not keep_main:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ProgressReset.ensure("t%d" % stamp, path, marker)
	var res: Dictionary = SecureCfg.load_cfg(path, "meta", true)
	assert(int(res["status"]) == SecureCfg.Status.MISSING, "sıfırlanan ilerleme .tmp'den geri gelmemeli (asıl dosya %s)" % ("var" if keep_main else "yok"))
	assert(not FileAccess.file_exists(path + ".bak"), "eski yedek de kalmamalı")
	assert(FileAccess.file_exists(path + ProgressReset.BACKUP_SUFFIX), "sıfırlama öncesi kopya saklanır")
	_clean(path, marker)


func test_reset_does_not_come_back_from_a_leftover_tmp() -> void:
	_run_reset(true)


func test_reset_covers_a_save_that_only_exists_as_tmp() -> void:
	_run_reset(false)
