"""Regression test for the standalone HTML. Requires Playwright, Chromium and Pillow."""
import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from PIL import Image
from playwright.sync_api import sync_playwright

args = argparse.ArgumentParser(description=__doc__)
args.add_argument("html", type=Path)
args.add_argument("output", type=Path, help="directory for screenshots")
args.add_argument("--chromium", default="/usr/bin/chromium")
opts = args.parse_args()
opts.output.mkdir(parents=True, exist_ok=True)


class Document(BaseHTTPRequestHandler):
    """Only expose the packed HTML on a temporary loopback port."""
    def do_GET(self):
        if self.path != "/Postcards.html":
            return self.send_error(404)
        body = opts.html.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


with ThreadingHTTPServer(("127.0.0.1", 0), Document) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/Postcards.html"
    browser = pw.chromium.launch(executable_path=opts.chromium,
        args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 414, "height": 844}, has_touch=True, is_mobile=True)
    errors, network = [], []
    page.on("pageerror", lambda exc: errors.append(str(exc)))
    page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
    page.on("request", lambda req: network.append(req.url) if req.url.startswith("http") else None)

    def load():
        page.context.set_offline(False)
        page.goto(url, wait_until="domcontentloaded", timeout=120000)
        page.context.set_offline(True)
        page.wait_for_selector("#cover", state="detached", timeout=120000)

    def check(tag, box, color, minimum, delay=800):
        # Sample a stable UI region, ignoring the animated artwork.
        path = opts.output / f"{tag}.png"
        page.wait_for_timeout(delay)
        page.screenshot(path=str(path))
        left, top, right, bottom = box
        with Image.open(path) as shot:
            hits = sum(max(abs(a-b) for a, b in zip(shot.getpixel((x, y)), color)) < 8
                       for x in range(left, right) for y in range(top, bottom))
        print(tag, hits, flush=True)
        assert hits >= minimum, (tag, hits, errors)

    def swipe(tag, color):
        page.mouse.move(300, 390)
        page.mouse.down()
        page.mouse.move(110, 390, steps=8)
        page.mouse.up()
        check(tag, corner, color, 3000)

    def collect(tag, delay):
        # The keep button becomes active only after the reward has settled.
        check(tag, (136, 684, 278, 720), red, 3100, delay)
        page.touchscreen.tap(207, 702)
        check(tag + "-kept", tray, cream, 9000)

    load()
    mint, red, cream = (182, 221, 207), (233, 84, 64), (255, 249, 232)
    corner = (0, 120, 60, 200)
    tray = (50, 715, 360, 775)
    mark = (102, 751, 128, 778)
    teal = (39, 135, 124)
    check("gallery", corner, mint, 3000)
    swipe("locked", mint)
    page.touchscreen.tap(207, 404)
    check("open", tray, cream, 9000)
    page.mouse.click(378, 48)
    check("hint", (32, 573, 120, 662), red, 90)
    page.touchscreen.tap(76, 617)
    check("found", mark, teal, 100)
    page.touchscreen.tap(327, 746)
    check("fold", tray, mint, 13000)
    page.touchscreen.tap(200, 410)
    check("unfold", tray, cream, 9000)

    # Read the frog's newspaper, then catch the giraffe by its shirt.
    page.touchscreen.tap(196, 560)
    check("newspaper", (102, 25, 312, 70), teal, 75, 950)
    page.wait_for_timeout(2300)
    page.mouse.click(338, 426)
    collect("garden-reward", 5550)

    # Follow the skater's pearl as the camera moves to the cat and back.
    page.touchscreen.tap(275, 564)
    page.wait_for_timeout(2500)
    page.touchscreen.tap(76, 590)
    page.wait_for_timeout(1700)
    page.touchscreen.tap(266, 530)
    collect("noon-reward", 3500)

    page.touchscreen.tap(36, 48)
    check("back", (126, 709, 288, 759), red, 3500)
    load()
    check("reloaded", corner, mint, 3000)
    swipe("garden", (246, 213, 177))
    swipe("noon", (244, 196, 206))
    swipe("bakery", mint)
    page.mouse.click(207, 734)
    check("restored", mark, teal, 100)
    page.set_viewport_size({"width": 844, "height": 414})
    check("landscape", (604, 132, 657, 315), cream, 4900)
    browser.close()
    server.shutdown()
    assert not errors, errors
    assert network == [url, url], network
