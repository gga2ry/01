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
<meta name="theme-color" content="#b6ddcf">
<title>{title}</title>
{icon}
"""

SHELL = """
<style>
*{box-sizing:border-box}
html,body{margin:0;width:100%;height:100%;background:#b6ddcf;
  overflow:hidden;touch-action:none;overscroll-behavior:none}
canvas{display:block;width:100%;height:100%;outline:none}
#cover{position:fixed;inset:0;display:grid;place-items:center;color:#553930;
  background:#b6ddcf;
  font-family:system-ui,"Apple SD Gothic Neo","Malgun Gothic",sans-serif;
  padding:22px;transition:opacity .28s;pointer-events:none}
#cover.done{opacity:0}
section{display:grid;justify-items:center;gap:clamp(10px,2vmin,18px);
  max-width:26em;text-align:center;word-break:keep-all}
#message{margin:0;font-size:clamp(16px,3vmin,22px);font-weight:650;line-height:1.5}
#track{width:min(55vw,220px);height:10px;border-radius:10px;
  background:#fffbeb;box-shadow:0 2px 0 #55393036;overflow:hidden}
#bar{height:100%;width:5%;border-radius:inherit;background:#ec523e;transition:width .22s}
#mark{width:clamp(64px,18vmin,106px);height:auto;animation:float 1.4s ease-in-out infinite}
@keyframes float{50%{transform:translateY(-4px) rotate(-4deg)}}
@media(prefers-reduced-motion:reduce){#mark{animation:none}#cover,#bar{transition:none}}
</style></head><body>
<canvas id="canvas" tabindex="0" aria-label="엽서 한 장"></canvas>
<div id="cover" role="status"><section>
<img id="mark" alt="" src="__MAIL_ICON__">
<p id="message">엽서를 꺼내고 있어요</p>
<div id="track"><div id="bar"></div></div>
<noscript><style>#message,#track{display:none}</style>엽서를 열려면 브라우저에서 자바스크립트를 켜 주세요.</noscript>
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
    window.isSecureContext === false
      ? "엽서 파일을 저장한 뒤 직접 열거나 HTTPS에서 열어 주세요."
      : "엽서를 열지 못했어요. 파일을 다시 저장한 뒤 WebGL 2를 지원하는 최신 브라우저에서 열어 주세요.";
}
async function start() {
  const missing = Engine.getMissingFeatures({threads: false});
  if (!window.DecompressionStream) missing.push("DecompressionStream");
  if (missing.length) throw new Error(missing.join(", "));
  const engine = new Engine(config);
  await engine.startGame({
    onProgress(current, total) {
      if (total > 0) bar.style.width = (5 + 88 * Math.min(1, current / total)) + "%";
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
    title = title or (html.unescape(title_match[1]).strip() if title_match else "") or "엽서 한 장"
    config["canvasResizePolicy"] = 2  # Let Godot follow viewport changes and device scale.
    # The standalone shell replaces Godot's status-splash and uses the project's
    # original envelope at every screen density, including on offline file URLs.
    envelope = Path(__file__).resolve().parents[2] / "game/postcards/ink/mail.svg"
    if envelope.is_file():
        icon = "data:image/svg+xml;base64," + b64(envelope.read_bytes())
    else:
        icon = "data:image/png;base64," + b64((folder / "index.icon.png").read_bytes())
    icon_tag = f'<link id="-gd-engine-icon" rel="icon" href="{icon}">'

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
        out.write(SHELL.replace("__MAIL_ICON__", icon))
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
