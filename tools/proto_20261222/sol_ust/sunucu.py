import base64, functools, http.server, os, re
D = os.path.dirname(os.path.abspath(__file__))

class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *a):
        pass

    def do_POST(self):
        ad = re.sub(r"[^A-Za-z0-9_]", "", self.path)
        veri = self.rfile.read(int(self.headers["Content-Length"])).decode()
        with open(os.path.join(D, "out", "kare_" + ad + ".png"), "wb") as f:
            f.write(base64.b64decode(veri.split(",", 1)[1]))
        self.send_response(204)
        self.end_headers()

http.server.ThreadingHTTPServer(("127.0.0.1", 8811), functools.partial(H, directory=os.path.join(D, "sayfa"))).serve_forever()
