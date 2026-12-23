extends RefCounted


const EPOCH := 1
const MARKER_PATH := "user://progress_reset.cfg"
const BACKUP_SUFFIX := ".sifirlama_oncesi"

static var _checked: Dictionary = {}


static func ensure(key: String, file_path: String, marker_path: String = MARKER_PATH) -> bool:
	if _checked.has(key):
		return false
	_checked[key] = true
	var marker := ConfigFile.new()
	marker.load(marker_path)
	if int(marker.get_value("reset", key, 0)) >= EPOCH:
		return false
	var did: bool = false
	if FileAccess.file_exists(file_path):
		var abs_path: String = ProjectSettings.globalize_path(file_path)
		var backup: String = abs_path + BACKUP_SUFFIX
		if FileAccess.file_exists(file_path + BACKUP_SUFFIX):
			DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(abs_path, backup) != OK:
			DirAccess.remove_absolute(abs_path)
		did = true
	var tmp: String = file_path + ".tmp"
	if FileAccess.file_exists(tmp):
		var tmp_abs: String = ProjectSettings.globalize_path(tmp)
		if did or DirAccess.rename_absolute(tmp_abs, ProjectSettings.globalize_path(file_path) + BACKUP_SUFFIX) != OK:
			DirAccess.remove_absolute(tmp_abs)
		did = true
	if FileAccess.file_exists(file_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path + ".bak"))
	marker.set_value("reset", key, EPOCH)
	marker.save(marker_path)
	return did
