extends RefCounted


const AMBIENT_BUS := &"Ambient"
const MUFFLE_BUS := &"BarrierMuffle"
const MUSIC_BUS := &"Music"
const FIRE_BUS := &"Fire"
const HEARTH_BUS := &"Hearth"
const HEARTH_REVERB := [0.35, 0.7, 22.0, 0.15, 0.8, 0.1, 1.0, 0.1]
const HEARTH_DRY_FAR := 0.6
const HEARTH_WET_FAR := 0.4
const MUFFLE_CUTOFF_HZ := 1200.0
const MUFFLE_VOLUME_DB := -1.0
const RIM_WEAPON_BUS := &"BarrierRimWeapon"
const RIM_WEAPON_CUTOFF_HZ := 1000.0
const RIM_WEAPON_RESONANCE := 0.9
const RIM_WEAPON_VOLUME_DB := 1.0
const MUFFLE_REVERB := [0.65, 0.55, 55.0, 0.3, 0.9, 0.15, 0.9, 0.35]
const RIM_WEAPON_REVERB := [0.7, 0.4, 85.0, 0.45, 0.8, 0.1, 0.9, 0.5]


const REMOTE_WEAPON_VOLUME_MULT := 0.85


static func remote_weapon_db() -> float:
	return linear_to_db(REMOTE_WEAPON_VOLUME_MULT)


static var in_dome: bool = false


static func _ensure(bus_name: StringName) -> int:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx != -1:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")
	if bus_name == MUSIC_BUS:
		return idx
	var rim: bool = bus_name == RIM_WEAPON_BUS
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = RIM_WEAPON_CUTOFF_HZ if rim else MUFFLE_CUTOFF_HZ
	if rim:
		lp.resonance = RIM_WEAPON_RESONANCE
	AudioServer.add_bus_effect(idx, lp)
	AudioServer.set_bus_effect_enabled(idx, 0, bus_name != AMBIENT_BUS)
	if bus_name == MUFFLE_BUS or rim:
		AudioServer.add_bus_effect(idx, make_reverb(RIM_WEAPON_REVERB if rim else MUFFLE_REVERB))
	var vol: float = 0.0
	if bus_name == MUFFLE_BUS:
		vol = MUFFLE_VOLUME_DB
	elif rim:
		vol = RIM_WEAPON_VOLUME_DB
	AudioServer.set_bus_volume_db(idx, vol)
	return idx


static func make_reverb(cfg: Array) -> AudioEffectReverb:
	var rv := AudioEffectReverb.new()
	rv.room_size = cfg[0]
	rv.damping = cfg[1]
	rv.predelay_msec = cfg[2]
	rv.predelay_feedback = cfg[3]
	rv.spread = cfg[4]
	rv.hipass = cfg[5]
	rv.dry = cfg[6]
	rv.wet = cfg[7]
	return rv


static func route_rim_sound(p: AudioStreamPlayer2D, on: bool) -> void:
	if p == null:
		return
	if on and in_dome:
		_ensure(RIM_WEAPON_BUS)
		p.bus = RIM_WEAPON_BUS
	elif p.bus == RIM_WEAPON_BUS:
		p.bus = &"Master"


static func ambient_bus() -> StringName:
	_ensure(AMBIENT_BUS)
	return AMBIENT_BUS


static func fire_bus() -> StringName:
	if AudioServer.get_bus_index(FIRE_BUS) == -1:
		_ensure(AMBIENT_BUS)
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, FIRE_BUS)
		AudioServer.set_bus_send(idx, AMBIENT_BUS)
		AudioServer.add_bus_effect(idx, AudioEffectLowPassFilter.new())
		AudioServer.add_bus_effect(idx, AudioEffectPanner.new())
	return FIRE_BUS


static func set_fire_space(cutoff_hz: float, pan: float) -> void:
	var idx: int = AudioServer.get_bus_index(FIRE_BUS)
	if idx == -1:
		return
	(AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter).cutoff_hz = cutoff_hz
	(AudioServer.get_bus_effect(idx, 1) as AudioEffectPanner).pan = pan


static func hearth_bus() -> StringName:
	if AudioServer.get_bus_index(HEARTH_BUS) == -1:
		_ensure(AMBIENT_BUS)
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, HEARTH_BUS)
		AudioServer.set_bus_send(idx, AMBIENT_BUS)
		AudioServer.add_bus_effect(idx, AudioEffectLowPassFilter.new())
		AudioServer.add_bus_effect(idx, AudioEffectPanner.new())
		AudioServer.add_bus_effect(idx, make_reverb(HEARTH_REVERB))
	return HEARTH_BUS


static func set_hearth_space(cutoff_hz: float, pan: float, far: float) -> void:
	var idx: int = AudioServer.get_bus_index(HEARTH_BUS)
	if idx == -1:
		return
	(AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter).cutoff_hz = cutoff_hz
	(AudioServer.get_bus_effect(idx, 1) as AudioEffectPanner).pan = pan
	var reverb := AudioServer.get_bus_effect(idx, 2) as AudioEffectReverb
	reverb.dry = lerpf(HEARTH_REVERB[6], HEARTH_DRY_FAR, far)
	reverb.wet = lerpf(HEARTH_REVERB[7], HEARTH_WET_FAR, far)


static func music_bus() -> StringName:
	_ensure(MUSIC_BUS)
	return MUSIC_BUS


static func muffle_bus() -> StringName:
	_ensure(MUFFLE_BUS)
	return MUFFLE_BUS


static func set_ambient_muffled(on: bool) -> void:
	in_dome = on
	var idx: int = _ensure(AMBIENT_BUS)
	AudioServer.set_bus_effect_enabled(idx, 0, on)
	AudioServer.set_bus_volume_db(idx, MUFFLE_VOLUME_DB if on else 0.0)
