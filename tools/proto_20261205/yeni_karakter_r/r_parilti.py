"""R (pembe form + Kristal Işın) - oyundaki GÜNDÜZ parıltısı (FxPixelGlow) ve GECE ışığı ile (2026-12-05, madde 975).
Çıktı: out/r_parilti.webp (üst: gündüz parıltılı, alt: gece) + out/r_parilti_ozet.png (parıltısız / gündüz / gece)."""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import r_form_proto as R  # noqa: E402
import gunduz_gece as GG  # noqa: E402

Q = R.Q


def frames_at(sc, t):
    full = sc.render(t)
    base = sc.render(t, fx=False)
    day = GG.day_glow(full, base, t)
    return full.convert('RGB'), day, GG.night(day, sc.lights(t))


def main():
    sc = R.Scene()
    SC = 2
    W, H = R.TW * SC, R.TH * SC
    frames = []
    n = int(R.LOOP / R.DT)
    for fi in range(n):
        t = fi * R.DT
        _, day, nig = frames_at(sc, t)
        out = Image.new('RGB', (W, 2 * H + 6), (24, 20, 26))
        out.paste(day.resize((W, H), Image.NEAREST), (0, 0))
        out.paste(nig.resize((W, H), Image.NEAREST), (0, H + 6))
        Q.label(out, 'gündüz (parıltı)', 8, 4, 32)
        Q.label(out, 'gece (ışık)', 8, H + 10, 32)
        Q.label(out, 'tuş: ' + R.key_at(t), W - 150, 4, 32)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', n)
    frames[0].save(os.path.join(R.OUT, 'r_parilti.webp'), save_all=True, append_images=frames[1:],
                   duration=int(R.DT * 1000), loop=0, lossless=True)
    ## özet: 2 an x (parıltısız / gündüz / gece), karakter çevresi yakın (3x)
    cw, ch = 170, 110
    x0, y0 = int(R.GROUND[0]) - 40, int(R.GROUND[1]) - 75
    rows = [1.32, 3.70]
    S3 = 3
    summ = Image.new('RGB', (3 * (cw * S3 + 6) - 6, 30 + len(rows) * (ch * S3 + 6) - 6), (24, 20, 26))
    for ci, name in enumerate(('parıltısız (önceki)', 'gündüz parıltısı', 'gece ışığı')):
        Q.label(summ, name, ci * (cw * S3 + 6) + 8, 2, 32)
    for ri, t in enumerate(rows):
        ims = frames_at(sc, t)
        for ci, im in enumerate(ims):
            c = im.crop((x0, y0, x0 + cw, y0 + ch)).resize((cw * S3, ch * S3), Image.NEAREST)
            summ.paste(c, (ci * (cw * S3 + 6), 30 + ri * (ch * S3 + 6)))
    summ.save(os.path.join(R.OUT, 'r_parilti_ozet.png'))
    print('tamam', R.OUT)


if __name__ == '__main__':
    main()
