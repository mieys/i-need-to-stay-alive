extends RefCounted


const PumpkinBoss := preload("res://scripts/pumpkin_boss.gd")

const DIR := "res://assets/audio/boss/"
const MAX_DISTANCE := 1300.0

const FIRE := ["balkabagi_ates_1.wav", "balkabagi_ates_2.wav", "balkabagi_ates_3.wav", "balkabagi_ates_4.wav"]
const FIRE_PEAK := [0.36, 0.20, 0.28, 0.08]
const FIRE_DB := -9.0
const FIRE_PER_SALVO := 4
const RING_LAYERS := 2

const DASH := ["balkabagi_atilis_1.wav", "balkabagi_atilis_2.wav"]
const DASH_PEAK := [0.24, 0.48]
const DASH_DB := -5.0

const BOOK := "balkabagi_kitap.wav"
const BOOK_DB := -7.0
const SWEEP := "balkabagi_supurge.wav"
const SWEEP_PEAK := 0.30
const SWEEP_DB := -5.0
const VOICE := "balkabagi_ses.wav"
const VOICE_DB := -4.0

const DEMON_BIRTH := ["ucansetan_dogum.mp3", -4.0]
const DEMON_WING := ["ucansetan_kanat.mp3", -11.0]
const DEMON_WING_EVERY := 7.6
const DEMON_FIRE := ["ucansetan_atestopu.mp3", -6.0]
const DEMON_BEAM := ["ucansetan_lazer.mp3", -5.0]
const DEMON_RUSH := ["ucansetan_kilic.mp3", -5.0]
const DEMON_PHASE2 := ["ucansetan_faz2.mp3", -3.0]

const MEDUSA_BIRTH := ["medusa_dogum.mp3", -4.0]
const MEDUSA_DASH := ["medusa_dash.mp3", -5.0]
const MEDUSA_BITE := ["medusa_isirik.mp3", -5.0]
const MEDUSA_WARN := ["medusa_uyari.mp3", -6.0]
const MEDUSA_FIRE := ["medusa_ates.mp3", -4.0]
const MEDUSA_PHASE2 := ["medusa_faz2.mp3", -3.0]

const WENDIGO_IDLE := ["wendigo_bekleme.wav", -9.0]
const WENDIGO_STEP := ["wendigo_adim.wav", -9.0]
const WENDIGO_CLAW := ["wendigo_pence.wav", -6.0]
const WENDIGO_CLAW_HIT := 0.333
const WENDIGO_VINES := ["wendigo_sarmasik.wav", -6.0]
const WENDIGO_SLAM := ["wendigo_yere_vurma.wav", -4.0]
const WENDIGO_ROCKS := ["wendigo_kaya.wav", -5.0]

const SINGLE_EVENTS := {
	"wendigo_idle": WENDIGO_IDLE, "wendigo_vines": WENDIGO_VINES, "wendigo_slam": WENDIGO_SLAM, "wendigo_rocks": WENDIGO_ROCKS,
	"demon_birth": DEMON_BIRTH, "demon_wing": DEMON_WING, "demon_beam": DEMON_BEAM, "demon_rush": DEMON_RUSH,
	"demon_phase2": DEMON_PHASE2, "medusa_birth": MEDUSA_BIRTH, "medusa_dash": MEDUSA_DASH, "medusa_bite": MEDUSA_BITE,
	"medusa_phase2": MEDUSA_PHASE2,
}


static func salvo_shot_indices(shots: int) -> Array[int]:
	var out: Array[int] = []
	var n: int = mini(FIRE_PER_SALVO, shots)
	for i in range(n):
		out.append(0 if n <= 1 else int(round(float(i) * float(shots - 1) / float(n - 1))))
	return out


static func layers(event: String, shots: int = 0, voice: bool = false, first_fire: int = 0) -> Array:
	var out: Array = []
	match event:
		"salvo":
			var idx: Array[int] = salvo_shot_indices(shots)
			for i in range(idx.size()):
				var f: int = (first_fire + i) % FIRE.size()
				var at: float = PumpkinBoss.SALVO_WINDUP + float(idx[i]) * PumpkinBoss.SALVO_GAP
				out.append([FIRE[f], maxf(0.0, at - float(FIRE_PEAK[f])), FIRE_DB])
		"ring", "ring_p2":
			var waves: Array[float] = [PumpkinBoss.RING_WINDUP]
			if event == "ring_p2":
				waves.append(PumpkinBoss.RING_WINDUP + PumpkinBoss.RING_SECOND_DELAY)
			for w in range(waves.size()):
				for i in range(RING_LAYERS):
					var f2: int = (first_fire + w * RING_LAYERS + i) % FIRE.size()
					out.append([FIRE[f2], maxf(0.0, waves[w] - float(FIRE_PEAK[f2])), FIRE_DB])
		"dash":
			for i in range(DASH.size()):
				out.append([DASH[i], maxf(0.0, PumpkinBoss.DASH_WINDUP - float(DASH_PEAK[i])), DASH_DB])
		"summon":
			out.append([BOOK, 0.0, BOOK_DB])
			out.append([SWEEP, maxf(0.0, PumpkinBoss.SUMMON_WINDUP - SWEEP_PEAK), SWEEP_DB])
			if voice:
				out.append([VOICE, 0.0, VOICE_DB])
		"demon_fire":
			out.append([DEMON_FIRE[0], 0.4, DEMON_FIRE[1]])
		"medusa_gaze":
			out.append([MEDUSA_WARN[0], 0.0, MEDUSA_WARN[1]])
			out.append([MEDUSA_FIRE[0], 0.9, MEDUSA_FIRE[1]])
		_:
			if SINGLE_EVENTS.has(event):
				var one: Array = SINGLE_EVENTS[event]
				out.append([one[0], 0.0, one[1]])
	return out


static func play_event(host: Node2D, event: String, shots: int = 0, voice: bool = false) -> void:
	for l: Array in layers(event, shots, voice, randi() % FIRE.size()):
		play(host, DIR + str(l[0]), float(l[2]), float(l[1]))


static func play(host: Node2D, path: String, volume_db: float, delay: float = 0.0, max_distance: float = MAX_DISTANCE) -> AudioStreamPlayer2D:
	if host == null or not host.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return null
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = stream
	sfx.volume_db = volume_db
	sfx.max_distance = max_distance
	sfx.pitch_scale = randf_range(0.97, 1.03)
	host.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	if delay > 0.01:
		host.get_tree().create_timer(delay, false).timeout.connect(sfx.play)
	else:
		sfx.play()
	return sfx
