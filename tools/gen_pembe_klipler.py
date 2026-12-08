#!/usr/bin/env python3
"""Yeni karakter (id 16, anahtar "pembe", adi henuz yok - madde 975) icin ozel SpriteFrames klipleri (2026-12-05).

Kaynak: kullanicinin onayladigi prototip pozlari (tools/proto_20261205/):
  fly_<yon>   E Super Ucus (2026-12-05 2. surum, kullanici: "dikey bir sekilde ucsun ayaktaymis gibi ancak biraz havalansin, ucarken
              elleriyle buyu salvolari hareketi spamlasin"): kaynak sayfanin itme kareleri (140-155, sirayla sol/sag avuc itisi)
              DIK, 6 sanat px havada, 8 kare = 2 itme dongusu, +-1 px salinim PISIRILMIS (uzak istemci yalniz klip ADINI gorur,
              CLAUDE.md madde 4). Itki (jet) noktalari = iki ayak, itki asagi; atis noktasi = o anki iten el (kare 1 ve 3).
  3. surum (2026-12-06, kullanici: "el hareketini surekli spamliyor ... sadece 3er 3er atis yaptigi esnada ... hedef yoksa
              yapmamali" + "ucarken egik gorunmemeli"): fly_ = TEK itis (4 kare, dongu yok, E_PUSH_FPS), salvo aninda oynar;
              flyh_<yon> = bosta suzulme (idle kareleri E_HOVER px havada, 8 karelik +-1 px salinim, 8 fps). Egik flyl_/flyr_ SILINDI.
  rform_<yon> R Kristal Isin formu: kollar acik (shrug 2. kareleri), her sey pembe rampa, beyaz gozler, havada ucusan saclar
              (yeni_karakter_r/r_form_proto.flare_hair + form_sprite); 14 px suzulme + +-2 px salinim, 12 kare / 1,2 sn.
  rin_<yon>   kalkis + yukaridan asagi beyaz cepheyle donusum (6 kare); rout_<yon> ayni karelerin TERSI (inis).
  push_<yon>  Q itme pozu (kaynak sayfa 140-155, 4 kare @10 fps; player.gd _begin_cast_root "push_").
Hucre 48x80: normal 48x48 hucre 16 px asagida (ust/alt 16 px pay) -> AnimatedSprite2D merkezli oldugundan ayak/merkez ayni kalir,
yukari suzulen govde hucreden tasmaz.
Ciktilar: assets/characters/pembe/sheets/{fly,rform,rin}.png + pembe_frames.tres'e klipler (varsa dokunmaz) + itki/gogus ofsetleri
(pembe_math.gd'deki sabitler bunlarla ayni olmali; betik sonunda yazdirir).
Kullanim (repo kokunden): python -I tools/gen_pembe_klipler.py
"""
import math
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROTO = os.path.join(ROOT, "tools", "proto_20261205")
sys.path.insert(0, os.path.join(PROTO, "yeni_karakter_e"))
sys.path.insert(0, os.path.join(PROTO, "yeni_karakter_r"))
sys.path.insert(0, os.path.join(PROTO, "yeni_karakter_q"))
sys.path.insert(0, PROTO)
import ucus_pozu as U  # noqa: E402
import r_form_proto as RF  # noqa: E402

KEY = "pembe"
CHAR_DIR = os.path.join(ROOT, "assets", "characters")
SHEET_DIR = os.path.join(CHAR_DIR, KEY, "sheets")
FRAMES = os.path.join(CHAR_DIR, f"{KEY}_frames.tres")
CW, CH, TOP = 48, 80, 16
FEET_ROW = 40 + TOP
GAME_ROWS = [("down", U.DOWN), ("left", U.LEFT), ("right", U.RIGHT), ("up", U.UP)]
E_HOVER = 6
E_PUSH_FPS = 20.0  ## pembe_math.gd E_PUSH_FPS
E_HOVER_FPS = 8.0  ## pembe_math.gd E_HOVER_FPS
R_HOVER = 14


def _opaque(im):
    return np.array(im)[:, :, 3] > 0


def fly_cells(dirn):
    """Dik itme dongusu: kaynak itme kareleri (140 + yon*4 + k) iki kez, E_HOVER px havada, 8 karelik +-1 px salinim.
    Donus: kareler, itki noktalari (iki ayak, ayak noktasina gore sanat px, bob 0), atis noktalari (kare 1 ve 3'teki iten el)."""
    src = [RF.Q.frame(140 + dirn * 4 + k) for k in range(4)]
    cells = []
    for k in range(4):
        c = Image.new("RGBA", (CW, CH))
        c.alpha_composite(src[k], (0, TOP - E_HOVER))
        cells.append(c)
    ## ayaklar: kare 0'in en alt 2 satirinin en sol / en sag opak pikseli (kaynak hucrede ayak satiri 40)
    a0 = _opaque(src[0])
    ys = np.nonzero(a0)[0]
    bottom = a0[ys.max() - 1: ys.max() + 1].any(axis=0)
    xs = np.nonzero(bottom)[0]
    foot_y = int(ys.max()) + 1 - 40 - E_HOVER
    jets = [(int(xs.min()) + 1 - 24, foot_y), (int(xs.max()) - 24, foot_y)]
    ## eller: itme karesinde (1, 3) olup bir onceki dinlenme karesinde (0, 2) olmayan pikseller (yoksa kare 0'a gore); yan
    ## bakista bakis yonunde en uzak, on/arka bakista govde ortasindan en uzak piksel = el ucu. Yan bakista kol govdeyle
    ## ortusurse yedek: kol satirlarinda (18-32) bakis yonundeki en uzak opak piksel.
    side = {U.LEFT: -1, U.RIGHT: 1}.get(dirn, 0)
    if side:
        ## yan bakista itme = kare 0'daki ondeki el (kare 3 kolu geriye savurur): kol satirlarinda bakis yonundeki en uzak piksel
        m = _opaque(src[0]).copy()
        m[:20] = False
        m[31:] = False
        yy, xx = np.nonzero(m)
        i = int(np.argmax(xx * side))
        hp = (int(xx[i]) - 24, int(yy[i]) - 40 - E_HOVER)
        return cells, jets, [hp, hp]
    hands = []
    for k, base in ((1, 0), (3, 2)):
        new = _opaque(src[k]) & ~_opaque(src[base])
        if not new.any():
            new = _opaque(src[k]) & ~_opaque(src[0])
        if not new.any():
            new = _opaque(src[k]).copy()
            new[:18] = False
            new[33:] = False
        yy, xx = np.nonzero(new)
        score = xx * side if side else np.abs(xx - 23.5)
        i = int(np.argmax(score))
        hands.append((int(xx[i]) - 24, int(yy[i]) - 40 - E_HOVER))
    return cells, jets, hands


def hover_cells(row):
    """Bosta suzulme: oyunun idle sayfasi (sheets/idle.png, 48 px, satir = GAME_ROWS sirasi) E_HOVER px havada; 8 kare, her idle
    karesi 2 kare, +-1 px salinim."""
    idle = Image.open(os.path.join(SHEET_DIR, "idle.png")).convert("RGBA")
    src = [idle.crop((k * 48, row * 48, k * 48 + 48, row * 48 + 48)) for k in range(4)]
    out = []
    for k in range(8):
        bob = int(round(math.sin(math.tau * k / 8)))
        c = Image.new("RGBA", (CW, CH))
        c.alpha_composite(src[(k // 2) % 4], (0, TOP - E_HOVER - bob))
        out.append(c)
    return out


def drop_sheet(text, sheet, prefix):
    if f'&"{prefix}_down"' in text:
        text = remove_clips(text, sheet, prefix)
    text = re.sub(r'^\[ext_resource [^\n]*id="%s_sheet"\]\r?\n' % sheet, "", text, flags=re.M)
    for ext in ("", ".import"):
        fp = os.path.join(SHEET_DIR, sheet + ".png" + ext)
        if os.path.exists(fp):
            os.remove(fp)
    return text


def form_cell(dirn, t, hover, sweep=99.0):
    fr = RF.flare_hair(RF.Q.frame(RF.FORM_FRAMES[dirn]), t, dirn)
    fr = RF.form_sprite(fr, t, sweep=sweep)
    c = Image.new("RGBA", (CW, CH))
    c.alpha_composite(fr, (0, TOP - int(hover)))
    return c


def rform_cells(dirn):
    return [form_cell(dirn, k * 0.1, R_HOVER + int(round(2 * math.sin(math.tau * k / 12)))) for k in range(12)]


def rin_cells(dirn):
    out = []
    for k in range(6):
        s = k / 5.0
        e = 1 - (1 - s) ** 2
        out.append(form_cell(dirn, k * 0.06, int(round(R_HOVER * e)), sweep=7 + 34 * s if k < 5 else 99.0))
    return out


def push_cells(dn):
    """Q itme pozu (kaynak sayfada 140-155: yon basina 4 kare, kaynak yon sirasi asagi/yukari/sol/sag = U.DOWN.. sirasi)."""
    out = []
    for k in range(4):
        c = Image.new("RGBA", (CW, CH))
        c.alpha_composite(RF.Q.frame(140 + dn * 4 + k), (0, TOP))
        out.append(c)
    return out


def save_sheet(name, rows):
    n = len(rows[0])
    sheet = Image.new("RGBA", (CW * n, CH * 4))
    for r, cells in enumerate(rows):
        for c, im in enumerate(cells):
            sheet.paste(im, (c * CW, r * CH))
    os.makedirs(SHEET_DIR, exist_ok=True)
    sheet.save(os.path.join(SHEET_DIR, name + ".png"))
    return n


def remove_clips(text, sheet, prefix):
    """prefix_<yon> kliplerini ve sheet'in AtlasTexture alt kaynaklarini siler (ext_resource kalir: ayni sayfa yolu yeniden kullanilir)."""
    n0 = len(text)
    text = re.sub(r'\[sub_resource type="AtlasTexture" id="AtlasTexture_%s_[a-z]+_\d+"\]\r?\n[^\[]*' % sheet, "", text)
    for d, _dn in GAME_ROWS:
        text, k = re.subn(r', ?\{"frames": \[[^\]]*\],"loop": (?:true|false),"name": &"%s_%s","speed": [0-9.]+\}' % (prefix, d), "", text)
        assert k == 1, (prefix, d, k)
    print(f"  -{prefix}_* klipleri silindi ({n0 - len(text)} bayt)")
    return text


def add_clips(text, sheet, ext_id, prefix, count, loop, fps, reverse=False, reuse_ext=False):
    if f'&"{prefix}_down"' in text:
        print(f"  {prefix}_*: zaten var, atlandi")
        return text
    if not reuse_ext:
        ext_lines = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))
        pos = ext_lines[-1].end()
        text = text[:pos] + f'[ext_resource type="Texture2D" path="res://assets/characters/{KEY}/sheets/{sheet}.png" id="{ext_id}"]\n' + text[pos:]
    subs, anims = [], []
    for row, (d, _dn) in enumerate(GAME_ROWS):
        refs = []
        order = list(range(count))[::-1] if reverse else range(count)
        for c in order:
            sid = f"AtlasTexture_{sheet}_{d}_{c}"
            if f'id="{sid}"' not in text and sid not in "".join(subs):
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{ext_id}")\n'
                            f'region = Rect2({c * CW}, {row * CH}, {CW}, {CH})\n')
            refs.append('{"duration": 1.0,"texture": SubResource("%s")}' % sid)
        anims.append('{"frames": [%s],"loop": %s,"name": &"%s_%s","speed": %s}' % (", ".join(refs), "true" if loop else "false", prefix, d, fps))
    if subs:
        ri = text.index("[resource]")
        text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    n_ext = len(re.findall(r"^\[ext_resource ", text, re.M))
    n_sub = len(re.findall(r"^\[sub_resource ", text, re.M))
    text = text.replace(m.group(0), f"load_steps={n_ext + n_sub + 1}", 1)
    print(f"  +4 klip {prefix}_* ({count} kare, {'ters ' if reverse else ''}{fps} fps)")
    return text


def main():
    fly_rows, jets, hands = [], {}, {}
    for d, dn in GAME_ROWS:
        cells, rel, hd = fly_cells(dn)
        fly_rows.append(cells)
        jets[d] = rel
        hands[d] = hd
    n_fly = save_sheet("fly", fly_rows)
    n_hover = save_sheet("flyh", [hover_cells(r) for r in range(len(GAME_ROWS))])
    n_rf = save_sheet("rform", [rform_cells(dn) for _d, dn in GAME_ROWS])
    n_rin = save_sheet("rin", [rin_cells(dn) for _d, dn in GAME_ROWS])
    n_push = save_sheet("push", [push_cells(dn) for _d, dn in GAME_ROWS])
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    text = remove_clips(text, "fly", "fly")  ## 2. surum: eski yatay ucus klibini (6 kare @13) degistir
    text = add_clips(text, "fly", "fly_sheet", "fly", n_fly, False, E_PUSH_FPS, reuse_ext=True)
    for pre in ("flyl", "flyr"):
        text = drop_sheet(text, pre, pre)
    if f'&"flyh_down"' in text:
        text = remove_clips(text, "flyh", "flyh")
    text = add_clips(text, "flyh", "flyh_sheet", "flyh", n_hover, True, E_HOVER_FPS, reuse_ext='id="flyh_sheet"' in text)
    text = add_clips(text, "rform", "rform_sheet", "rform", n_rf, True, 10.0)
    text = add_clips(text, "rin", "rin_sheet", "rin", n_rin, False, 17.0)
    text = add_clips(text, "rin", "rin_sheet", "rout", n_rin, False, 17.0, reverse=True, reuse_ext=True)
    text = add_clips(text, "push", "push_sheet", "push", n_push, False, 10.0)
    with open(FRAMES, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("E itki noktalari = ayaklar (ayak noktasina gore sanat px, bob 0), itki asagi; atis noktalari = iten el (kare 1, kare 3):")
    for d in jets:
        print(f'  JETS "{d}": [{", ".join("Vector2(%d, %d)" % p for p in jets[d])}],   HANDS "{d}": [{", ".join("Vector2(%d, %d)" % p for p in hands[d])}],')
    print("R gogus (isin koku) ayak noktasina gore:", {d: (RF.CHEST_DX[dn], -(R_HOVER + int(RF.CHEST))) for d, dn in GAME_ROWS})


if __name__ == "__main__":
    main()
