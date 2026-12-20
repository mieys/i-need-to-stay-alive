extends RefCounted


const RAHAT := 0
const KOLAY := 1
const NORMAL := 2
const ZOR := 3
const OLUMCUL := 4
const CEHENNEM := 5

const DEFAULT := NORMAL
const COUNT := 6

const NAMES: Array[String] = ["RAHAT", "KOLAY", "NORMAL", "ZOR", "ÖLÜMCÜL", "CEHENNEM"]
const HP_MULT: Array[float] = [0.70, 0.85, 1.00, 1.25, 1.60, 2.20]
const DMG_MULT: Array[float] = [0.70, 0.85, 1.00, 1.15, 1.30, 1.50]


const OPEN_FROM_START := NORMAL


static func highest_open(best_cleared: int) -> int:
	return clampi(maxi(OPEN_FROM_START, best_cleared + 1), 0, COUNT - 1)


static func clamp_id(level: int) -> int:
	return clampi(level, 0, COUNT - 1)


static func skulls(level: int) -> int:
	return clamp_id(level) + 1


static func is_hell(level: int) -> bool:
	return level >= CEHENNEM


static func title(level: int) -> String:
	return NAMES[clamp_id(level)]


static func hp_mult(level: int) -> float:
	return HP_MULT[clamp_id(level)]


static func dmg_mult(level: int) -> float:
	return DMG_MULT[clamp_id(level)]


static func is_neutral(level: int) -> bool:
	return clamp_id(level) == NORMAL
