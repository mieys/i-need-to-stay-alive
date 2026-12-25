extends RefCounted


const WINDOW_SEC := 6
const IDLE_GAP_MS := 60000

var active: bool = false

var _started_msec: int = 0
var _worst_msec: int = 0
var _details: String = ""
var _slot_msec: int = 0
var _last_step_msec: int = 0
var _sends: Array[int] = [0]
var _frames: Array[int] = [0]
var _ults: Array[bool] = [false]


func count_send() -> void:
	_sends[-1] += 1


func idle() -> void:
	_last_step_msec = 0


func step(now_msec: int, ult_on: bool) -> void:
	var gap: int = now_msec - _last_step_msec if _last_step_msec > 0 else 0
	if _last_step_msec == 0 or gap > IDLE_GAP_MS:
		gap = 0
		_slot_msec = now_msec
		_sends = [0]
		_frames = [0]
		_ults = [false]
	_last_step_msec = now_msec
	if now_msec - _slot_msec >= 1000:
		_slot_msec = now_msec
		_sends.append(0)
		_frames.append(0)
		_ults.append(false)
		if _sends.size() > WINDOW_SEC:
			_sends.pop_front()
			_frames.pop_front()
			_ults.pop_front()
	_frames[-1] = maxi(_frames[-1], gap)
	if ult_on:
		_ults[-1] = true


func begin(now_msec: int, silence_msec: int, ult_on: bool, info: String) -> String:
	active = true
	_started_msec = now_msec
	_worst_msec = silence_msec
	var sends: int = 0
	var frame: int = 0
	for i in range(_sends.size()):
		sends += _sends[i]
		frame = maxi(frame, _frames[i])
	var ult: String = "açık" if ult_on else ("az önce açıktı" if _ults.has(true) else "kapalı")
	_details = "ulti=%s %s | son %d sn: hasar mesajı=%d en uzun kare=%d ms" % [ult, info, WINDOW_SEC, sends, frame]
	return "başladı: sessizlik=%d ms | %s" % [silence_msec, _details]


func track(silence_msec: int) -> void:
	_worst_msec = maxi(_worst_msec, silence_msec)


func finish(now_msec: int, recovered: bool) -> String:
	active = false
	return "bitti (%s): uyarı %.1f sn, en uzun sessizlik %.1f sn | %s" % ["bağlantı geri geldi" if recovered else "bağlantı dönmeden çıkıldı / host devri",
		float(now_msec - _started_msec) / 1000.0, float(_worst_msec) / 1000.0, _details]
