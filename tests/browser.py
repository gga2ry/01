"""Exercise the exported HTML offline with Playwright and a software WebGL renderer."""
import argparse
import http.server
import threading
from pathlib import Path
from playwright.sync_api import sync_playwright

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("html",type=Path)
parser.add_argument("output",type=Path)
parser.add_argument("--chromium",default="/usr/bin/chromium")
args=parser.parse_args()
args.output.mkdir(exist_ok=True,parents=True)
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=args.chromium,headless=True,args=[
        "--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"])
    page=browser.new_page(viewport={"width":960,"height":540},has_touch=True)
    logs=[]
    errors=[]
    requests=[]
    def message(msg):
        print(msg.type,msg.text[:300],flush=True)
        logs.append(msg.text)
        if msg.type=="error" or "SCRIPT ERROR:" in msg.text: errors.append(msg.text)
    page.on("console",message)
    page.on("pageerror",lambda m: errors.append(str(m)))
    page.on("request",lambda r: requests.append(r.url))
    page.add_init_script("""
        window.__contexts=[];
        const AC=window.AudioContext;
        window.AudioContext=class extends AC{constructor(...args){super(...args);__contexts.push(this)}};
    """)
    # Transfer the large HTML via loopback rather than base64 over DevTools.
    # Only that one file is exposed and the context is offline during play.
    class Document(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/Galpi.html":
                self.send_error(404)
                return
            payload=args.html.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type","text/html; charset=utf-8")
            self.send_header("Content-Length",str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
    httpd=http.server.ThreadingHTTPServer(("127.0.0.1",0),Document)
    threading.Thread(target=httpd.serve_forever,daemon=True).start()
    entry="http://127.0.0.1:%d/Galpi.html"%httpd.server_port
    def load():
        page.context.set_offline(False)
        page.goto(entry,wait_until="domcontentloaded",timeout=120000)
        page.context.set_offline(True)
        page.wait_for_function("typeof Engine !== 'undefined' && !document.getElementById('cover') && canvas.width>320",timeout=120000)
        page.wait_for_timeout(1200)
    def snap(tag,delay=900):
        page.wait_for_timeout(delay)
        print(tag,page.evaluate("() => [canvas.width, canvas.height, __contexts.map(c=>c.state)]"),flush=True)
        page.screenshot(path=str(args.output/(tag+".png")))
    def tap(x,y,is_mouse=False):
        w,h=page.viewport_size.values()
        s=min(max(w,h)/1280,min(w,h)/720)
        dx,dy=(x-640)*s,(y-360)*s
        p=(w*.5+dx,h*.5+dy) if w>=h else (w*.5-dy,h*.5+dx)
        if is_mouse: page.mouse.click(*p)
        else: page.touchscreen.tap(*p)
        page.wait_for_timeout(650)
    load()
    snap("web-title",300)
    tap(279,447,True)
    snap("web-in",3700)
    page.set_viewport_size({"width":844,"height":390})
    page.wait_for_timeout(650)
    tap(933,524)
    snap("phone")
    page.set_viewport_size({"width":390,"height":844})
    page.wait_for_timeout(900)
    tap(354,476)
    snap("portrait",2400)
    page.set_viewport_size({"width":1024,"height":768})
    page.wait_for_timeout(800)
    tap(648,642)
    snap("tablet")
    tap(411,64)
    tap(380,223)
    snap("web-guide")
    audio=page.evaluate("() => __contexts.some(c=>c.state=='running')")
    page.wait_for_timeout(1800)
    page.goto("about:blank")
    load()
    snap("web-reload")
    # Godot creates local blob: URLs for browser-side resources. These do not
    # fetch from the network. Only permit blobs created by this test's origin.
    local_blob="blob:"+entry.rsplit("/",1)[0]+"/"
    network=[req for req in requests if not req.startswith(local_blob)]
    print("Audio active",audio,"network",network,"errors",errors,flush=True)
    assert not errors and network==[entry,entry] and audio
    saved=page.evaluate("""async () => {
        const result = r => new Promise((resolve,reject) => {
            r.onsuccess = () => resolve(r.result);
            r.onerror = () => reject(r.error);
        });
        for (let info of await indexedDB.databases()) {
            const db = await result(indexedDB.open(info.name));
            for (let store of db.objectStoreNames) {
                const files = () => db.transaction(store).objectStore(store);
                const keys = await result(files().getAllKeys());
                const key = keys.find(x => String(x).endsWith('journal.cfg'));
                if (key) {
                    const value = await result(files().get(key));
                    return new TextDecoder().decode(value.contents);
                }
            }
        }
        return '';
    }""")
    print("Reopened travel journal",saved,flush=True)
    assert "found=3" in saved and "actions=21" in saved
    browser.close()
    httpd.shutdown()
