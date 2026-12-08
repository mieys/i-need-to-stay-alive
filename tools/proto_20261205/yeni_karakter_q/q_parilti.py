"""Q (A Pembe Cam duvar) - oyundaki GÜNDÜZ parıltısı (FxPixelGlow) ve GECE ışığı ile (2026-12-05, madde 975).
Efektsiz kare: q_duvar_proto'nun duvar / zemin ışığı / pırıltı / kırık / süre-doldu zerreleri geçici olarak boşa çevrilip çizilir;
fark = yetenek efekti (gunduz_gece.day_glow). Gece ışığı: duvar boyunca çizgi ışık (yükseklik ortasında), kırılınca kısa flaş.
Çıktı: out/q_parilti.webp (sağa + aşağı; üst gündüz, alt gece) + out/q_parilti_ozet.png (parıltısız / gündüz / gece)."""
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import q_duvar_proto as Q  # noqa: E402
import gunduz_gece as GG  # noqa: E402

PINK_LIGHT = (1.0, 0.6, 0.86)


def _noop(*a, **k):
    return None


def render_base(sc, t, **kw):
    saved = (Q.render_wall, Q.ground_glow, Q.sparkle, Q.Scene.render_shards, Q.Scene.expire_motes)
    Q.render_wall = Q.ground_glow = Q.sparkle = _noop
    Q.Scene.render_shards = Q.Scene.expire_motes = _noop
    try:
        return sc.render(t, **kw)
    finally:
        Q.render_wall, Q.ground_glow, Q.sparkle, Q.Scene.render_shards, Q.Scene.expire_motes = saved


def lights(sc, t, wall_alpha=1.0):
    px, py = sc.cpos
    out = [GG.player_light(px, py)]
    if t >= Q.T0 and t < Q.T_BREAK:
        e = Q.ease_out((t - Q.T0) / Q.T_TRAVEL)
        dist = Q.D0 + (Q.D1 - Q.D0) * e
        hl = Q.HL0 + (Q.HL1 - Q.HL0) * e
        h = Q.H0 + (Q.H1 - Q.H0) * e
        zb = Q.ZB0 * (1 - e)
        cx, cy = px + sc.d[0] * dist, py + sc.d[1] * dist - zb - h * 0.5
        n = sc.n
        hit = any(0 <= t - th < 0.1 for th in Q.HITS)
        ## e 0,9 + tavan 0,5: genel 0,4 tavanında gece mavisi duvarı leylağa çeviriyordu (pembe kimliği kayboluyordu)
        out.append(GG.fx_light('s', (cx - n[0] * hl, cy - n[1] * hl, cx + n[0] * hl, cy + n[1] * hl), PINK_LIGHT, 40.0,
                               (1.05 if hit else 0.9) * wall_alpha, cap=0.5))
    if Q.T_BREAK <= t < Q.T_BREAK + 0.5:  ## kırılma flaşı (katalogda "d": doğrusal söner)
        k = 1 - (t - Q.T_BREAK) / 0.5
        wx, wy = sc.wall_final
        out.append(GG.fx_light('p', (wx, wy - 14), PINK_LIGHT, 60.0, 0.9 * k))
    return out


def frames_at(sc, t, **kw):
    full = sc.render(t, **kw)
    base = render_base(sc, t, **kw)
    day = GG.day_glow(full, base, t)
    return full.convert('RGB'), day, GG.night(day, lights(sc, t, kw.get('wall_alpha', 1.0)))


def main():
    scs = [Q.Scene(Q.RIGHT, 'A'), Q.Scene(Q.DOWN, 'A')]
    SC = 2
    W, H = Q.TW * SC, Q.TH * SC
    frames = []
    n = int(Q.LOOP / Q.DT)
    for fi in range(n):
        t = fi * Q.DT
        out = Image.new('RGB', (2 * W + 6, 2 * H + 6), (24, 20, 26))
        for ci, sc in enumerate(scs):
            _, day, nig = frames_at(sc, t)
            out.paste(day.resize((W, H), Image.NEAREST), (ci * (W + 6), 0))
            out.paste(nig.resize((W, H), Image.NEAREST), (ci * (W + 6), H + 6))
        Q.label(out, 'gündüz (parıltı)', 8, 4, 32)
        Q.label(out, 'gece (ışık)', 8, H + 10, 32)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', n)
    frames[0].save(os.path.join(Q.OUT, 'q_parilti.webp'), save_all=True, append_images=frames[1:],
                   duration=int(Q.DT * 1000), loop=0, lossless=True)
    ## özet: sağa bakarken 2 an (oturmuş duvar + vuruş) x (parıltısız / gündüz / gece)
    sc = scs[0]
    S3 = 3
    cw, ch = 150, 110
    x0, y0 = 10, 20
    rows = [1.0, 2.36]
    summ = Image.new('RGB', (3 * (cw * S3 + 6) - 6, 30 + len(rows) * (ch * S3 + 6) - 6), (24, 20, 26))
    for ci, name in enumerate(('parıltısız (önceki)', 'gündüz parıltısı', 'gece ışığı')):
        Q.label(summ, name, ci * (cw * S3 + 6) + 8, 2, 32)
    for ri, t in enumerate(rows):
        for ci, im in enumerate(frames_at(sc, t)):
            c = im.crop((x0, y0, x0 + cw, y0 + ch)).resize((cw * S3, ch * S3), Image.NEAREST)
            summ.paste(c, (ci * (cw * S3 + 6), 30 + ri * (ch * S3 + 6)))
    summ.save(os.path.join(Q.OUT, 'q_parilti_ozet.png'))
    print('tamam', Q.OUT)


if __name__ == '__main__':
    main()
