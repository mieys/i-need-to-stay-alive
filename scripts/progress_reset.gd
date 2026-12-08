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
	marker.set_value("reset", key, EPOCH)
	marker.save(marker_path)
	return did
