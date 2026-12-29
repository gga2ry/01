#!/usr/bin/env python3
"""Bundle a Godot 4.7 single-threaded Web export into one offline HTML document.

Usage: python3 tools/web/pack.py path/to/web dist/game.html
Requires the stock HTML shell and index.* files. The resulting page runs under
file://, HTTPS or localhost in modern browsers with WebGL 2 and gzip streams.
"""

import argparse
import base64
import gzip
import html
import json
import re
from pathlib import Path


HEAD = """<!doctype html>
<!-- Built with Godot Engine. https://godotengine.org/license/ -->
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover,user-scalable=no">
<meta name="theme-color" content="#ffefcf">
<title>{title}</title>
{icon}
"""

SHELL = """
<style>
*{box-sizing:border-box}
body{margin:0;background:#fff2d9;overflow:hidden;touch-action:none}
canvas{display:block;outline:none}
#cover{position:fixed;inset:0;display:grid;place-items:center;color:#593b2c;
  background:radial-gradient(ellipse at 50% 40%,#fff9e9,#ffebcb);
  font-family:system-ui,"Apple SD Gothic Neo","Malgun Gothic",sans-serif;
  padding:22px;transition:opacity .28s;pointer-events:none}
#cover.done{opacity:0}
section{display:grid;justify-items:center;gap:18px;text-align:center}
#message{margin:0;font-size:clamp(16px,3vmin,24px);font-weight:650;word-break:keep-all}
#track{position:relative;width:min(58vw,260px);height:10px;border-radius:10px;
  background:#e8d6b6;box-shadow:0 1px 3px #78451b24 inset}
#bar{position:absolute;inset:0 auto 0 0;width:5%;border-radius:10px;
  background:#dc5936;transition:width .22s}
#bar:after{content:"";position:absolute;right:0;bottom:-7px;width:12px;height:20px;
  background:#c13d2b;clip-path:polygon(0 0,100% 0,100% 100%,50% 76%,0 100%)}
#mark{width:58px;height:48px;animation:float 1.4s ease-in-out infinite}
@keyframes float{50%{transform:translateY(-4px) rotate(-4deg)}}
@media(prefers-reduced-motion:reduce){#mark{animation:none}#cover,#bar{transition:none}}
</style></head><body>
<canvas id="canvas" tabindex="0"></canvas>
<div id="cover" role="status"><section>
<svg id="mark" viewBox="0 0 58 48" fill="none" stroke="#653e2b" stroke-width="2.8"
  stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
  <path d="M4 10Q16 5 29 12Q42 5 54 10L53 39Q40 34 29 41Q18 34 5 39Z" fill="#fffdf5"/>
  <path d="M29 12V40M11 17Q17 15 23 18M11 24Q17 22 23 25M36 17Q42 14 48 17" stroke="#af895e"/>
  <path d="M34 29L43 28V46L39 42L34 46Z" fill="#d4442f" stroke="none"/>
</svg>
<p id="message">수첩을 펼치고 있어요</p>
<div id="track"><div id="bar"></div></div>
<noscript>게임을 열려면 브라우저에서 자바스크립트를 켜 주세요.</noscript>
</section></div>
"""

START = """
// Stream decompressed bytes through the engine's normal download progress
// tracker. Avoid a second full-length decoded string on mobile browsers.
async function offlineAsset(name) {
  const source = document.getElementById(name);
  if (!source) throw new Error("Missing embedded file " + name);
  const data = source.textContent;
  source.remove();
  let offset = 0;
  const chunks = new ReadableStream({
    pull(controller) {
      if (offset === data.length) { controller.close(); return; }
      const part = data.slice(offset, offset + 262144);
      offset += part.length;
      if (Uint8Array.fromBase64) {
        controller.enqueue(Uint8Array.fromBase64(part));
      } else {
        const text = atob(part);
        const bytes = new Uint8Array(text.length);
        for (let i = 0; i < text.length; ++i) bytes[i] = text.charCodeAt(i);
        controller.enqueue(bytes);
      }
    }
  });
  const mime = name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
  return new Response(chunks.pipeThrough(new DecompressionStream("gzip")),
    {headers: {"Content-Type": mime}});
}

const cover = document.getElementById("cover");
const bar = document.getElementById("bar");
function fail(error) {
  console.error(error);
  document.getElementById("track").hidden = true;
  document.getElementById("message").textContent =
    "수첩을 열지 못했어요. 파일을 저장한 뒤 WebGL 2를 지원하는 최신 브라우저에서 열어 주세요.";
}
async function start() {
  const missing = Engine.getMissingFeatures({threads: false});
  if (!window.DecompressionStream) missing.push("DecompressionStream");
  if (missing.length) throw new Error(missing.join(", "));
  const engine = new Engine(config);
  await engine.startGame({
    onProgress(current, total) {
      if (total > 0) bar.style.width = (5 + 88 * current / total) + "%";
    }
  });
  bar.style.width = "100%";
  requestAnimationFrame(() => requestAnimationFrame(() => {
    cover.classList.add("done");
    setTimeout(() => cover.remove(), 320);
  }));
}
start().catch(fail);
</script></body></html>
"""


def b64(data):
    return base64.b64encode(data).decode("ascii")


def replace_once(text, needle, value):
    """Fail visibly if the upstream Godot JS shell changes."""
    if text.count(needle) != 1:
        raise ValueError(f"Incompatible Godot JavaScript template, expected one {needle}")
    return text.replace(needle, value)


def pack(folder, output, title):
    index = folder / "index.html"
    if output.resolve() == index.resolve() or output.suffix.lower() != ".html":
        raise ValueError("Choose a new .html output path distinct from index.html")
    shell = index.read_text(encoding="utf-8")
    settings = re.search(r"const GODOT_CONFIG\s*=\s*(\{.*?\});\s*\n", shell, re.S)
    if not settings or not re.search(r"const GODOT_THREADS_ENABLED\s*=\s*false;", shell):
        raise ValueError("Requires the stock Godot single-threaded Web export")
    config = json.loads(settings[1])
    if (config.get("gdextensionLibs") or config.get("serviceWorker")
            or config.get("executable") != "index" or (folder / "index.side.wasm").exists()):
        raise ValueError("Export index.html with GDExtension and PWA support disabled")
    title_match = re.search(r"<title>(.*?)</title>", shell, re.S)
    if not title:
        title = html.unescape(title_match[1]) if title_match else "여행 수첩"
    icon_path = folder / "index.icon.png"
    icon = b64(icon_path.read_bytes()) if icon_path.exists() else ""
    icon_tag = f'<link rel="icon" href="data:image/png;base64,{icon}">' if icon else ""

    # Only adapt the exported loader's asset lookups. Browser fetch() and
    # AudioWorklet APIs remain untouched for the rest of the page.
    loader = (folder / "index.js").read_text(encoding="utf-8")
    loader = replace_once(loader, "return fetch(file).then(", "return offlineAsset(file).then(")
    for suffix in [".audio.worklet.js", ".audio.position.worklet.js"]:
        worklet = b64((folder / ("index" + suffix)).read_bytes())
        loader = replace_once(loader, "`${loadPath}" + suffix + "`",
                              '"data:text/javascript;base64,' + worklet + '"')
    if "</script" in loader.lower():
        raise ValueError("Engine contains HTML script terminator")
    files = ["index.wasm", "index.pck"]
    for name in files:
        if (folder / name).stat().st_size != config["fileSizes"][name]:
            raise ValueError(f"Export size mismatch for {name}")

    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", encoding="utf-8", newline="\n") as out:
        out.write(HEAD.format(title=html.escape(title), icon=icon_tag))
        out.write(SHELL)
        for name in files:
            out.write(f'<script id="{name}" type="application/octet-stream">')
            out.write(b64(gzip.compress((folder / name).read_bytes(), compresslevel=6, mtime=0)))
            out.write("</script>\n")
        out.write("<script>\n")
        out.write(loader)
        out.write("\n</script>\n<script>\nconst config = ")
        out.write(json.dumps(config).replace("<", r"\u003c") + ";\n")
        out.write(START)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="Godot Web export directory")
    parser.add_argument("output", type=Path, help="standalone .html output path")
    parser.add_argument("--title", help="optional HTML title")
    args = parser.parse_args()
    pack(args.folder, args.output, args.title)
    print(f"{args.output} ({args.output.stat().st_size / 1024**2:.1f} MiB)")
