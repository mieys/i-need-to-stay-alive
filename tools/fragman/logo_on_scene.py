# Bir sahne videosunun ustune Potpourri bitis karti yazilarini bindirir ("A - Ortada Buyuk", madde 805).
# Sahne arkada oynar, ortasi yumusak koyulasir, logo + slogan + Wishlist + tarih yumusakca belirir.
# Kullanim: python logo_on_scene.py <sahne.mp4> <cikti.mp4> [belirme_sn=0.8] [belirme_suresi=1.2]
# Siyah dis bolge (oda disi) otomatik kirpilir: icerige sigan en buyuk 16:9 alan 1920x1080e buyutulur.
# Yazilar/boyutlar captions.json end_card'dan.
import os, subprocess, sys

from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import trailer_build as tb  # noqa: E402

W, H = tb.W, tb.H


def radial(ac, ae, rx, ry):
    """Basamaksiz yumusak eliptik koyulasma katmani."""
    small = Image.new("L", (192, 108))
    px = small.load()
    for yy in range(108):
        for xx in range(192):
            t = min(1.0, (((xx - 95.5) / (96 * rx)) ** 2 + ((yy - 53.5) / (54 * ry)) ** 2) ** 0.5)
            t = t * t * (3 - 2 * t)
            px[xx, yy] = int(ac + (ae - ac) * t)
    lay = Image.new("RGBA", (W, H), (10, 6, 3, 0))
    lay.putalpha(small.resize((W, H), Image.BICUBIC))
    return lay


def overlay_image(end):
    """Seffaf 1920x1080 katman: koyulasma + logo + yazilar."""
    img = radial(150, 30, 0.5, 0.55)
    lg0 = Image.open(tb.LOGO).convert("RGBA")
    lg = lg0.resize((lg0.width * 12, lg0.height * 12), Image.NEAREST)
    y = 330
    sh = Image.new("RGBA", lg.size, (15, 10, 6, 0))
    sh.putalpha(lg.getchannel("A").point(lambda v: int(v * 150 / 255)))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)), (W // 2 - lg.width // 2 + 6, y + 10))
    img.alpha_composite(lg, (W // 2 - lg.width // 2, y))
    if end.get("tagline"):
        b = tb.text_block(tb.parse_markup(end["tagline"], tb.DIM), tb.size_k(end.get("size0", 3)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y + lg.height + 22))
        y += b.height + 22
    y += lg.height + 90
    if end.get("line1"):
        b = tb.text_block(tb.parse_markup(end["line1"]), tb.size_k(end.get("size1", 5)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y))
        y += b.height + 30
    if end.get("line2"):
        b = tb.text_block(tb.parse_markup(end["line2"], tb.DIM), tb.size_k(end.get("size2", 4)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y))
    return img


def auto_crop(scene, margin=6):
    """Siyah dis bolgeyi atan, icerige sigan en buyuk ortali 16:9 kirpma (w, h, x, y).
    Icerik kutusu birkac karenin birlesimiyle bulunur (karakter kenara gelince oynamasin)."""
    import numpy as np
    dur = tb.video_duration(scene)
    x0, y0, x1, y1 = W, H, 0, 0
    for t in (dur * 0.1, dur * 0.5, dur * 0.9):
        raw = subprocess.run([tb.ffmpeg_exe(), "-v", "error", "-ss", f"{t:.2f}", "-i", scene, "-frames:v", "1",
                              "-f", "rawvideo", "-pix_fmt", "gray", "-"], capture_output=True).stdout
        g = np.frombuffer(raw, np.uint8).reshape(H, W)
        rows, cols = np.where(g.max(axis=1) > 25)[0], np.where(g.max(axis=0) > 25)[0]
        if len(rows) and len(cols):
            x0, y0 = min(x0, cols.min()), min(y0, rows.min())
            x1, y1 = max(x1, cols.max()), max(y1, rows.max())
    x0, y0, x1, y1 = x0 + margin, y0 + margin, x1 - margin, y1 - margin
    cw, ch = x1 - x0 + 1, y1 - y0 + 1
    if cw / ch > W / H:
        h = ch
        w = int(h * W / H)
    else:
        w = cw
        h = int(w * H / W)
    w, h = w // 2 * 2, h // 2 * 2
    x = int((x0 + x1 + 1) / 2 - w / 2)
    y = int((y0 + y1 + 1) / 2 - h / 2)
    return w, h, max(0, min(W - w, x)), max(0, min(H - h, y))


def render(scene, out, appear=0.8, fade=1.2, crop=True):
    os.makedirs(tb.WORK, exist_ok=True)
    ov = os.path.join(tb.WORK, "scene_overlay.png")
    overlay_image(tb.load_config()["end_card"]).save(ov)
    dur = tb.video_duration(scene)
    cf = ""
    if crop:
        cw, chh, cx, cy = auto_crop(scene)
        if (cw, chh) != (W, H):
            cf = f"crop={cw}:{chh}:{cx}:{cy},scale={W}:{H}:flags=lanczos,"
            print(f"Kirpma: {cw}x{chh} @ {cx},{cy} (yakinlik x{W / cw:.3f})")
    fg = (f"[1:v]format=rgba,fade=t=in:st={appear}:d={fade}:alpha=1[o];"
          f"[0:v]{cf}fps=30,setsar=1,fade=t=out:st={max(0, dur - 1.0):.3f}:d=1.0:alpha=0[b];"
          f"[b][o]overlay=0:0:shortest=1,fade=t=out:st={max(0, dur - 1.0):.3f}:d=1.0,format=yuv420p[v]")
    args = [tb.ffmpeg_exe(), "-hide_banner", "-y", "-i", scene, "-loop", "1", "-framerate", "30",
            "-t", f"{dur:.3f}", "-i", ov, "-filter_complex", fg, "-map", "[v]", "-map", "0:a?",
            "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-r", "30", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k",
            "-movflags", "+faststart", out]
    r = subprocess.run(args, capture_output=True, text=True, errors="replace")
    return r.returncode == 0, (out if r.returncode == 0 else r.stderr[-1500:])


if __name__ == "__main__":
    a = sys.argv
    ok, msg = render(a[1], a[2], float(a[3]) if len(a) > 3 else 0.8, float(a[4]) if len(a) > 4 else 1.2)
    print(("Bitti: " if ok else "Hata: ") + msg)
    sys.exit(0 if ok else 1)
