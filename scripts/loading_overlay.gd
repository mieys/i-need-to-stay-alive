extends CanvasLayer


const FADE_TIME := 0.3
const WARM_TIMEOUT := 6.0
const SETTLE_FRAMES := 3
const FX_WARMUP_PATH := "res://scripts/fx_warmup.gd"
const HitchLogScript := preload("res://scripts/hitch_log.gd")

var _warm_t: float = 0.0
var _settle: int = -1

var progress_bar: ProgressBar = null
var _frames: int = -1


func _ready() -> void:
	layer = 128
	add_to_group(&"loading_overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func begin_handoff(bar: ProgressBar) -> void:
	progress_bar = bar
	_frames = 0
	set_process(true)


func _process(delta: float) -> void:
	if _frames < 0:
		return
	_frames += 1
	if _frames == 2:
		_warm_t += delta
		if is_instance_valid(progress_bar):
			progress_bar.value = minf(progress_bar.max_value - 1.0, progress_bar.value + delta * 2.0)
		if _settle < 0:
			if not _warm_finished() and _warm_t < WARM_TIMEOUT:
				_frames = 1
				return
			_settle = SETTLE_FRAMES
		if _settle > 0:
			_settle -= 1
			_frames = 1
			return
	if _frames == 2 and is_instance_valid(progress_bar):
		progress_bar.value = progress_bar.max_value
		var pct: Label = find_child("PercentLabel", true, false) as Label
		if pct:
			pct.text = "%100"
	elif _frames == 3:
		set_process(false)
		HitchLogScript.mark("yukleme_ekrani_kalkti")
		remove_from_group(&"loading_overlay")
		var tw := create_tween().set_parallel(true)
		for c: Node in get_children():
			if c is CanvasItem:
				tw.tween_property(c, "modulate:a", 0.0, FADE_TIME)
		tw.chain().tween_callback(queue_free)


func _warm_finished() -> bool:
	var fw: Script = load(FX_WARMUP_PATH) as Script
	if fw and not bool(fw.call("is_finished")):
		return false
	var tree: SceneTree = get_tree()
	var scene: Node = tree.current_scene
	if scene == null or scene.name != "Main":
		return false
	var dm: Node = tree.get_first_node_in_group(&"dungeon_manager")
	if dm and dm.has_method("warm_done") and not bool(dm.call("warm_done")):
		return false
	return true
