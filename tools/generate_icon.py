#!/usr/bin/env python3
"""Generate icon app Pomopet (bayi naga di latar teal) dari sprite generator.

Output: Pomopet/Assets.xcassets/AppIcon.appiconset/ (semua ukuran macOS + Contents.json)

    python3 tools/generate_icon.py                    # tulis icon
    python3 tools/generate_icon.py --preview out.png  # juga tulis preview 1024 px
    python3 tools/generate_icon.py --check            # cek icon di repo masih sinkron (CI)

Butuh Pillow (pip install pillow).
"""
import argparse
import json
import os
import sys

sys.dont_write_bytecode = True  # jangan tinggalkan __pycache__ di tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw  # noqa: E402

import generate_sprites as sprites  # noqa: E402

MASTER = 1024
# Grid icon macOS: kotak membulat 824×824 di tengah kanvas 1024.
INSET, BOX, RADIUS = 100, 824, 185
TOP = (126, 214, 196)
BOTTOM = (52, 132, 132)
SPRITE_SCALE = 20  # 32 px × 20 = 640 px
SPRITE_ORIGIN = (192, 200)

# (ukuran pt, skala) sesuai AppIcon macOS
SLOTS = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)]


def master_icon():
    img = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
    grad = Image.new("RGBA", (BOX, BOX))
    draw = ImageDraw.Draw(grad)
    for y in range(BOX):
        t = y / (BOX - 1)
        color = tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)) + (255,)
        draw.line([(0, y), (BOX, y)], fill=color)
    mask = Image.new("L", (BOX, BOX), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, BOX - 1, BOX - 1], radius=RADIUS, fill=255)
    img.paste(grad, (INSET, INSET), mask)

    dragon = sprites.render_frame("baby", "idle", 0)
    size = sprites.SIZE * SPRITE_SCALE
    img.alpha_composite(dragon.resize((size, size), Image.NEAREST), SPRITE_ORIGIN)
    return img


def filename(points, scale):
    suffix = "" if scale == 1 else f"@{scale}x"
    return f"icon_{points}x{points}{suffix}.png"


def render_all():
    master = master_icon()
    files = {}
    for points, scale in SLOTS:
        px = points * scale
        files[filename(points, scale)] = master if px == MASTER else master.resize((px, px), Image.LANCZOS)
    return master, files


def contents_json():
    return {
        "images": [
            {"filename": filename(p, s), "idiom": "mac", "scale": f"{s}x", "size": f"{p}x{p}"}
            for p, s in SLOTS
        ],
        "info": {"author": "xcode", "version": 1},
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="tulis icon 1024 px ke path ini")
    ap.add_argument("--check", action="store_true",
                    help="jangan tulis apa pun; gagal kalau icon di repo beda dengan hasil generator")
    args = ap.parse_args()

    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    catalog = os.path.join(root, "Pomopet", "Assets.xcassets")
    out_dir = os.path.join(catalog, "AppIcon.appiconset")
    master, files = render_all()

    if args.check:
        bad = []
        for name, img in files.items():
            path = os.path.join(out_dir, name)
            if not os.path.exists(path):
                bad.append(f"hilang: {path}")
                continue
            existing = Image.open(path).convert("RGBA")
            if existing.size != img.size or existing.tobytes() != img.tobytes():
                bad.append(f"beda: {path}")
        if bad:
            print("\n".join(bad))
            print("Icon tidak sinkron. Jalankan: python3 tools/generate_icon.py")
            raise SystemExit(1)
        print(f"{len(files)} file icon sinkron.")
        return

    os.makedirs(out_dir, exist_ok=True)
    for name, img in files.items():
        img.save(os.path.join(out_dir, name))
    with open(os.path.join(out_dir, "Contents.json"), "w") as f:
        json.dump(contents_json(), f, indent=2)
        f.write("\n")
    with open(os.path.join(catalog, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
        f.write("\n")
    print(f"{len(files)} file icon ditulis ke {out_dir}")

    if args.preview:
        master.save(args.preview)
        print(f"preview: {args.preview}")


if __name__ == "__main__":
    main()
