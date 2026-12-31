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
        if self.path != "/Midnight07.html":
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(opt.html.stat().st_size))
        self.end_headers()
        with opt.html.open("rb") as stream:
            self.wfile.write(stream.read())


with ThreadingHTTPServer(("127.0.0.1", 0), Page) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/Midnight07.html"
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
    shot("01-title")
    tap(374, 658)
    shot("02-intro")
    tap(834, 840)
    tap(909, 574, 1200)
    shot("03-paper")
    tap(822, 800)
    tap(1557, 466, 1300)
    tap(826, 791)
    tap(958, 651, 1850)
    tap(979, 661, 1200)
    shot("04-letter")
    tap(830, 848)
    tap(990, 438, 900)
    tap(72, 402, 1000)
    tap(263, 292, 1000)
    shot("05-align")
    tap(524, 283, 2200)
    shot("06-route")
    tap(822, 804, 1200)
    tap(1299, 296)
    tap(1195, 446, 1500)
    shot("07-reader")
    # Verify the web storage survived reloading the document.
    page.wait_for_timeout(2000)
    load()
    tap(373, 663, 900)
    shot("08-resume")
    tap(1269, 286)
    for x,y in [(1061,720), (1331,723), (1199,575), (1197,722)]:
        tap(x,y,450)
    page.wait_for_timeout(1500)
    tap(1445, 433, 1800)
    shot("09-passage")
    tap(1304, 473, 2950)
    shot("10-finish")
    assert requests == [url, url], requests
    assert not errors, errors
    ctx.close()
    browser.close()
