# Fragman editoru: yerel sunucu (yalniz 127.0.0.1). Fragman_Editoru.bat ile acilir.
import io, json, os, re, socket, sys, threading, webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import trailer_build as tb

HTML = os.path.join(tb.HERE, "editor.html")
STATE = {"running": False, "progress": 0.0, "message": "", "ok": None}
PROCS = []


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, body, ctype="application/json; charset=utf-8"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body, ensure_ascii=False).encode("utf-8")
        elif isinstance(body, str):
            body = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _body(self):
        n = int(self.headers.get("Content-Length", 0))
        return json.loads(self.rfile.read(n).decode("utf-8") or "{}")

    def _png(self, img):
        buf = io.BytesIO()
        img.save(buf, "PNG")
        self._send(200, buf.getvalue(), "image/png")

    def _file(self, path, ctype):
        try:
            size = os.path.getsize(path)
        except OSError:
            return self._send(404, {"error": "dosya yok: " + path})
        rng = self.headers.get("Range")
        start, end = 0, size - 1
        if rng:
            m = re.match(r"bytes=(\d*)-(\d*)", rng)
            if m:
                if m.group(1):
                    start = int(m.group(1))
                    if m.group(2):
                        end = min(int(m.group(2)), size - 1)
                elif m.group(2):
                    start = max(0, size - int(m.group(2)))
            self.send_response(206)
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        else:
            self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(end - start + 1))
        self.end_headers()
        try:
            with open(path, "rb") as f:
                f.seek(start)
                left = end - start + 1
                while left > 0:
                    chunk = f.read(min(1 << 20, left))
                    if not chunk:
                        break
                    self.wfile.write(chunk)
                    left -= len(chunk)
        except (ConnectionAbortedError, ConnectionResetError, BrokenPipeError):
            pass

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/":
            with open(HTML, "rb") as f:
                return self._send(200, f.read(), "text/html; charset=utf-8")
        if path == "/config":
            return self._send(200, tb.load_config())
        if path == "/video":
            cfg = tb.load_config()
            src = cfg["source"]
            if cfg.get("remove_cursor"):  # imlecsiz kopya hazirsa onizlemede de onu goster
                try:
                    cp = tb.clean_cache_path(src)
                    if os.path.isfile(cp):
                        src = cp
                except OSError:
                    pass
            return self._file(src, "video/mp4")
        if path == "/output":
            return self._file(tb.load_config()["output"], "video/mp4")
        if path == "/font.ttf":
            return self._file(os.path.join(tb.PROJ, "assets/fonts/m5x7.ttf"), "font/ttf")
        if path == "/status":
            return self._send(200, STATE)
        if path == "/info":
            src = tb.load_config()["source"]
            try:
                return self._send(200, {"duration": tb.video_duration(src)})
            except Exception as e:
                return self._send(500, {"error": str(e)})
        if path == "/filmstrip":
            return self._filmstrip()
        self._send(404, {"error": "yok"})

    def _filmstrip(self):
        """Zaman cizgisi arkasi icin 60 karelik kucuk serit (kaynak degisince yenilenir)."""
        import subprocess
        src = tb.load_config()["source"]
        os.makedirs(tb.WORK, exist_ok=True)
        try:
            st = os.stat(src)
        except OSError:
            return self._send(404, {"error": "kaynak yok"})
        key = f"{st.st_size}_{int(st.st_mtime)}"
        out = os.path.join(tb.WORK, f"filmstrip_{key}.jpg")
        if not os.path.isfile(out):
            n = 60
            dur = tb.video_duration(src)
            subprocess.run([tb.ffmpeg_exe(), "-v", "error", "-y", "-i", src, "-vf",
                            f"fps={n / dur:.5f},scale=128:72,tile={n}x1", "-frames:v", "1", "-q:v", "4", out],
                           creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        if not os.path.isfile(out):
            return self._send(500, {"error": "serit uretilemedi"})
        with open(out, "rb") as f:
            self._send(200, f.read(), "image/jpeg")

    def do_POST(self):
        path = self.path.split("?")[0]
        try:
            data = self._body()
        except Exception as e:
            return self._send(400, {"error": str(e)})
        if path == "/config":
            tb.save_config(data)
            return self._send(200, {"ok": True})
        if path == "/preview":
            blk, x, y = tb.caption_layout(data)
            fr = tb.Image.new("RGBA", (tb.W, tb.H), (0, 0, 0, 0))
            fr.alpha_composite(blk, (x, y))
            buf = io.BytesIO()
            fr.save(buf, "PNG")
            body = buf.getvalue()
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            # blok merkezi + boyutu: editor surukleme icin
            self.send_header("X-Box", f"{x + blk.width / 2:.1f},{y + blk.height / 2:.1f},{blk.width},{blk.height}")
            self.end_headers()
            self.wfile.write(body)
            return
        if path == "/preview_end":
            return self._png(tb.end_card_image(data))
        if path == "/render":
            if STATE["running"]:
                return self._send(409, {"error": "zaten olusturuluyor"})
            tb.save_config(data)
            threading.Thread(target=_render, args=(data,), daemon=True).start()
            return self._send(200, {"ok": True})
        if path == "/cancel":
            for p in PROCS:
                try:
                    p.kill()
                except Exception:
                    pass
            return self._send(200, {"ok": True})
        self._send(404, {"error": "yok"})


def _render(cfg):
    STATE.update(running=True, progress=0.0, message="Basliyor...", ok=None)
    PROCS.clear()

    def prog(f):
        STATE["progress"] = f
        STATE["message"] = f"Olusturuluyor: %{f * 100:.0f}"

    try:
        ok, msg = tb.build(cfg, progress=prog, proc_holder=PROCS)
    except Exception as e:
        ok, msg = False, f"Hata: {e}"
    STATE.update(running=False, ok=ok, message=("Bitti: " + msg) if ok else msg)


def free_port(start=8765):
    for p in range(start, start + 50):
        with socket.socket() as s:
            if s.connect_ex(("127.0.0.1", p)) != 0:
                return p
    return 0


if __name__ == "__main__":
    port = int(sys.argv[sys.argv.index("--port") + 1]) if "--port" in sys.argv else free_port()
    srv = ThreadingHTTPServer(("127.0.0.1", port), H)
    url = f"http://127.0.0.1:{port}/"
    print("Fragman editoru acik: " + url)
    print("Kapatmak icin bu pencereyi kapat.")
    if "--no-browser" not in sys.argv:
        webbrowser.open(url)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
