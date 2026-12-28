#!/usr/bin/env python3
"""«Internet» del banco, su :80. Con Host 1.1.1.1 risponde 301, come il vero
http://1.1.1.1; con example.com 200; con il nome di un mirror ufficiale gira la richiesta a quel mirror in
HTTPS (dal proxy dell'ambiente). Così apt e pacman, dentro le VM, scaricano i pacchetti veri."""
import os, requests
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
MIRROR = {"deb.debian.org", "security.debian.org", "geo.mirror.pkgbuild.com", "fastly.mirror.pkgbuild.com", "dl.rockylinux.org"}
LOG = os.environ.get("VBOXSIM_DIR", "/tmp/claude-0/s/456370248391/scratchpad/rete") + "/web.log"
class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_HEAD(self): self.do_GET(corpo=False)
    def do_GET(self, corpo=True):
        host = self.headers.get("Host", "").split(":")[0]
        if host in ("example.com", "www.example.com"):
            b = b"<title>Example Domain</title>\n"; self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers()
            if corpo: self.wfile.write(b)
            return
        if host not in MIRROR:
            b = b"moved\n"; self.send_response(301); self.send_header("Location", "https://1.1.1.1/")
            self.send_header("Content-Length", str(len(b))); self.end_headers()
            if corpo: self.wfile.write(b)
            return
        h = {k: self.headers[k] for k in ("Range", "If-Modified-Since", "If-Range") if self.headers.get(k)}
        h["Accept-Encoding"] = "identity"
        with requests.request(self.command, "https://" + host + self.path, headers=h, stream=True, timeout=60) as r:
            self.send_response(r.status_code)
            for k in ("Content-Type", "Last-Modified", "ETag", "Content-Range", "Accept-Ranges"):
                if r.headers.get(k): self.send_header(k, r.headers[k])
            n = r.headers.get("Content-Length")
            if n: self.send_header("Content-Length", n)
            elif r.status_code == 304: self.send_header("Content-Length", "0")
            else: self.send_header("Connection", "close"); self.close_connection = True
            self.end_headers()
            if corpo:
                for c in r.iter_content(65536): self.wfile.write(c)
    def log_message(self, f, *a): open(LOG, "a").write("%s:%d %s %s\n" % (*self.client_address, self.headers.get("Host"), f % a))
ThreadingHTTPServer(("0.0.0.0", 80), H).serve_forever()
