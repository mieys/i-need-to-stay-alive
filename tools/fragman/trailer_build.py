# Potpourri fragmani: piksel fontlu yazi katmanlari + ffmpeg montaji.
# Yazilar / zamanlar captions.json'da. Elle duzenlemek yerine editoru kullan: Fragman_Editoru.bat
# Komut satiri: python trailer_build.py [captions.json]
import json, os, re, subprocess, sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
PROJ = os.path.dirname(os.path.dirname(HERE))
CONFIG = os.path.join(HERE, "captions.json")
WORK = os.path.join(HERE, "_tmp")

FONT = ImageFont.truetype(os.path.join(PROJ, "assets/fonts/m5x7.ttf"), 16)  # 16 px = 1 font pikseli 1 px
LOGO = os.path.join(PROJ, "assets/ui/ana_menu/logo_potpourri.png")
W, H = 1920, 1080
# hud_theme.gd paleti
TEXT = (0xF3, 0xE6, 0xCC, 255)
ACCENT = (0xF0, 0xC0, 0x70, 255)
DIM = (0xC4, 0xB0, 0x90, 255)
FAINT = (0x8A, 0x7B, 0x65, 255)  # DIM'in siyah zemine %70'i: bitis kartinda logo alti solgun satir
OUTLINE = (0x20, 0x15, 0x0D, 255)
SCALE = {"kucuk": 4, "orta": 5, "buyuk": 10}
CAP_FADE = 0.35


def ffmpeg_exe():
    try:
        import imageio_ffmpeg
        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        return "ffmpeg"


def load_config(path=CONFIG):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save_config(cfg, path=CONFIG):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(cfg, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)


def video_duration(src):
    r = subprocess.run([ffmpeg_exe(), "-hide_banner", "-i", src], capture_output=True, text=True, errors="replace")
    m = re.search(r"Duration: (\d+):(\d+):([\d.]+)", r.stderr)
    if not m:
        raise RuntimeError("Video okunamadi: " + src)
    return int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))


def parse_markup(text, base=TEXT):
    """'Wishlist *on Steam* now' -> yildizlar arasi altin renk."""
    segs = []
    for i, part in enumerate(text.split("*")):
        if part:
            segs.append((part, ACCENT if i % 2 else base))
    return segs or [(" ", base)]


def _seg_width(segs):
    return sum(FONT.getlength(t) for t, _ in segs)


def _greedy(words, maxw):
    lines, cur = [], []
    for w in words:
        trial = cur + [w]
        if cur and FONT.getlength(" ".join("".join(ch for ch, _ in x) for x in trial)) > maxw:
            lines.append(cur)
            cur = [w]
        else:
            cur = trial
    if cur:
        lines.append(cur)
    return lines


def _wrap(segs, maxw):
    """Dengeli satirlar; renk karakter bazinda tasinir. Elle satir kirmak icin metinde '/' kullan."""
    out = []
    chars = [(ch, c) for t, c in segs for ch in t]
    # '/' ile elle satir kirma
    paras, cur = [], []
    for ch, c in chars:
        if ch == "/":
            paras.append(cur)
            cur = []
        else:
            cur.append((ch, c))
    paras.append(cur)
    for para in paras:
        words, w = [], []
        for ch, c in para:
            if ch == " ":
                if w:
                    words.append(w)
                w = []
            else:
                w.append((ch, c))
        if w:
            words.append(w)
        if not words:
            continue
        lines = _greedy(words, maxw)
        if len(lines) > 1:  # son satirda tek kelime kalmasin
            n = len(lines)
            tw = FONT.getlength(" ".join("".join(ch for ch, _ in x) for x in words)) / n
            while True:
                cand = _greedy(words, tw)
                if len(cand) <= n:
                    lines = cand
                    break
                tw += 4
        for ln in lines:
            flat = []
            for j, wd in enumerate(ln):
                flat += wd
                if j < len(ln) - 1:
                    flat.append((" ", wd[-1][1]))
            s2 = []
            for ch, c in flat:
                if s2 and s2[-1][1] == c:
                    s2[-1] = (s2[-1][0] + ch, c)
                else:
                    s2.append((ch, c))
            out.append(s2)
    return out or [[(" ", TEXT)]]


def text_block(segs, k, maxw_px=1500):
    """Taban cozunurlukte (1 font px = 1 px) dis hatli yazi, sonra k kat en-yakin buyutme."""
    lines = _wrap(segs, maxw_px / k)
    lh, pad = 11, 2
    bw = int(max(_seg_width(l) for l in lines)) + pad * 2 + 1
    bh = lh * len(lines) + pad * 2
    txt = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    d = ImageDraw.Draw(txt)
    d.fontmode = "1"
    for i, ln in enumerate(lines):
        x = int(round(pad + (bw - pad * 2 - _seg_width(ln)) / 2))
        for t, c in ln:
            d.text((x, pad + i * lh - 4), t, font=FONT, fill=c)
            x += int(round(FONT.getlength(t)))
    alpha = txt.getchannel("A")
    base = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    sil = Image.new("RGBA", (bw, bh), OUTLINE)
    for dx, dy in [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (1, 2), (2, 2), (0, 2)]:
        base.paste(sil, (dx, dy), alpha)
    base.alpha_composite(txt)
    return base.resize((bw * k, bh * k), Image.NEAREST)


def size_k(size, default=5):
    """Boyut: sayi = 1 font pikselinin ekran pikseli (tam sayi; piksel font bulaniklasmasin), eski adlar da gecerli."""
    if isinstance(size, str) and size in SCALE:
        return SCALE[size]
    try:
        return max(1, min(20, int(round(float(size)))))
    except (TypeError, ValueError):
        return default


def caption_layout(cap):
    """cap: {text, size, pos, x?, y?} -> (blok, sol, ust). pos 'serbest' ise x/y = blok merkezi (1920x1080)."""
    blk = text_block(parse_markup(cap.get("text", "")), size_k(cap.get("size", 5)), maxw_px=1800 if size_k(cap.get("size", 5)) > 10 else 1500)
    pos = cap.get("pos", "alt")
    if pos == "serbest" and "x" in cap and "y" in cap:
        x = int(round(float(cap["x"]) - blk.width / 2))
        y = int(round(float(cap["y"]) - blk.height / 2))
    else:
        x = W // 2 - blk.width // 2
        if pos == "orta":
            y = H // 2 - blk.height // 2
        elif pos == "ust":
            y = 60
        else:
            y = 1015 - blk.height
    x = max(0, min(W - blk.width, x)) if blk.width <= W else 0
    y = max(0, min(H - blk.height, y)) if blk.height <= H else 0
    return blk, x, y


def caption_frame(cap):
    """cap -> 1920x1080 seffaf kare."""
    blk, x, y = caption_layout(cap)
    fr = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fr.alpha_composite(blk, (x, y))
    return fr


def end_card_image(end):
    logo = Image.open(LOGO).convert("RGBA")
    logo = logo.resize((logo.width * 12, logo.height * 12), Image.NEAREST)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    y = 340
    img.alpha_composite(logo, (W // 2 - logo.width // 2, y))
    if end.get("tagline"):  # logonun hemen alti: kucuk + solgun
        b = text_block(parse_markup(end["tagline"], FAINT), size_k(end.get("size0", 3)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y + logo.height + 22))
        y += b.height + 22
    y += logo.height + 90
    if end.get("line1"):
        b = text_block(parse_markup(end["line1"]), size_k(end.get("size1", 5)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y))
        y += b.height + 30
    if end.get("line2"):
        b = text_block(parse_markup(end["line2"], DIM), size_k(end.get("size2", 4)))
        img.alpha_composite(b, (W // 2 - b.width // 2, y))
    return img.convert("RGB")


def keep_ranges(cuts, dur):
    """Kesilen araliklarin tumleyeni: [(a, b)] kaynak zamaninda kalan parcalar."""
    cs = sorted((max(0.0, float(c["start"])), min(dur, float(c["end"]))) for c in cuts or [])
    merged = []
    for a, b in cs:
        if b - a < 0.05:
            continue
        if merged and a <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], b))
        else:
            merged.append((a, b))
    keeps, t = [], 0.0
    for a, b in merged:
        if a - t > 0.05:
            keeps.append((t, a))
        t = max(t, b)
    if dur - t > 0.05:
        keeps.append((t, dur))
    return keeps


def map_time(t, keeps):
    """Kaynak zamani -> cikti zamani (kesilen yerler buzulur)."""
    acc = 0.0
    for a, b in keeps:
        if t <= a:
            return acc
        if t <= b:
            return acc + (t - a)
        acc += b - a
    return acc


def zoom_rect(z):
    """{cx, cy, z} -> (w, h, x, y) kaynak pikselinde, kareden tasmaz, cift sayi."""
    k = max(1.0, min(4.0, float(z.get("z", 1.5))))
    w = int(round(W / k / 2)) * 2
    h = int(round(H / k / 2)) * 2
    x = int(round(float(z.get("cx", W / 2)) - w / 2))
    y = int(round(float(z.get("cy", H / 2)) - h / 2))
    return w, h, max(0, min(W - w, x)), max(0, min(H - h, y))


CLEAN_VERSION = 3  # cursor_clean.py davranisi degisirse artir (onbellek yenilensin)


def clean_cache_path(src):
    st = os.stat(src)
    return os.path.join(WORK, f"clean_v{CLEAN_VERSION}_{st.st_size}_{int(st.st_mtime)}.mp4")


def ensure_clean(src, progress=None, proc_holder=None):
    """Imlecsiz kaynak kopyasi (onbellekte varsa onu kullanir). (ok, yol|mesaj)."""
    os.makedirs(WORK, exist_ok=True)
    out = clean_cache_path(src)
    if os.path.isfile(out):
        return True, out
    import cursor_clean
    ok, msg = cursor_clean.clean(src, out, ffmpeg_exe(), progress, proc_holder,
                                 log_path=out[:-4] + "_log.tsv")
    return (True, out) if ok else (False, msg)


def build(cfg, progress=None, proc_holder=None):
    """Videoyu uretir. progress(0..1) cagrilir. (ok, mesaj) dondurur."""
    src, out = cfg["source"], cfg["output"]
    if not os.path.isfile(src):
        return False, "Kaynak video bulunamadi: " + src
    os.makedirs(WORK, exist_ok=True)
    if cfg.get("remove_cursor"):
        cached = os.path.isfile(clean_cache_path(src))
        outer = progress
        ok, res = ensure_clean(src, (lambda f: outer(f * 0.5)) if outer and not cached else None, proc_holder)
        if not ok:
            return False, res
        src = res
        if outer and not cached:
            progress = lambda f: outer(0.5 + f * 0.5)
    dur = video_duration(src)
    end = cfg.get("end_card", {})
    end_on = end.get("enabled", True)
    end_dur = float(end.get("duration", 4.5)) if end_on else 0.0
    fin, fout = float(cfg.get("fade_in", 0.8)), float(cfg.get("fade_out", 1.2))

    # Kesme: kalan parcalar; yakinlastirma sinirlarinda parcalar bolunur
    keeps = keep_ranges(cfg.get("cuts", []), dur)
    if not keeps:
        return False, "Videonun tamami kesilmis."
    zooms = [z for z in cfg.get("zooms", []) if float(z["end"]) - float(z["start"]) >= 0.1]
    parts = []
    for a, b in keeps:
        marks = sorted({a, b} | {float(t) for z in zooms for t in (z["start"], z["end"]) if a < float(t) < b})
        for p0, p1 in zip(marks, marks[1:]):
            if p1 - p0 < 0.02:
                continue
            mid = (p0 + p1) / 2
            zon = next((z for z in zooms if float(z["start"]) <= mid <= float(z["end"])), None)
            parts.append((p0, p1, zon))
    odur = sum(b - a for a, b in keeps)  # cikti suresi (bitis karti haric)

    caps = []
    for i, c in enumerate(sorted(cfg.get("captions", []), key=lambda c: c["start"])):
        s = map_time(max(0.0, float(c["start"])), keeps)
        e = map_time(min(dur, float(c["end"])), keeps)
        if e - s < 0.2 or not c.get("text", "").strip():
            continue
        p = os.path.join(WORK, f"cap_{i:02d}.png")
        caption_frame(c).save(p)
        caps.append((p, s, e))

    args = [ffmpeg_exe(), "-hide_banner", "-y", "-nostats", "-progress", "pipe:1", "-i", src]
    for p, s, e in caps:
        args += ["-loop", "1", "-framerate", "30", "-t", f"{e - s:.3f}", "-i", p]
    n = len(parts)
    fg = [f"[0:v]fps=30,setsar=1,split={n}" + "".join(f"[s{i}]" for i in range(n)),
          f"[0:a]aresample=48000,asplit={n}" + "".join(f"[sa{i}]" for i in range(n))]
    for i, (a, b, zon) in enumerate(parts):
        crop = ""
        if zon:
            w, h, x, y = zoom_rect(zon)
            crop = f",crop={w}:{h}:{x}:{y},scale={W}:{H}:flags=lanczos,setsar=1"
        fg.append(f"[s{i}]trim=start={a:.3f}:end={b:.3f},setpts=PTS-STARTPTS{crop}[p{i}]")
        fg.append(f"[sa{i}]atrim=start={a:.3f}:end={b:.3f},asetpts=PTS-STARTPTS[pa{i}]")
    fg.append("".join(f"[p{i}][pa{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[vc][ac]")
    fg.append(f"[vc]fade=t=in:st=0:d={fin},fade=t=out:st={max(0, odur - fout):.3f}:d={fout}[v0]")
    dur = odur  # bundan sonrasi cikti zamaninda
    last = "v0"
    for i, (p, s, e) in enumerate(caps):
        d = e - s
        f = min(CAP_FADE, d / 3)
        fg.append(f"[{i + 1}:v]format=rgba,fade=t=in:st=0:d={f:.3f}:alpha=1,fade=t=out:st={d - f:.3f}:d={f:.3f}:alpha=1,setpts=PTS-STARTPTS+{s:.3f}/TB[c{i}]")
        fg.append(f"[{last}][c{i}]overlay=0:0:eof_action=pass:enable='between(t,{s:.3f},{e:.3f})'[v{i + 1}]")
        last = f"v{i + 1}"
    fg.append(f"[{last}]format=yuv420p[vm]")
    fg.append(f"[ac]afade=t=in:st=0:d=0.5,afade=t=out:st={max(0, dur - 3):.3f}:d=3[am]")
    if end_on:
        ep = os.path.join(WORK, "end_card.png")
        end_card_image(end).save(ep)
        args += ["-loop", "1", "-framerate", "30", "-t", f"{end_dur}", "-i", ep]
        ei = len(caps) + 1
        fg.append(f"[{ei}:v]fps=30,format=yuv420p,setsar=1,fade=t=in:st=0:d=0.7,fade=t=out:st={end_dur - 0.7:.3f}:d=0.7[ve]")
        fg.append(f"anullsrc=r=48000:cl=stereo,atrim=duration={end_dur}[ae]")
        fg.append("[vm][am][ve][ae]concat=n=2:v=1:a=1[vout][aout]")
    else:
        fg.append("[vm]null[vout];[am]anull[aout]")
    gp = os.path.join(WORK, "graph.txt")
    with open(gp, "w", encoding="utf-8") as f:
        f.write(";\n".join(fg))
    args += ["-filter_complex_script", gp, "-map", "[vout]", "-map", "[aout]",
             "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-r", "30",
             "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out]
    total = dur + end_dur
    p = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace",
                         creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    if proc_holder is not None:
        proc_holder.append(p)
    import threading
    err = []
    threading.Thread(target=lambda: err.extend(p.stderr.readlines()), daemon=True).start()
    for line in p.stdout:
        if line.startswith("out_time_ms=") and progress:
            try:
                progress(min(1.0, int(line.split("=")[1]) / 1e6 / total))
            except ValueError:
                pass
    p.wait()
    if p.returncode != 0:
        return False, "ffmpeg hatasi:\n" + "".join(err[-25:])
    if progress:
        progress(1.0)
    return True, out


if __name__ == "__main__":
    cfg = load_config(sys.argv[1] if len(sys.argv) > 1 else CONFIG)
    ok, msg = build(cfg, progress=lambda f: print(f"\r%{f * 100:5.1f}", end="", flush=True))
    print()
    print("Bitti: " + msg if ok else msg)
    sys.exit(0 if ok else 1)
