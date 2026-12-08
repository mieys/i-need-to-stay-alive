extends RefCounted


const HIT_FRAME := {
	"enemy_agac": 4, "enemy_balkabagi": 3, "enemy_banshee": 3, "enemy_bitki": 4, "enemy_demon": 5,
	"enemy_golem": 5, "enemy_hayalet": 5, "enemy_iblis": 3, "enemy_iskelet": 4, "enemy_kabak": 3,
	"enemy_lich": 5, "enemy_mantar": 4, "enemy_minotaur": 3, "enemy_ork": 2, "enemy_rat": 4,
	"enemy_rontgen": 7, "enemy_sandworm": 3, "enemy_ucansetan": 3, "enemy_underground": 0,
	"enemy_vampire": 7, "enemy_wendigo": 3, "enemy_yarasa": 1, "enemy_zombie": 5,
	"enemy_slime1": 6, "enemy_slime2": 6, "enemy_slime3": 4, "enemy_slime4": 5, "enemy_slime5": 5,
	"enemy_slime6": 5, "enemy_slime7": 5,
	"enemy_goblin": 2, "enemy_gnoll": 4, "enemy_kertenkele": 4,
	"enemy_pelte1": 3, "enemy_pelte2": 4, "enemy_pelte3": 4,
	"enemy_gonca": 4, "enemy_filiz": 4, "enemy_medusa": 3,
	"enemy_kardes_kilic": 3, "enemy_kardes_ok": 5, "enemy_kardes_buyu": 4,
}
const FALLBACK_FRACTION := 0.4
const MAX_WINDUP := 0.4
const MAX_SPEED := 2.5


static func hit_frame(scene_path: String, cols: int) -> int:
	var key: String = scene_path.get_file().get_basename()
	if HIT_FRAME.has(key):
		return clampi(int(HIT_FRAME[key]), 0, maxi(cols - 1, 0))
	var fam: String = key
	while not fam.is_empty() and fam[fam.length() - 1] >= "0" and fam[fam.length() - 1] <= "9":
		fam = fam.substr(0, fam.length() - 1)
	if HIT_FRAME.has(fam):
		return clampi(int(HIT_FRAME[fam]), 0, maxi(cols - 1, 0))
	return clampi(int(round(float(cols) * FALLBACK_FRACTION)), 0, maxi(cols - 1, 0))


static func attack_speed(cols: int, fps: float, hit: int, start_frame: int, interval: float, ranged: bool) -> float:
	if ranged or cols <= 1 or fps <= 0.0:
		return 1.0
	var s: float = 1.0
	if interval > 0.0:
		s = maxf(s, float(cols) / fps / interval)
	s = maxf(s, float(maxi(hit - start_frame, 0)) / fps / MAX_WINDUP)
	return minf(s, MAX_SPEED)


const HOLD_PAD := 0.12


static func state_duration(cols: int, fps: float, speed: float, interval: float) -> float:
	if fps <= 0.0:
		return 0.0
	var natural: float = float(cols) / fps
	var clip: float = natural / maxf(speed, 0.01)
	if interval <= 0.0:
		return clip
	return maxf(clip, minf(natural, interval + HOLD_PAD))


static func hit_delay(hit: int, start_frame: int, fps: float, speed: float) -> float:
	if fps <= 0.0:
		return 0.0
	return float(maxi(hit - start_frame, 0)) / (fps * maxf(speed, 0.01))
