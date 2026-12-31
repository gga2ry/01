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

    def point(x, y):
        scale = min(w/1664, h/936)
        return (w-1664*scale)/2+x*scale, (h-936*scale)/2+y*scale

    def tap(x, y, ms=600):
        (page.touchscreen.tap if touch else page.mouse.click)(*point(x, y))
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
    tap(86, 845)
    tap(824, 140)
    tap(662, 594)  # 0 wraps to 9
    tap(998, 475)
    shot("07-dials-901")
    if opt.desktop:
        page.mouse.move(*point(830, 535))
        page.mouse.wheel(0, -120)
        shot("08-wheel-911")
        page.mouse.wheel(0, 120)
        shot("09-wheel-901")
    if touch:
        # Continue from the saved fragment. Use each staged item itself.
        tap(1588, 74)
        tap(1575, 483, 1200)
        tap(1555, 830, 1000)
        tap(86, 845)
        tap(255, 837)
        shot("10-key-ready")
        tap(860, 684, 1400)
        tap(975, 656, 1100)
        shot("10-letter")
        tap(1588, 74)
        tap(86, 845)
        tap(587, 837)
        tap(587, 715)
        shot("10-letter-reopened")
        tap(1588, 74)
        tap(255, 837)
        tap(421, 837, 950)
        shot("10a-joined")
        tap(1588, 74)
        tap(991, 438)
        shot("10b-lamp")
        tap(524, 402)
        tap(240, 206, 850)
        shot("10c-window")
        tap(524, 283, 1850)
        shot("10d-revealed")
        tap(1588, 74, 820)
        shot("10e-room")
        tap(1280, 300)
        shot("10f-validator")
        tap(86, 845)
        tap(255, 837)
        shot("11-ticket-ready")
        tap(830, 503, 1200)
        shot("12-ticket-fed")
    assert requests == [url, url], requests
    assert not errors, errors
    ctx.close()
    browser.close()
