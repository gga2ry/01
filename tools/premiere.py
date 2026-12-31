"""Convert the Godot premiere.gd capture and CUE log into a chaptered MP4."""
from fractions import Fraction
from pathlib import Path
import argparse
import json
import re
import subprocess
import tempfile


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("movie", type=Path)
    args.add_argument("log", type=Path)
    args.add_argument("output", type=Path)
    opt = args.parse_args()
    log = opt.log.read_text(encoding="utf-8")
    if "COMPLETE rooftop premiere" not in log or "ERROR:" in log or "FAIL " in log:
        args.error("The run did not complete cleanly")
    info = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(opt.movie)
    ]))
    video = next(stream for stream in info["streams"] if stream["codec_type"] == "video")
    fps = Fraction(video["avg_frame_rate"])
    cues = [(int(n), name.strip()) for n, name in
            re.findall(r"^CUE (\d+) (.+)$", log, flags=re.MULTILINE)]
    if not cues or cues[0][0] != 0:
        args.error("Missing first chapter")
    cues.append((int(video["nb_frames"]), ""))
    with tempfile.TemporaryDirectory() as folder:
        meta = Path(folder) / "chapters.ffmeta"
        with meta.open("w", encoding="utf-8") as file:
            file.write(";FFMETADATA1\ntitle=옥상 영화관\n")
            for (start, title), (end, _) in zip(cues, cues[1:]):
                if start >= end:
                    args.error("Chapter does not match the video length")
                file.write(f"[CHAPTER]\nTIMEBASE={fps.denominator}/{fps.numerator}\n"
                           f"START={start}\nEND={end}\ntitle={title}\n")
        subprocess.run([
            "ffmpeg", "-v", "error", "-nostdin", "-threads", "3", "-i", str(opt.movie),
            "-i", str(meta), "-map", "0:v:0", "-map", "0:a:0", "-map_metadata", "1",
            "-map_chapters", "1", "-force_key_frames", "chapters",
            "-c:v", "libx264", "-threads", "3", "-preset", "veryfast",
            "-crf", "16", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k",
            "-movflags", "+faststart", str(opt.output)
        ], check=True)


if __name__ == "__main__":
    main()
