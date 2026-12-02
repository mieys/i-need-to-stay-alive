# Kayitta yanlislikla kalan Windows fare imlecini her karede bulup siler (madde 780).
# Cok olcekli sablon eslestirme (imlec kayitta farkli boyutlarda: x0.7..x2) + takip; bulunan ok
# sekli genisletilmis maskeyle cv2.inpaint ile doldurulur. Sonuc onbellege yazilir (_tmp/clean_*.mp4).
import os, subprocess, threading

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TPL = os.path.join(HERE, "cursor_tpl.png")  # 30x42 gri, 1x olcekli Windows oku (kaynak 48.5 sn)
SCALES = [0.6, 0.7, 0.8, 0.9, 1.0, 1.15, 1.3, 1.5, 1.7, 1.9, 2.1]
ACCEPT = 0.84      # tam aramada imlec sayilma esigi (imlec olmayan karelerde en iyi skor <= ~0.8)
TRACK_ACCEPT = 0.72  # onceki karede bulunan imlecin yakininda (hareket bulanikligi)
W, H = 1920, 1080


TPL_LIGHT = os.path.join(HERE, "cursor_tpl_light.png")  # ayni ok, acik (kar) zeminde (kaynak 3.0 sn); koyu sablon orada ~0.72'de kaliyordu


def _templates():
    t0 = cv2.imread(TPL, cv2.IMREAD_GRAYSCALE)
    variants = [t0] + ([cv2.imread(TPL_LIGHT, cv2.IMREAD_GRAYSCALE)] if os.path.isfile(TPL_LIGHT) else [])
    out = []
    for s in SCALES:
        t = cv2.resize(t0, None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR)
        ts = [cv2.resize(v, None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR) for v in variants]
        ths = [cv2.resize(v, None, fx=s / 2, fy=s / 2, interpolation=cv2.INTER_AREA) for v in variants]
        # ok maskesi: acik govde + kenar yumusamasi; kuyruk ucu bulanik kaldigi icin
        # asagi-saga kaydirilmis kopyasiyla birlestirilir, sonra genisletilir
        pad = int(round(10 * s))
        m = np.zeros((t.shape[0] + pad, t.shape[1] + pad), np.uint8)
        body = (t > 120).astype(np.uint8) * 255
        m[:t.shape[0], :t.shape[1]] = body
        dx, dy = int(round(3 * s)), int(round(5 * s))
        m[dy:dy + t.shape[0], dx:dx + t.shape[1]] |= body
        k = max(3, int(round(5 * s)))
        m = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1)))
        out.append({"s": s, "t": ts, "th": ths, "m": m})  # maske koyu sablondan (sekil ayni)
    return out


def _match(g, ts):
    """ts: ayni boyutta sablon varyantlari -> en iyi (skor, konum)."""
    best = (0.0, (0, 0))
    for t in ts:
        if g.shape[0] < t.shape[0] or g.shape[1] < t.shape[1]:
            continue
        _, mx, _, loc = cv2.minMaxLoc(cv2.matchTemplate(g, t, cv2.TM_CCOEFF_NORMED))
        if mx > best[0]:
            best = (mx, loc)
    return best


def detect(g, tpls, prev):
    """g: gri kare. prev: (x, y, idx) ya da None. -> (x, y, idx, skor) ya da None."""
    if prev is not None:
        x0, y0, i0 = prev
        best = None
        for i in range(max(0, i0 - 1), min(len(tpls), i0 + 2)):
            ts = tpls[i]["t"]; t = ts[0]
            ax, ay = max(0, x0 - 140), max(0, y0 - 140)
            roi = g[ay:min(H, y0 + t.shape[0] + 140), ax:min(W, x0 + t.shape[1] + 140)]
            sc, (lx, ly) = _match(roi, ts)
            if best is None or sc > best[3]:
                best = (ax + lx, ay + ly, i, sc)
        if best and best[3] >= TRACK_ACCEPT:
            return best
    # kaba tam arama yarim cozunurlukte, sonra tam cozunurlukte incelt
    gh = cv2.resize(g, (W // 2, H // 2), interpolation=cv2.INTER_AREA)
    cand = None
    for i, tp in enumerate(tpls):
        sc, (lx, ly) = _match(gh, tp["th"])
        if cand is None or sc > cand[3]:
            cand = (lx * 2, ly * 2, i, sc)
    if cand is None or cand[3] < ACCEPT - 0.12:
        return None
    x0, y0, i0 = cand[0], cand[1], cand[2]
    best = None
    for i in range(max(0, i0 - 1), min(len(tpls), i0 + 2)):
        ts = tpls[i]["t"]; t = ts[0]
        ax, ay = max(0, x0 - 12), max(0, y0 - 12)
        roi = g[ay:min(H, y0 + t.shape[0] + 12), ax:min(W, x0 + t.shape[1] + 12)]
        sc, (lx, ly) = _match(roi, ts)
        if best is None or sc > best[3]:
            best = (ax + lx, ay + ly, i, sc)
    return best if best and best[3] >= ACCEPT else None


def erase(fr, x, y, tp):
    m = tp["m"]
    h, w = m.shape
    pad = 16
    ax, ay = max(0, x - pad), max(0, y - pad)
    bx, by = min(W, x + w + pad), min(H, y + h + pad)
    roi = fr[ay:by, ax:bx]
    mask = np.zeros(roi.shape[:2], np.uint8)
    mx, my = x - ax, y - ay
    mh, mw = min(h, mask.shape[0] - my), min(w, mask.shape[1] - mx)
    mask[my:my + mh, mx:mx + mw] = m[:mh, :mw]
    fr[ay:by, ax:bx] = cv2.inpaint(roi, mask, 5, cv2.INPAINT_TELEA)


def clean(src, out, ffmpeg, progress=None, proc_holder=None, log_path=None):
    """Imlecsiz kopya uretir (sesi aynen kopyalar). (ok, mesaj)."""
    tpls = _templates()
    rd = subprocess.Popen([ffmpeg, "-v", "error", "-i", src, "-f", "rawvideo", "-pix_fmt", "bgr24", "-"],
                          stdout=subprocess.PIPE, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    tmp = out + ".part.mp4"
    wr = subprocess.Popen([ffmpeg, "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}",
                           "-r", "30", "-i", "-", "-i", src, "-map", "0:v", "-map", "1:a?", "-c:a", "copy",
                           "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", tmp],
                          stdin=subprocess.PIPE, stderr=subprocess.PIPE,
                          creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    if proc_holder is not None:
        proc_holder += [rd, wr]
    err = []
    threading.Thread(target=lambda: err.extend(wr.stderr.readlines()), daemon=True).start()
    try:
        import imageio_ffmpeg  # noqa: F401  (sure tahmini icin)
    except Exception:
        pass
    total = None
    try:
        r = subprocess.run([ffmpeg, "-hide_banner", "-i", src], capture_output=True, text=True, errors="replace")
        import re
        m = re.search(r"Duration: (\d+):(\d+):([\d.]+)", r.stderr)
        total = (int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))) * 30
    except Exception:
        pass
    prev, n, found, log = None, 0, 0, []
    fsz = W * H * 3
    try:
        while True:
            buf = rd.stdout.read(fsz)
            if len(buf) < fsz:
                break
            fr = np.frombuffer(buf, np.uint8).reshape(H, W, 3).copy()
            g = cv2.cvtColor(fr, cv2.COLOR_BGR2GRAY)
            d = detect(g, tpls, prev)
            if d:
                x, y, i, sc = d
                erase(fr, x, y, tpls[i])
                prev = (x, y, i)
                found += 1
                log.append(f"{n / 30:.2f}\t{x}\t{y}\t{tpls[i]['s']}\t{sc:.2f}")
            else:
                prev = None
            wr.stdin.write(fr.tobytes())
            n += 1
            if progress and total and n % 15 == 0:
                progress(min(1.0, n / total))
        wr.stdin.close()
    except (BrokenPipeError, OSError):
        return False, "Imlec temizleme durduruldu."
    wr.wait()
    rd.wait()
    if wr.returncode != 0:
        return False, "Imlec temizleme ffmpeg hatasi:\n" + "".join(err[-15:])
    os.replace(tmp, out)
    if log_path:
        with open(log_path, "w", encoding="utf-8") as f:
            f.write("sn\tx\ty\tolcek\tskor\n" + "\n".join(log))
    return True, f"{found}/{n} karede imlec silindi"
