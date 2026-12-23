extends Node

## Yeniden başlatma onayı penceresi: oy bir kez gider, onaydan sonra pencere "Onay bekleniyor..." ile açık kalır,
## açılır açılmaz gelen basış (savaş ortasında gamepad A) sayılmaz, sonuç gelmezse kendiliğinden kapanır.

const DialogScript: GDScript = preload("res://scripts/restart_vote_dialog.gd")

var _votes: Array = []


func _open() -> CanvasLayer:
	_votes.clear()
	var d: CanvasLayer = DialogScript.new()
	d.connect("voted", func(ok: bool) -> void: _votes.append(ok))
	add_child(d)
	d.set_process(false)
	return d


func test_vote_is_sent_once_and_dialog_waits() -> void:
	var d := _open()
	var yes: Button = d.find_child("ApproveButton", true, false)
	yes.pressed.emit()
	assert(_votes.is_empty(), "ilk anda gelen basış yok sayılır")
	d.call("_process", 0.5)
	yes.pressed.emit()
	yes.pressed.emit()
	assert(_votes == [true], "tek oy")
	assert(not (d.find_child("Buttons", true, false) as Control).visible and (d.find_child("Waiting", true, false) as Control).visible)
	assert(not d.is_queued_for_deletion(), "sonuç gelene kadar açık")
	d.queue_free()


func test_reject_and_timeout_close() -> void:
	var d := _open()
	d.call("_process", 0.5)
	(d.find_child("RejectButton", true, false) as Button).pressed.emit()
	assert(_votes == [false])
	d.call("_process", NetworkManager.RESTART_VOTE_TIMEOUT)
	assert(not d.is_queued_for_deletion(), "süre + pay dolmadan kapanmaz")
	d.call("_process", 3.0)
	assert(d.is_queued_for_deletion(), "cevap hiç gelmezse takılı kalmaz")


func test_gamepad_can_reach_it() -> void:
	var d := _open()
	assert(d.is_in_group(&"gamepad_modal"))
	d.queue_free()
