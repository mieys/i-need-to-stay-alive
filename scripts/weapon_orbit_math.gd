class_name WeaponOrbitMath
extends RefCounted

const ICON_SIZE_MULT: float = 0.85

const HOVER_SHADOW_BASE_GAP: float = 62.0
const HOVER_SHADOW_LOWEST_SLOT_Y: float = -28.0
const HOVER_SHADOW_HEIGHT_TO_GROUND: float = 0.9


static func hover_shadow_gap(slot_y: float) -> float:
	return HOVER_SHADOW_BASE_GAP + maxf(0.0, HOVER_SHADOW_LOWEST_SLOT_Y - slot_y) * HOVER_SHADOW_HEIGHT_TO_GROUND
