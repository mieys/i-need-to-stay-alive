# Skill barı evrim kulağının ok dokuları (madde 1106 okunun kulak sürümü, 2026-12-10).
# Yeni sanat çizilmez: mevcut mor ok (hud_evo_up.png) ayağı (rün çizgileri) kesilerek kullanılır.
#   hud_evo_arrow_final.png = mor ok aynen (final evrim).
#   hud_evo_arrow_temel.png = aynı okun YIQ ton döndürmesi maviye (parlaklık, gölge, kontur aynı).
# Kulak dolguları HudTheme'de: final = EVO_FILL (#2c233a), temel = EVO_BASIC_FILL (#1e2a3b: EVO_FILL parlaklığı, okun mavi tonu).
# Kullanım: python -I uret_ok.py <proje_kökü>
import math
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(sys.argv[1])
KIT = ROOT / "assets/ui/kit"
BLUE_REF = (112, 172, 250)  # seçilen A prototipindeki (evo_cerceve.py) mavi hedef
PURPLE_REF = (160, 94, 173)  # mor okun orta tonu


def yiq(r, g, b):
    return (0.299 * r + 0.587 * g + 0.114 * b, 0.596 * r - 0.274 * g - 0.322 * b, 0.211 * r - 0.523 * g + 0.312 * b)


def rgb(Y, I, Q):
    f = lambda v: max(0, min(255, round(v)))
    return (f(Y + 0.956 * I + 0.621 * Q), f(Y - 0.272 * I - 0.647 * Q), f(Y - 1.106 * I + 1.703 * Q))


def hue(c):
    _, i, q = yiq(*c)
    return math.atan2(q, i)


def turn(c, d):
    Y, I, Q = yiq(*c)
    return rgb(Y, I * math.cos(d) - Q * math.sin(d), I * math.sin(d) + Q * math.cos(d))


def main() -> None:
    a = Image.open(KIT / "hud_evo_up.png").convert("RGBA")
    a = a.crop((0, 0, a.width, 33))  # sanat satırı 0-10: baş + gövde; ayak satır 11'den başlar
    a.save(KIT / "hud_evo_arrow_final.png")
    d = hue(BLUE_REF) - hue(PURPLE_REF)
    b = a.copy()
    p = b.load()
    for y in range(b.height):
        for x in range(b.width):
            r, g, bl, al = p[x, y]
            if al:
                p[x, y] = (*turn((r, g, bl), d), al)
    b.save(KIT / "hud_evo_arrow_temel.png")


if __name__ == "__main__":
    main()
