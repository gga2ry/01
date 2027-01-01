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
route = arg.add_mutually_exclusive_group()
route.add_argument("--rooms", action="store_true")
route.add_argument("--sewing", action="store_true")
route.add_argument("--cinema", action="store_true")
route.add_argument("--shorts", action="store_true")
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
    if opt.shorts:
        tap(232,270,1200)
        tap(508,153,1050)
        shot("tower")
        tap(434,348,420)
        tap(1230,348,420)
        tap(832,640,2100)
        shot("bird")
        tap(76,73,1000)
        shot("one-print")

        def colored(x,y):
            pic=Image.open(opt.output/"one-print.png").convert("RGB")
            frame=pic.crop((*point(x-100,y-100),*point(x+100,y+100)))
            return ImageStat.Stat(frame.convert("HSV").getchannel("S")).mean[0]

        assert colored(520,556)>colored(832,556)+45, "Bell short should be in color"
        tap(832,556,950)
        tap(474,634,1100)
        shot("find-boat")
        tap(550,255,640)
        shot("sailor")
        assert requests==[url], requests
        assert not errors,errors
        ctx.close()
        browser.close()
        raise SystemExit(0)
    if opt.cinema:
        # The three street portraits stamp the magazine in any order.
        tap(232,270,1200)
        tap(112,681)
        shot("cinema-01-magazine")
        for x,y in ((200,279),(657,841),(933,869)):
            tap(1588,74)
            tap(x,y)
        shot("cinema-02-coupon")

        def select_first():
            tap(86,845)
            tap(249,840)

        # Take the coupon, exchange it at the cart and bring the popcorn
        # to the bulb at the window. The bulb fits the projector socket.
        tap(832,700,1150)
        select_first()
        tap(1465,306,1500)
        shot("cinema-02a-kettle")
        for x in (458,458,617,617,458):
            tap(x,523,2050)
        tap(1016,442,1150)
        select_first()
        tap(921,560,1900)
        shot("cinema-03-window")
        tap(1588,74)
        tap(1261,215)
        select_first()
        tap(744,400,1150)
        tap(1588,74)

        # Turn the three brass rings and mount the recovered crank.
        tap(419,616)
        for x in (821,821,821,975,1075):
            tap(x,464)
        tap(1075,464,2150)
        shot("cinema-04-crank")
        tap(821,464,1150)
        select_first()
        tap(1261,215,1600)
        tap(1076,371,4600)
        shot("cinema-05-night")
        tap(819,137)
        shot("cinema-06-strip")
        # Restore three inks through different activities in the square.
        tap(531,824)
        tap(768,164)
        shot("cinema-06a-beacon")
        for bit in (0,1,1,0,1):
            tap(524+617*bit,825,1200 if bit else 500)
        tap(1030,870)
        tap(829,828)
        tap(726,504)
        shot("cinema-06b-carafes")
        for i in (0,1,1,2,2,0,1,2,0,1,1,2,2,0):
            tap(416+411*i,568,1300 if i==0 else 950)
        tap(1030,870,950)
        tap(1107,820)
        for x,y in ((419,685),(665,685),(944,383),(549,575),(665,685),(1231,378),
                    (549,575),(419,685),(1063,611)):
            tap(x,y,1100 if x>800 else 500)
        shot("cinema-06c-painter")
        tap(1030,870)
        shot("cinema-06d-footlights")
        for x in (338,844,1089):
            tap(x,804,3400 if x==1089 else 650)
        shot("cinema-06e-production")

        def task(index):
            tap(324+254*index,464,850)

        # Follow the boater from the café to the seat on the ticket.
        tap(832,718)
        task(0)
        tap(930,305,2100)
        tap(1310,685,900)
        tap(370,236,3900)
        tap(1310,710,2200)
        tap(1588,74)
        tap(1581,76)
        task(1)
        tap(370,236,1100)
        tap(928,305,3800)
        task(2)
        tap(370,762,900)
        tap(1070,555,2450)
        task(3)
        tap(1300,540,2200)
        tap(800,500,900)
        shot("cinema-06f-ticket")
        tap(800,500)
        task(4)
        tap(1005,600,950)
        tap(832,465,1050)

        # Return from the slate to the map and enter each illustrated night scene.
        def night_scene(x,y):
            tap(1588,74)
            tap(x,y,850)

        night_scene(197,546)
        for x in (382,682,982,1282):
            tap(x,783,2450 if x==1282 else 650)
        night_scene(453,799)
        for x in (992,352,1312):
            tap(x,534,2100 if x==1312 else 950)
        night_scene(1382,510)
        for lens,x,y in ((620,536,283),(832,1083,370),(1044,810,571)):
            tap(lens,790)
            tap(x,y,2150 if lens==1044 else 950)
        night_scene(1128,537)
        for _ in range(3):
            tap(832,790,1050)
        shot("cinema-06g-skyline")
        tap(832,145,950)
        tap(632,343,950)
        tap(625,521,2150)
        night_scene(1209,720)
        for x,y in ((1064,616),(1100,417),(1241,143)):
            tap(x,y,1050)
        tap(675,378,1550)

        # Record all five sounds on location, then splice the takes in film order.
        tap(1294,196)
        task(0)
        tap(388,375)
        tap(1200,680,850)
        tap(790,478,3300)
        tap(302,729)
        for x in (812,1265,812):
            tap(x,588,700)
        tap(1265,588,2250)
        tap(421,629)
        for ms in (750,750,2600):
            tap(1055,458,ms)
        tap(654,673)
        tap(780,620,1300)
        tap(1180,555,2900)
        tap(1465,306)
        tap(745,735,1050)
        tap(1100,585,2900)
        tap(1581,76)
        shot("cinema-06h-recordings")
        tap(832,718,1000)
        for cue,take in enumerate((1,3,2,0,4)):
            tap(244+168*take,778)
            tap(320+256*cue,515)
        shot("cinema-06i-mix")
        tap(1390,324,11700)
        shot("cinema-07-screening")

        # Draw the wings of the cat's dream fish over the fountain.
        tap(455,830)
        shot("cinema-07a-stars")
        for x,y in ((660,466),(674,339),(785,212),(819,331),(660,466),(746,539),
                    (878,520),(1042,432),(1176,329),(1246,186),(1000,248),
                    (819,331),(969,364),(1176,329)):
            tap(x,y,480)
        page.wait_for_timeout(1150)
        shot("cinema-07b-flight")
        tap(1588,74)
        tap(1158,591)
        tap(786,610,1150)
        select_first()
        tap(1547,779,1400)
        shot("cinema-08-encore")

        def color(name,x,y,r=7):
            img=Image.open(opt.output/("cinema-"+name+".png")).convert("RGB")
            return ImageStat.Stat(img.crop((*point(x-r,y-r),*point(x+r,y+r)))).mean

        # Artwork itself fills with ink rather than a badge on the margin.
        for x,y in ((483,478),(772,412),(1169,437)):
            r,g,b=color("02-coupon",x,y,10)
            assert r>b+50, ("Portrait still monochrome",x,y)
        r,g,b=color("05-night",305,68)
        assert b>r+40 and g<150, "Night projection did not start"
        r,g,b=color("06h-recordings",575,716)
        assert r>g+75 and r>b+75, "All four reels must unlock the mixing desk"
        assert min(color("07-screening",151,67,3))>175, "Missing gallery shortcut"
        r,g,b=color("08-encore",1280,98)
        assert r>215 and g>175, "Missing moon on the bonus postcard"
        assert requests == [url], requests
        assert not errors, errors
        ctx.close()
        browser.close()
        raise SystemExit(0)
    if opt.sewing:
        tap(1032,590,1100)
        tap(1433,833,1600)
        tap(86,845)
        tap(249,840)
        tap(1024,370,1750)
        tap(1059,148,900)
        for y in (231,569,400,569):
            tap(446,y)
        page.wait_for_timeout(950)
        tap(806,688,800)
        for x in (934,1072,1210):
            tap(x,436)
        shot("tray")
        # Off-center press alongside the narrow needle. The old transparent
        # region dismissed the entire box. Try the other order on touch.
        first, second = (1050,644) if touch else (644,1050)
        tap(first,462,900)
        tap(832,430)
        shot("one")
        load()
        tap(1032,590,1100)
        tap(806,688,800)
        shot("restored")
        tap(second,462,1000)
        shot("both")
        tap(1588,74)
        tap(86,845)
        shot("bag")

        def slot_change(a, b, x):
            center = 1007 if x==1050 else 644
            rect = (*point(center-110,360), *point(center+110,565))
            a,b = [Image.open(opt.output/(name+".png")).convert("RGB").crop(rect)
                   for name in (a,b)]
            return max(ImageStat.Stat(ImageChops.difference(a,b)).mean)

        for x in (first, second):
            assert slot_change("tray","both",x)>15, "Missing checkmark"
            assert slot_change("one","restored",x)<5, "Box failed to resume"
        assert slot_change("tray","one",second)<5, "Remaining item disappeared"
        assert slot_change("one","both",first)<5, "First item returned"
        assert requests == [url, url], requests
        assert not errors, errors
        ctx.close()
        browser.close()
        raise SystemExit(0)
    if opt.rooms:
        # Solve the barber shop, first restarting the browser with a stocked bag.
        if opt.desktop:
            hover(1032,220,"hover-room",True)
        tap(1032,220,1200)
        if opt.desktop:
            hover(719,509,"hover-cup",False)
            tap(719,509)
            hover(965,477,"hover-take",True)
            # The pole is a wrong target and retires when the drawer opens.
            tap(965,477,1050)
            tap(86,845)
            tap(249,840)
            hover(271,213,"hover-held-pole",False)
            hover(910,805,"hover-off-pole",False)
            tap(86,845)
            tap(249,840)
        tap(1055,575)
        for y in (363,463,463,662,562,662):
            tap(832,y)
        page.wait_for_timeout(900)
        tap(1058,566,1050)
        if touch:
            tap(965,477,1050)
        tap(86,845)
        shot("room-01-bag")
        load()
        tap(1032,220,1200)
        tap(86,845)
        shot("room-02-resume")
        tap(249 if opt.desktop else 407,840)
        if opt.desktop:
            hover(755,182,"hover-held-spray",False)
            hover(910,805,"hover-held-on-floor",False)
        tap(755,182,1800)
        if opt.desktop:
            hover(755,182,"hover-inspect",True)
        tap(755,182)
        tap(86,845)
        tap(249,840)
        tap(842,456,1900)
        shot("room-03-mirror")
        tap(1588,74,1100)
        # Screen positions after the different camera moves.
        for y in (471,117,295):
            tap(1194,y)
        page.wait_for_timeout(950)
        shot("room-04-key")
        tap(824,515,1700)
        tap(86,845)
        tap(249,840)
        tap(1397,587,1800)
        shot("room-05-finished")
        tap(763,833,1100)
        shot("room-06-gallery")

        def frame(name):
            return Image.open(opt.output/(name+".png")).convert("RGB")
        def sample(img,x,y,r=5):
            x,y=point(x,y)
            return ImageStat.Stat(img.crop((x-r,y-r,x+r,y+r))).mean
        bag, resumed = frame("room-01-bag"), frame("room-02-resume")
        assert max(ImageStat.Stat(ImageChops.difference(bag,resumed)).mean)<4, "Bag did not resume"
        assert min(sample(bag,407 if opt.desktop else 249,842))>135, "No towel"
        if opt.desktop:
            # Compare the long left edges, well away from the carried bottle.
            for x,on,off in ((246,"hover-held-pole","hover-off-pole"),
                             (531,"hover-held-spray","hover-held-on-floor")):
                rect=(*point(x-9,160),*point(x+9,280))
                base=frame("hover-cup").crop(rect)
                highlighted,cleared = [max(ImageStat.Stat(ImageChops.difference(
                    base,frame(name).crop(rect))).mean) for name in (on,off)]
                assert highlighted>5, (on,"missing target outline",highlighted)
                assert cleared<1, (off,"outline remained over empty floor",cleared)
        # Look for the red completion seal and the restored gallery.
        r,g,b=sample(frame("room-05-finished"),1370,713)
        assert min(r,g,b)>170, "Missing completion card"
        gallery=frame("room-06-gallery")
        r,g,b=sample(gallery,1183,411,9)
        assert r>g*1.35 and r>b*1.35, "Missing saved completion seal"
        assert requests == [url, url], requests
        assert not errors, errors
        ctx.close()
        browser.close()
        raise SystemExit(0)
    tap(1432,590,1100)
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
    tap(1432,590,1100)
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
