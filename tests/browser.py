"""Browser regression. Serve just the self-contained document and turn networking off."""
import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright
from PIL import Image, ImageChops, ImageStat

arg = argparse.ArgumentParser(description=__doc__)
arg.add_argument("html", type=Path)
arg.add_argument("output", type=Path)
arg.add_argument("--desktop", action="store_true")
arg.add_argument("--linked", action="store_true")
arg.add_argument("--chromium", default="/usr/bin/chromium")
opt = arg.parse_args()
opt.output.mkdir(parents=True, exist_ok=True)


class Page(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/Stages.html":
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(opt.html.stat().st_size))
        self.end_headers()
        with opt.html.open("rb") as stream:
            self.wfile.write(stream.read())


with ThreadingHTTPServer(("127.0.0.1", 0), Page) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/Stages.html"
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
        # Godot clamps the physics delta. On software WebGL a wall-clock
        # timeout can expire before the tween has seen enough frames.
        page.evaluate("""ms => new Promise(resolve => {
            const start = performance.now();
            let frames = 0;
            function next(now) {
                if (++frames >= Math.ceil(ms / 120) && now - start >= ms) resolve();
                else requestAnimationFrame(next);
            }
            requestAnimationFrame(next);
        })""", ms)

    def hover(x, y, name, custom):
        page.mouse.move(*point(x, y))
        shot(name)
        hidden = page.locator("canvas").evaluate("c => getComputedStyle(c).cursor === 'none'")
        assert hidden == custom, (name, "native cursor hidden", hidden)

    load()
    shot("00-stages")
    if opt.linked:
        tap(817,845,1200)
        if opt.desktop:
            hover(1550,104,"hover-inspect",True)
            hover(1567,842,"hover-travel",True)
        tap(1567,842,1050)
        if opt.desktop:
            hover(719,509,"hover-cup",False)
            tap(719,509)
            hover(162,680,"hover-take",True)
        tap(162,680,1050)
        shot("pair-01-change")
        tap(1567,842,1250)
        tap(86,845)
        tap(249,840)
        if opt.desktop:
            hover(626,387,"hover-coin",False)
            hover(910,805,"hover-coin-floor",False)
        tap(626,387,1400)
        if opt.desktop:
            hover(345,386,"hover-hand",True)
        tap(280,403)
        tap(934,403)
        shot("pair-02-wash")
        tap(1256,551,2750)
        tap(1567,842,1000)
        tap(965,477,1050)
        tap(86,845)
        tap(407,840)
        tap(755,182,1050)
        tap(86,845)
        tap(249,840)
        tap(755,182,1600)
        shot("pair-03-mirror")
        tap(1588,74)
        for y in (430,107,269):
            tap(1235,y)
        tap(874,579,1000)
        tap(86,845)
        tap(249,840)
        tap(1420,536,1750)
        shot("pair-04-ticket")
        load()
        tap(820,847,1100)
        shot("pair-05-resume")
        tap(830,437,2200)
        shot("pair-06-theatre")
        # Catch misrouted taps even if the engine reported no script errors.
        def frame(name):
            return Image.open(opt.output/("pair-"+name+".png")).convert("RGB")
        ticket, resumed = frame("04-ticket"), frame("05-resume")
        assert max(ImageStat.Stat(ImageChops.difference(ticket,resumed)).mean) < 4, "Interlude did not resume"
        def sample(img,x,y):
            x,y=point(x,y)
            return ImageStat.Stat(img.crop((x-4,y-4,x+4,y+4))).mean
        # The star stubs on the ticket are red. The curtain is vermilion.
        r,g,b = sample(ticket,1318,275)
        assert r>g*1.6 and r>b*1.6, "No theatre ticket"
        r,g,b = sample(frame("06-theatre"),352,250)
        assert r>g*2 and r>b*2, "No theatre curtain"
        assert requests == [url, url], requests
        assert not errors, errors
        ctx.close()
        browser.close()
        raise SystemExit(0)
    tap(1437,80,1100)
    shot("01-room")
    tap(75, 71)
    shot("02-menu")
    tap(1588, 74)
    tap(900, 570, 1100)
    tap(86, 845)
    tap(255, 837)
    shot("03-bag")
    tap(86, 845)
    tap(255, 715)
    shot("04-fragment")
    tap(1588, 74)
    tap(86, 845)
    shot("05-collapsed")
    # Capture the inventory after reloading the same document.
    load()
    tap(1437,80,1100)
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
        tap(878, 664, 1850)
        tap(975, 656, 1350)
        shot("10-letter")
        tap(1588, 74)
        tap(86, 845)
        tap(587, 837)
        tap(86, 845)
        tap(587, 715)
        shot("10-letter-reopened")
        tap(1588, 74)
        tap(255, 837)
        tap(86, 845)
        tap(421, 837, 950)
        shot("10a-joined")
        tap(1588, 74)
        tap(991, 438)
        shot("10b-lamp")
        tap(524, 402)
        tap(240, 206, 850)
        shot("10c-window")
        tap(524, 283, 2100)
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
        # Check the paper itself, then that the validator consumed the
        # ticket and dismissed the inventory, even when no errors were emitted.
        for name in ("10-letter", "10-letter-reopened", "10a-joined"):
            frame = Image.open(opt.output/(name+".png")).convert("RGB")
            x,y=point(832,468)
            r,g,b=ImageStat.Stat(frame.crop((x-30,y-20,x+30,y+20))).mean
            assert r>175 and g>135 and r>b, (name, "missing letter or ticket")
        fed=Image.open(opt.output/"12-ticket-fed.png").convert("RGB")
        left,top=point(30,780)
        right,bottom=point(149,903)
        assert ImageStat.Stat(fed.crop((left,top,right,bottom))).extrema[1][1]<165, "Bag still visible after validation"
    assert requests == [url, url], requests
    assert not errors, errors
    ctx.close()
    browser.close()
