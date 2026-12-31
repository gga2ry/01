"""Browser regression. Serve just the self-contained document and turn networking off."""
import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright

arg = argparse.ArgumentParser(description=__doc__)
arg.add_argument("html", type=Path)
arg.add_argument("output", type=Path)
arg.add_argument("--desktop", action="store_true")
arg.add_argument("--chromium", default="/usr/bin/chromium")
opt = arg.parse_args()
opt.output.mkdir(parents=True, exist_ok=True)


class Page(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/Stage01.html":
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(opt.html.stat().st_size))
        self.end_headers()
        with opt.html.open("rb") as stream:
            self.wfile.write(stream.read())


with ThreadingHTTPServer(("127.0.0.1", 0), Page) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/Stage01.html"
    browser = pw.chromium.launch(executable_path=opt.chromium,
        args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
    w, h = (1066, 600) if opt.desktop else (896, 414)
    touch = not opt.desktop
    ctx = browser.new_context(viewport={"width":w, "height":h},
                               has_touch=touch, is_mobile=touch)
    page = ctx.new_page()
    errors, requests = [], []
    page.on("request", lambda r: requests.append(r.url) if r.url.startswith("http") else None)
    page.on("console", lambda m: errors.append(m.text) if m.type=="error" else None)
    page.on("pageerror", lambda e: errors.append(str(e)))

    def load():
        ctx.set_offline(False)
        page.goto(url, wait_until="domcontentloaded", timeout=120000)
        ctx.set_offline(True)
        page.wait_for_selector("#cover", state="detached", timeout=90000)
        page.wait_for_timeout(1250)

    def shot(name):
        page.wait_for_timeout(350)
        page.screenshot(path=opt.output/(name+".png"))
        print(name, errors[:2], flush=True)

    def tap(x, y, ms=600):
        scale = min(w/1664, h/936)
        point = ((w-1664*scale)/2+x*scale, (h-936*scale)/2+y*scale)
        (page.touchscreen.tap if touch else page.mouse.click)(*point)
        page.wait_for_timeout(ms)

    load()
    shot("01-room")
    tap(75, 71)
    shot("02-menu")
    tap(1588, 74)
    tap(900, 570, 1100)
    tap(86, 845)
    tap(255, 837)
    shot("03-bag")
    tap(255, 715)
    shot("04-fragment")
    tap(1588, 74)
    tap(86, 845)
    shot("05-collapsed")
    # Capture the inventory after reloading the same document.
    load()
    tap(86, 845)
    shot("06-resume")
    assert requests == [url, url], requests
    assert not errors, errors
    ctx.close()
    browser.close()
