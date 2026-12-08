extends RefCounted


const LOG_PATH := "user://security_log.txt"
const LOG_MAX_BYTES := 262144

static var tampered: bool = false
static var reasons: Array[String] = []


static func dev_allowed() -> bool:
	return OS.has_feature("editor")


static func dev_env(env_name: String) -> String:
	if not dev_allowed():
		return ""
	return OS.get_environment(env_name)


static func report(reason: String, fatal: bool = true) -> void:
	if fatal:
		tampered = true
	if reasons.has(reason):
		return
	reasons.append(reason)
	_log("%s %s" % ["!" if fatal else "-", reason])


static func clear_flags() -> void:
	tampered = false
	reasons.clear()


static func _log(line: String) -> void:
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(LOG_PATH) else FileAccess.WRITE
	var f := FileAccess.open(LOG_PATH, mode)
	if f == null:
		return
	if f.get_length() > LOG_MAX_BYTES:
		f.close()
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
		if f == null:
			return
	f.seek_end()
	f.store_line("[%s] %s" % [Time.get_datetime_string_from_system(), line])
	f.close()


static func scan_install() -> void:
	if dev_allowed():
		return
	for a: String in OS.get_cmdline_args():
		var low: String = a.to_lower()
		if low == "--main-pack" or low == "--script" or low == "-s" or low == "--path" or low == "--editor" or low == "--remote-debug" \
				or low == "--gdb-stub" or low == "--debug":
			report("motor argümanı: %s" % low)
	var dir_path: String = OS.get_executable_path().get_base_dir()
	if dir_path == "" or not DirAccess.dir_exists_absolute(dir_path):
		return
	var exe_base: String = OS.get_executable_path().get_file().get_basename().to_lower()
	for f: String in DirAccess.get_files_at(dir_path):
		var lf: String = f.to_lower()
		if lf == "override.cfg":
			report("override.cfg bulundu", false)
		elif lf.ends_with(".pck") and lf.get_basename() != exe_base:
			report("ek paket: %s" % lf, false)
