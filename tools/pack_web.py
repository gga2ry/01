#!/usr/bin/env python3
"""Create a file:// playable single-file build of the puzzle rooms (Godot 4.7).

python3 tools/pack_web.py path/to/web path/to/Stages.html
Requires the stock single-thread Web preset exporting index.html.
Uses only Python's standard library. Adapted from postcards/tools/web/pack.py.
"""
import argparse
import base64
import gzip
import json
import re
from pathlib import Path


def b64(data):
    return base64.b64encode(data).decode("ascii")


def substitute(text, marker, replacement):
    if text.count(marker) != 1:
        raise ValueError(f"Expected a single {marker!r} in the Web template")
    return text.replace(marker, replacement)


def pack(folder, output):
    index = folder / "index.html"
    if output.resolve() == index.resolve() or output.suffix.lower() != ".html":
        raise ValueError("Please supply a separate output .html path")
    original = index.read_text(encoding="utf-8")
    settings = re.search(r"const GODOT_CONFIG\s*=\s*(\{.*?\});", original, re.S)
    if not settings or not re.search(r"const GODOT_THREADS_ENABLED\s*=\s*false;", original):
        raise ValueError("Requires a Godot single-threaded Web export")
    config = json.loads(settings[1])
    if (config.get("gdextensionLibs") or config.get("serviceWorker")
            or config.get("executable") != "index" or config.get("mainPack")
            or (folder / "index.side.wasm").exists()):
        raise ValueError("Export index.html without GDExtension or PWA support")
    config["canvasResizePolicy"] = 2  # Follow viewport size, rotation and device scale.
    files = ["index.wasm", "index.pck"]
    for name in files:
        if (folder / name).stat().st_size != config["fileSizes"][name]:
            raise ValueError(f"Export size mismatch for {name}")

    # Only redirect the engine preloader. Never change global browser APIs.
    loader = (folder / "index.js").read_text(encoding="utf-8")
    loader = substitute(loader, "return fetch(file).then(", "return offlineAsset(file).then(")
    for suffix in [".audio.worklet.js", ".audio.position.worklet.js"]:
        worklet = b64((folder / ("index" + suffix)).read_bytes())
        loader = substitute(loader, "`${loadPath}" + suffix + "`",
                            '"data:text/javascript;base64,' + worklet + '"')
    if "</script" in loader.lower():
        raise ValueError("Engine contains HTML script terminator")

    template = Path(__file__).with_name("offline.html").read_text(encoding="utf-8")
    icon_path = folder / "index.icon.png"
    icon = ("data:image/png;base64," + b64(icon_path.read_bytes())) if icon_path.is_file() else "data:,"
    template = substitute(template, "__ICON__", icon)
    template = substitute(template, "__CONFIG__", json.dumps(config).replace("<", r"\u003c"))
    head, tail = template.split("<!-- EMBEDDED FILES -->")
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", encoding="utf-8", newline="\n") as out:
        out.write(head)
        for name in files:
            out.write(f'<script id="{name}" type="application/octet-stream">')
            out.write(b64(gzip.compress((folder / name).read_bytes(), compresslevel=6, mtime=0)))
            out.write("</script>\n")
        out.write("<script>\n")
        out.write(loader)
        out.write("\n</script>\n")
        out.write(tail)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="Web export directory containing index.html")
    parser.add_argument("output", type=Path, help="standalone .html output path")
    args = parser.parse_args()
    pack(args.folder, args.output)
    print(f"{args.output} ({args.output.stat().st_size / 1024**2:.1f} MiB)")
