extends RefCounted


const THIN_FRAMES := false
const THIN_FRAME_W := 3

const OUTLINE := Color("#20150d")
const RIM := Color("#6a4a30")
const RIM_HI := Color("#86623f")
const RIM_LO := Color("#4b3320")
const PLANK := Color("#553623")
const PLANK_HI := Color("#5c3b26")
const PLANK_LO := Color("#53311a")
const PANEL := Color("#5a4734")
const INSET := Color("#271a11")
const STRIPE := Color("#342316")
const MARK := Color("#392618")
const PLATE_ON := Color("#3e2b1c")
const PLATE_HOVER := Color("#342417")
const DIVIDER := Color("#20150d99")
const HP_GREEN := Color("#3f9a3c")
const HP_RED := Color("#d63838")
const HP_GREEN_UNTIL := 0.5
const BLOOD_EDGE := Color("#6b0306")
const SHIELD_BAR := Color(0.24, 0.59, 0.91)
const ARMOR_BAR := Color8(232, 104, 182)
const MANA_GUARD_DIM := Color("#6f7780")
const HP_RED_BELOW := 0.2
const WARMTH_BAR := Color("#ef9a45")
const WARMTH_BAR_COLD := Color("#8cc0e6")
const WARMTH_FROST := Color("#bcdcf0")
const WARMTH_COLD_BELOW := 0.25


static func hp_color(pct: float, green: Color = HP_GREEN) -> Color:
	if pct >= HP_GREEN_UNTIL:
		return green
	var t: float = clampf((pct - HP_RED_BELOW) / (HP_GREEN_UNTIL - HP_RED_BELOW), 0.0, 1.0)
	return Color.from_hsv(lerpf(HP_RED.h, green.h, t), lerpf(HP_RED.s, green.s, t), lerpf(HP_RED.v, green.v, t))


const DOCK_INSET := Color("#1c120b")
const DOCK_MARK := Color("#342316")
const DOCK_STRIPE := Color("#2c1e12")
const DOCK_PLATE_ON := Color("#382618")

const TEXT := Color("#f3e6cc")
const DIM := Color("#c4b090")
const PRICE := Color("#f6d27e")
const ACCENT := Color("#f0c070")
const GOOD := Color("#b5d98a")
const BAD := Color("#f09a80")
const SHARD := Color("#ff8e2e")
const SOUL := Color("#f2c4ff")
const ACCENT_SOFT := Color("#e2c08a")
const ACCENT_DK := Color("#6a4416")
const ACCENT_TEXT := Color("#24160a")
const SPOT := Color("#c0803a")
const FILL_OLD := Color("#a56a28")
const EVO_EDGE := Color("#8a5fd0")
const EVO_FINAL_EDGE := Color("#d0523e")
const EVO_FILL := Color("#2c233a")
const EVO_FINAL_FILL := Color("#332123")
const SAVED := GOOD
const PICK_HOVER := Color("#ad8550")
const PICK_FRAME_HI := Color("#f6d9a9")
const PICK_FRAME_LO := Color("#b07a32")
const SAVED_EDGE := Color("#8fb466")
const SAVED_FILL := Color("#2d2b17")
const SAVED_FILL_HOVER := Color("#2f2f18")
const SAVED_BTN := Color("#7c9f52")
const SAVED_BTN_EDGE := Color("#3d5126")
const LEVEL_TIER_EDGE := [Color("#cdd1d6"), Color("#a6c6f4"), Color("#d8aef4"), Color("#f8a890")]
const LEVEL_TIER_GLOW := [Color("#e7f2ff"), Color("#4c95ff"), Color("#bf5eff"), Color("#ff4a14")]
const LEVEL_GAIN_GOLD := Color("#ffbd42")
const EVO_BAR_BASIC_EDGE: Color = LEVEL_TIER_EDGE[1]
const EVO_BAR_FINAL_EDGE: Color = LEVEL_TIER_EDGE[2]
const EVO_BAR_BASIC_FILL := Color("#1e2a3b")
const EVO_BAR_FINAL_FILL := EVO_FILL

const DEEP := Color("#140e09")
const WIN_INSET := Color("#1a110a")
const WIN_PANEL := INSET
const WIN_PANEL2 := STRIPE
const WIN_PANEL3 := PLATE_ON
const WIN_LINE := RIM_LO
const WIN_LINE_HI := RIM
const ITEM_WELL := RIM_LO

const DMG_HIT := Color("#f2dcb4")
const DMG_CRIT := Color("#f7a04a")
const DMG_DOT_POISON := Color("#b5d98a")
const DMG_DOT_BURN := Color("#eba873")
const DMG_DOT_BLEED := Color("#e5917c")
const DMG_DOT := Color("#d9c09a")

const STAT_DEALT := Color("#e8885a")
const STAT_TAKEN := Color("#8cc0e6")
const SOUL_FLAME := [Color("#8a5a24"), Color("#c98a34"), Color("#f0bd55"), Color("#fff0b8")]

const PLANK_BTN := {"face": Color("#6e4526"), "top": ACCENT, "low": Color("#a56a28"), "lip": Color("#5a3312")}
const PLANK_BTN_DARK := {"face": Color("#4b2d18"), "top": Color("#7a5433"), "low": Color("#331d0f"), "lip": Color("#23130a")}
const PLANK_BTN_OFF := {"face": Color("#352519"), "top": Color("#4b3524"), "low": Color("#281a10"), "lip": DOCK_INSET}
const PLANK_BTN_HOVER := Color("#ffb0542b")
const EMBOSS_GOLD := [Color("#ffe6a3"), Color("#e0a146")]
const EMBOSS_CREAM := [TEXT, Color("#cdb48c")]
const CHEST_LIGHT := Color("#f0b460")
const CHEST_LIGHT_ELITE := Color("#9d78e8")
const EGG_LIGHT := Color("#f2c65e")
const EGG_EYE := Color("#fff4c8")
const EGG_EYE_SHUT := Color("#8c7a4a")
const EGG_SHELL := [Color("#dcd335"), Color("#98a52c"), Color("#5b6c1b"), Color("#788b26")]

const PAPER_INK := Color("#2a170b")
const PAPER_INK2 := Color("#4e3119")
const PAPER_RED := Color("#7e2013")
const PAPER_WELL := Color("#83674a")

const INK := {
	"health": "#a9dc86",
	"damage": "#ff9a80",
	"crit": "#f4a86c",
	"speed": "#8ccaf0",
	"attack_speed": "#f0c070",
	"shield": "#94bef8",
	"shield_pen": "#e2b468",
	"exp": "#d0a8f6",
	"luck": "#e8d070",
	"range": "#f0a870",
	"cooldown": "#a9c6ee",
	"value": "#f6d27e",
	"passive": "#e6cf72",
	"text": "#f3e6cc",
}
