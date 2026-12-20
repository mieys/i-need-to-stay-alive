# Balon evcilinin korku yüzleri (madde 1146). Kullanıcı: "balonun yüzü canım azaldıkça korkuyormuş gibi gözükmeye başlasın".
# Mevcut balon_sheet.png'nin YALNIZ yüz piksellerini değiştirir (gövde/ip/renkler aynı):
#   endise: kalkık kaşlar + düz ağız    korku: 2 px uzun gözler + açık "o" ağız + yanda ter damlası (kaşlar fazladan göz gibi duruyordu)
# Çıktı: assets/pets/balon/balon_sheet_<k>.png + balon_frames_<k>.tres (asıl .tres'in kopyası, yalnız doku yolu farklı)
#   python -I tools/gen_balon_yuz.py   (sonra Godot --headless --import)
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(ROOT, "assets", "pets", "balon")
FW, FH = 16, 30
INK = (0x14, 0x14, 0x14, 255)
BODY = (0xf1, 0xba, 0x37, 255)
SWEAT = (0x9f, 0xd8, 0xff, 255)
SWEAT_DARK = (0x4a, 0x8c, 0xd0, 255)


def face(im, fx, fy):
    def g(x, y):
        if not (0 <= x < FW and 0 <= y < FH):
            return (0, 0, 0, 0)
        return im.getpixel((fx + x, fy + y))
    inner = []
    for y in range(FH):
        for x in range(FW):
            if g(x, y) == INK and all(g(x + dx, y + dy)[3] > 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                inner.append((x, y))
    eyes = [p for p in inner if all(g(p[0] + dx, p[1] + dy) == BODY for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    eyes = sorted(sorted(eyes, key=lambda p: p[1])[:2])
    ey = min((p[1] for p in eyes), default=99)
    mouth = [p for p in inner if p not in eyes and ey < p[1] < 16]
    return eyes, mouth


def put(im, fx, fy, x, y, c):
    if 0 <= x < FW and 0 <= y < FH:
        im.putpixel((fx + x, fy + y), c)


def brows(im, fx, fy, eyes, lift):
    if len(eyes) != 2:
        return
    (lx, ly), (rx, ry) = eyes
    put(im, fx, fy, lx, ly - 2 - lift, INK)
    put(im, fx, fy, lx + 1, ly - 3 - lift, INK)
    put(im, fx, fy, rx, ry - 2 - lift, INK)
    put(im, fx, fy, rx - 1, ry - 3 - lift, INK)


def variant(src, kind):
    im = src.copy()
    for fy in range(0, src.height, FH):
        for fx in range(0, src.width, FW):
            eyes, mouth = face(src, fx, fy)
            if len(eyes) != 2 or not mouth:
                continue
            xs = [p[0] for p in mouth]
            top = min(p[1] for p in mouth)
            cx = (min(xs) + max(xs)) // 2
            for (x, y) in mouth:
                put(im, fx, fy, x, y, BODY)
            if kind == "endise":
                brows(im, fx, fy, eyes, 0)
                for x in range(cx - 1, cx + 2):
                    put(im, fx, fy, x, top, INK)
            else:
                for (x, y) in eyes:
                    put(im, fx, fy, x, y - 1, INK)
                for x in (cx, cx + 1):
                    for y in (top, top + 1):
                        put(im, fx, fy, x, y, INK)
                side = 12 if eyes[0][0] < 7 else 3
                put(im, fx, fy, side, eyes[0][1] - 3, SWEAT)
                put(im, fx, fy, side, eyes[0][1] - 2, SWEAT_DARK)
    return im


def main():
    src = Image.open(os.path.join(D, "balon_sheet.png")).convert("RGBA")
    tres = open(os.path.join(D, "balon_frames.tres"), encoding="utf-8").read()
    for kind in ("endise", "korku"):
        variant(src, kind).save(os.path.join(D, "balon_sheet_%s.png" % kind))
        t = tres.replace("res://assets/pets/balon/balon_sheet.png", "res://assets/pets/balon/balon_sheet_%s.png" % kind)
        assert t != tres
        open(os.path.join(D, "balon_frames_%s.tres" % kind), "w", encoding="utf-8", newline="\n").write(t)
    print("ok")


if __name__ == "__main__":
    main()
