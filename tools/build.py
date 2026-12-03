#!/usr/bin/env python3
"""Package the game into dist/hordebound.love (a zip LÖVE can run directly).

Usage:  python3 tools/build.py
Run it with:  love dist/hordebound.love
For Windows/macOS/Linux distributables, fuse the .love with the LÖVE binaries:
https://love2d.org/wiki/Game_Distribution
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INCLUDE = ["main.lua", "conf.lua", "icon.png", "src", "objects", "libraries", "fonts", "sprites", "audio"]
SKIP_DIRS = {"__pycache__", "spec", ".git"}
SKIP_TOP_PLAYER = {"idle.png", "walk.png", "run.png", "jump.png"}   # unused template sprites


def main():
    os.makedirs(os.path.join(ROOT, "dist"), exist_ok=True)
    out = os.path.join(ROOT, "dist", "hordebound.love")
    n = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for item in INCLUDE:
            path = os.path.join(ROOT, item)
            if os.path.isfile(path):
                z.write(path, item); n += 1
                continue
            for base, dirs, files in os.walk(path):
                dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
                for f in files:
                    full = os.path.join(base, f)
                    rel = os.path.relpath(full, ROOT)
                    if os.path.dirname(rel) == os.path.join("sprites", "player") and f in SKIP_TOP_PLAYER:
                        continue
                    if f.endswith((".md", ".txt")) and "anim8" in rel:
                        continue
                    z.write(full, rel); n += 1
    print(f"wrote {out} ({n} files, {os.path.getsize(out) / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
