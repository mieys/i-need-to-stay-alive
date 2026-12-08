#!/usr/bin/env python3
"""TEK buyuk sayfa (tum animasyonlar art arda) halinde gelen karakter guncellemelerini oyuna alir (2026-11-17).

Kullanim (repo kokunden):
    python tools/import_tek_sayfa_karakter.py --src "<zip'ten acilan klasor>" [--only elara,talon] [--dry]

Kaynak bicimi (kullanicinin Desktop.zip'i, 2026-11-17): her karakter klasorunde TEK png, 2304x11808 = 6x buyutulmus
384x1968 sanat px = 48x48 hucre, satir basina 8 kare, 324 kare SOLDAN SAGA / YUKARIDAN ASAGIYA tek seri halinde.
Her animasyon bir BLOK: once asagi, sonra yukari, sol, sag (her yon N kare). Blok baslangiclari mevcut oyun sayfalariyla
maske eslestirmesiyle bulundu (Elara: 13 sayfanin hepsi IoU ~1.0). Oyunda kullanilmayan bloklar (orak, kilic savurma,
el sallama, gulme, kollar kavusturma, icme, cuval tasima...) ALINMAZ.

Yaptiklari: assets/characters/<anahtar>/sheets/<ad>.png'yi AYNI kare sayisiyla yeniden yazar (satirlar asagi/sol/sag/yukari,
oyunun duzeni) -> SpriteFrames .tres'e DOKUNULMAZ (ride/ghostrise/bat/golem gibi ek klipler korunur). Karakterde o sayfa
hic yoksa (Oakley'de sit) sayfa yazilir ve klipler import_ek_animasyonlar.patch_frames_add_clips ile eklenir; ardindan
tools/add_ride_clips.py kosulmali. Secim ekrani portresi (idle asagi ilk kare) yeniden yazilir.
"""
import argparse
import os
import sys
import unicodedata

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_ek_animasyonlar import patch_frames_add_clips  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHAR_DIR = os.path.join(ROOT, "assets", "characters")
CELL = 48
PER_ROW = 8
SRC_DIR_ORDER = ["down", "up", "left", "right"]  # kaynak blok icindeki yon sirasi
GAME_ROWS = ["down", "left", "right", "up"]       # oyun sayfasindaki satir sirasi

# oyun sayfasi -> (kaynak blok baslangic karesi, yon basina kare)
BLOCKS = {
    "idle": (0, 4), "walk": (16, 6), "run": (40, 6), "pickup": (64, 4), "strike": (80, 4), "chop": (96, 4),
    "hurt": (172, 2), "downed": (180, 2), "death": (188, 3), "eat": (200, 3), "shrug": (252, 4),
    "sit": (284, 4), "read": (300, 4),
}
# sayfa yoksa eklenecek klipler: (dongu, fps) - import_character_sheets.SHEETS ile ayni
NEW_CLIP_SPEC = {"sit": (True, 4.0)}

# klasor adi (ascii, kucuk harf) -> (anahtar, frames .tres, portre)
CHARS = {
    "elara": ("elara", "elara_frames.tres", "elara_portrait.png"),
    "matthew": ("matthew", "matthew_frames.tres", "matthew_portrait.png"),
    "oakley": ("oakley", "oyku_frames.tres", "oyku_portrait.png"),
    "talon": ("talon", "talha_frames.tres", "talha_portrait.png"),
    "buyucu": ("buyucu", "buyucu_frames.tres", "buyucu_portrait.png"),
}


def ascii_key(name):
    return unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode("ascii").lower().strip()


def match_key(folder):
    k = ascii_key(folder)
    if k in CHARS:
        return k
    if k.startswith("b") and ("kz" in k or "kiz" in k or k.startswith("buy")):  # "buyucu kiz" bozuk kodlanabilir
        return "buyucu"
    return None


def load_frames(png):
    a = np.array(Image.open(png).convert("RGBA"))
    k = a.shape[1] // (CELL * PER_ROW)
    small = a[::k, ::k]
    if not (np.repeat(np.repeat(small, k, 0), k, 1) == a).all():
        raise SystemExit(f"{png}: tam {k}x nearest buyutme degil")
    rows = small.shape[0] // CELL
    return [small[(i // PER_ROW) * CELL:(i // PER_ROW + 1) * CELL, (i % PER_ROW) * CELL:(i % PER_ROW + 1) * CELL]
            for i in range(rows * PER_ROW)]


def build_sheet(frames, sheet):
    start, n = BLOCKS[sheet]
    out = np.zeros((4 * CELL, n * CELL, 4), np.uint8)
    for r, d in enumerate(GAME_ROWS):
        base = start + SRC_DIR_ORDER.index(d) * n
        for c in range(n):
            out[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = frames[base + c]
    return out


def iou(a, b):
    ma, mb = a[:, :, 3] > 10, b[:, :, 3] > 10
    u = (ma | mb).sum()
    return 1.0 if u == 0 else (ma & mb).sum() / u


def import_char(key_in, png, dry):
    key, frames_name, portrait = CHARS[key_in]
    print(f"== {key}  ({os.path.basename(png)})")
    frames = load_frames(png)
    sheet_dir = os.path.join(CHAR_DIR, key, "sheets")
    for sheet in BLOCKS:
        new = build_sheet(frames, sheet)
        path = os.path.join(sheet_dir, sheet + ".png")
        if os.path.exists(path):
            old = np.array(Image.open(path).convert("RGBA"))
            if old.shape != new.shape:
                raise SystemExit(f"  {sheet}: boyut farkli eski {old.shape} yeni {new.shape} - kare sayisi uyusmuyor")
            n = BLOCKS[sheet][1]
            ious = [iou(old[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL], new[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL])
                    for r in range(4) for c in range(n)]
            changed = (old != new).any(2).sum()
            print(f"  {sheet:7s} {n} kare: degisen piksel {changed:5d}, en dusuk silet IoU {min(ious):.2f}")
            if not dry:
                Image.fromarray(new).save(path)
        else:
            print(f"  {sheet:7s} YENI sayfa (karakterde yoktu)")
            if not dry:
                Image.fromarray(new).save(path)
                loop, fps = NEW_CLIP_SPEC[sheet]
                patch_frames_add_clips(os.path.join(CHAR_DIR, frames_name), f"res://assets/characters/{key}/sheets/{sheet}.png",
                                       f"{sheet}_sheet", sheet, BLOCKS[sheet][1], loop, fps)
    if not dry:
        Image.fromarray(build_sheet(frames, "idle")[0:CELL, 0:CELL]).save(os.path.join(CHAR_DIR, portrait))
        print(f"  portre: {portrait}")


def import_new_char(png, key, frames_name, portrait):
    """YENI karakter (2026-12-05, madde 975 - adi henuz yok, anahtar "pembe"): TEK sayfadan TUM oyun sayfalari yazilir, SpriteFrames
    import_character_sheets.write_frames ile SIFIRDAN uretilir (klip adlari/dongu/fps oradaki SHEETS ile ayni), portre + ride_* (oturma
    son karesi, tools/add_ride_clips.py). Karaktere ozel ek klipler (E ucus fly_*, R formu rform_*/rin_*) tools/gen_pembe_klipler.py
    ile SONRADAN eklenir - bu kip yeniden kosulursa o betik de kosulmali."""
    import import_character_sheets as ICS
    import add_ride_clips
    print(f"== YENI {key}  ({os.path.basename(png)})")
    frames = load_frames(png)
    sheet_dir = os.path.join(CHAR_DIR, key, "sheets")
    os.makedirs(sheet_dir, exist_ok=True)
    counts = {}
    for sheet, _names, _loop, _speed in ICS.SHEETS:
        if sheet not in BLOCKS:
            continue
        Image.fromarray(build_sheet(frames, sheet)).save(os.path.join(sheet_dir, sheet + ".png"))
        counts[sheet] = BLOCKS[sheet][1]
        print(f"  {sheet:7s} {counts[sheet]} kare x 4 yon")
    ICS.write_frames(key, frames_name, counts)
    Image.fromarray(build_sheet(frames, "idle")[0:CELL, 0:CELL]).save(os.path.join(CHAR_DIR, portrait))
    print(f"  portre: {portrait}")
    add_ride_clips.patch(os.path.join(CHAR_DIR, frames_name))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default="")
    ap.add_argument("--only", default="")
    ap.add_argument("--dry", action="store_true")
    ## yeni karakter kipi: --yeni "<tek png>" --anahtar pembe (frames/portre adi anahtardan)
    ap.add_argument("--yeni", default="")
    ap.add_argument("--anahtar", default="")
    args = ap.parse_args()
    if args.yeni:
        if not args.anahtar:
            raise SystemExit("--yeni icin --anahtar gerekli")
        import_new_char(args.yeni, args.anahtar, f"{args.anahtar}_frames.tres", f"{args.anahtar}_portrait.png")
        return
    if not args.src:
        raise SystemExit("--src gerekli")
    only = [s for s in args.only.split(",") if s]
    for entry in sorted(os.listdir(args.src)):
        p = os.path.join(args.src, entry)
        k = match_key(entry) if os.path.isdir(p) else None
        if not k or (only and CHARS[k][0] not in only):
            continue
        pngs = [f for f in os.listdir(p) if f.lower().endswith(".png")]
        if len(pngs) != 1:
            raise SystemExit(f"{p}: tek png bekleniyordu, {pngs}")
        import_char(k, os.path.join(p, pngs[0]), args.dry)


if __name__ == "__main__":
    main()
