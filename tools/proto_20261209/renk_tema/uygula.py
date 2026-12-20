import os
import re
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BACKUP = HERE / "yedek"
_src = (HERE / "renklendir.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(HERE / "renklendir.py")}
exec(_src, G)
rgb_to_lab = G["rgb_to_lab"]
lab_to_rgb = G["lab_to_rgb"]
brown_mask = G["brown_mask"]

HUE = 295.0
CK = 1.0

THEME_NAMES = ["OUTLINE", "RIM", "RIM_HI", "RIM_LO", "PLANK", "PLANK_HI", "PLANK_LO", "PANEL", "INSET", "STRIPE",
               "MARK", "PLATE_ON", "PLATE_HOVER", "DIVIDER", "DOCK_INSET", "DOCK_MARK", "DOCK_STRIPE",
               "DOCK_PLATE_ON", "DEEP", "WIN_INSET"]

LINES = {
    "scripts/hud.gd": [435, 436, 1247],
    "scripts/ui_kit.gd": [167, 169, 171, 178, 179],
    "scripts/boss_bar_art.gd": [6, 7, 9, 10, 11, 12, 19, 24],
    "scripts/skill_icon.gd": [544, 563, 580, 593, 594],
    "scripts/wait_overlay.gd": [175],
    "scripts/fire_menu_kit.gd": [218],
    "scripts/mine_fill_bar.gd": [9, 10],
    "scripts/settings_screen.gd": [213, 444],
    "scripts/records_screen.gd": [408],
    "scripts/world_event_banner.gd": [48, 256],
    "scripts/level_up_screen.gd": [1115],
    "scripts/chest_menu.gd": [144],
    "scripts/lobby_menu.gd": [236],
    "scripts/main.gd": [1866],
    "scripts/menu_weapon_picker.gd": [121],
    "scripts/pause_menu.gd": [150],
    "scripts/victory_overlay.gd": [31],
    "scripts/splash_screen.gd": [38],
    "scripts/touch_controls.gd": [17],
    "scenes/hud.tscn": [23, 28, 116, 149, 480],
    "scenes/stats_panel.tscn": [8, 13, 27, 29, 39, 47, 52],
    "scenes/inventory_panel.tscn": [12, 17, 27, 29, 58, 63],
    "scenes/level_up_screen.tscn": [31, 36],
    "scenes/chest_menu.tscn": [10, 15],
}

PNG_DIRS_ALL = ["assets/ui/panel_doku"]
PNG_FILES = ["assets/fonts/wood/dark.png", "assets/fonts/wood/dark_pressed.png",
             "assets/ui/wood_plank/pill.png", "assets/ui/wood_plank/pill_dark.png",
             "assets/ui/wood_plank/sq.png", "assets/ui/wood_plank/sq_dark.png",
             "assets/ui/shop_redesign/item_slot.png", "assets/ui/ana_menu/kiris_suslu.png", "assets/ui/ana_menu/sol_golge.png"]
GAME_PREFIX = ["btn_bark_", "btn_hud_", "btn_mini_bark_", "btn_mini_hud_", "hud_inset", "hud_plaque_clean", "inset",
               "scroll_grab", "slider_track", "slot_cell", "slot_hover", "slot_normal", "slot_selected", "toggle_",
               "panel", "card_normal", "card_tall", "card_selected", "card_sold", "banner", "plaque", "knob",
               "arrow_down", "keycap", "btn_focus", "btn_mini_focus", "levelup_title_glow", "levelup_reroll_",
               "tag_temel", "tag_ulti", "sign", "rope"]

HEX = re.compile(r'(Color(?:\.html)?\(\s*"#?)([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(")')
FLT = re.compile(r'(?<![A-Za-z_])(Color\(\s*)([0-9.]+)(\s*,\s*)([0-9.]+)(\s*,\s*)([0-9.]+)(\s*(?:,\s*[0-9.]+\s*)?\))')


def conv(rgb):
    rgb = np.asarray(rgb, dtype=np.float64).reshape(-1, 3)
    lab = rgb_to_lab(rgb)
    w = brown_mask(lab)[:, None]
    L = lab[:, 0]
    C = np.hypot(lab[:, 1], lab[:, 2])
    hr = np.radians(HUE)
    new = lab_to_rgb(np.stack([L, C * CK * np.cos(hr), C * CK * np.sin(hr)], -1))
    return rgb * (1 - w) + new * w, w[:, 0]


def backup(rel):
    dst = BACKUP / rel
    if not dst.exists():
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, dst)


def conv_line(line):
    def h(m):
        c = [int(m.group(2)[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        out, w = conv(c)
        if w[0] < 0.5:
            return m.group(0)
        hx = "".join("%02x" % int(round(v * 255)) for v in np.clip(out[0], 0, 1))
        return m.group(1) + hx + (m.group(3) or "") + m.group(4)

    def f(m):
        c = [float(m.group(i)) for i in (2, 4, 6)]
        if max(c) > 1.0:
            return m.group(0)
        out, w = conv(c)
        if w[0] < 0.5:
            return m.group(0)
        o = ["%.3f" % v for v in np.clip(out[0], 0, 1)]
        return m.group(1) + o[0] + m.group(3) + o[1] + m.group(5) + o[2] + m.group(7)

    return FLT.sub(f, HEX.sub(h, line))


def edit_text(rel, pick):
    p = ROOT / rel
    raw = p.read_bytes()
    txt = raw.decode("utf8")
    nl = "\r\n" if "\r\n" in txt else "\n"
    lines = txt.split(nl)
    changed = 0
    for i, line in enumerate(lines):
        if pick(i + 1, line):
            new = conv_line(line)
            if new != line:
                lines[i] = new
                changed += 1
                print(f"  {rel}:{i + 1}: {new.strip()[:110]}")
    if changed:
        backup(rel)
        p.write_bytes(nl.join(lines).encode("utf8"))
    return changed


def edit_png(rel):
    p = ROOT / rel
    im = Image.open(p)
    mode = im.mode
    a = np.asarray(im.convert("RGBA")).astype(np.float64) / 255.0
    vis = a[..., 3] > 0
    if not vis.any():
        return 0
    out, w = conv(a[..., :3][vis])
    n = int((w > 0.05).sum())
    if n == 0:
        return 0
    backup(rel)
    b = a.copy()
    b[..., :3][vis] = out
    res = Image.fromarray((np.clip(b, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    if mode == "RGB":
        res = res.convert("RGB")
    res.save(p)
    return n


def png_targets():
    out = list(PNG_FILES)
    for d in PNG_DIRS_ALL:
        out += [p.relative_to(ROOT).as_posix() for p in sorted((ROOT / d).glob("*.png"))]
    for p in sorted((ROOT / "assets/ui/kit").glob("*.png")):
        if "icon" not in p.name and "evo" not in p.name:
            out.append(p.relative_to(ROOT).as_posix())
    for d in ("assets/ui/game", "assets/ui/menu"):
        for p in sorted((ROOT / d).glob("*.png")):
            if any(p.stem.startswith(x) for x in GAME_PREFIX) and "tier" not in p.stem:
                out.append(p.relative_to(ROOT).as_posix())
    return out


def main():
    dry = "--dry" in sys.argv
    if "--text" in sys.argv or "--all" in sys.argv:
        names = set(THEME_NAMES)
        edit_text("scripts/hud_theme.gd", lambda n, l: (m := re.match(r"const (\w+)\s*:?=", l)) is not None and m.group(1) in names)
        for rel, nums in LINES.items():
            s = set(nums)
            edit_text(rel, lambda n, l, s=s: n in s)
    if "--png" in sys.argv or "--all" in sys.argv:
        for rel in png_targets():
            if dry:
                print(rel)
                continue
            n = edit_png(rel)
            print(f"  png {n:6d} {rel}")


main()
