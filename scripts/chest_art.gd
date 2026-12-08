extends RefCounted


const TEXEL := 0.8
const FRAME_PX := 32
const FRAME_WU := FRAME_PX * TEXEL
const FRAME_COUNT := 2
const FRAME_CLOSED := 0
const FRAME_OPEN := 1
const CHEST_ANCHOR_PX := Vector2(16, 31)

const NORMAL_SHEET := preload("res://assets/sprites/chests/sandik_normal.png")
const ELITE_SHEET := preload("res://assets/sprites/chests/sandik_elit.png")


static func sheet(elite: bool) -> Texture2D:
	return ELITE_SHEET if elite else NORMAL_SHEET
