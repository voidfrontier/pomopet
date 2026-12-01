#!/usr/bin/env python3
"""Generate sprite sheet naga pixel art untuk Pomopet.

Output: Pomopet/Resources/Sprites/dragon_<stage>_<mood>.png
Setiap file berisi FRAMES frame 32x32 berjejer horizontal.

    python3 tools/generate_sprites.py            # tulis sprite
    python3 tools/generate_sprites.py --preview out.png  # juga tulis preview besar
    python3 tools/generate_sprites.py --check            # cek sprite di repo masih sinkron (CI)

Butuh Pillow (pip install pillow).
"""
import argparse
import os
from PIL import Image

SIZE = 32
FRAMES = 4

# ---------- Palet ----------
CLEAR = (0, 0, 0, 0)
OUTLINE = (44, 32, 60, 255)
EYE = (30, 22, 40, 255)
WHITE = (255, 255, 255, 255)
BLUSH = (242, 140, 160, 255)
TONGUE = (230, 100, 120, 255)
TEAR = (110, 175, 245, 255)
ZCOL = (170, 195, 255, 255)
SPARK = (255, 226, 100, 255)
FLAME = (255, 150, 60, 255)
FLAME_IN = (255, 225, 110, 255)
CLOUD = (150, 158, 175, 255)
CLOUD_D = (115, 122, 140, 255)
SHADOW = (0, 0, 0, 55)
HEART = (240, 92, 132, 255)
HEART_HI = (255, 170, 195, 255)
ALERT = (240, 70, 60, 255)
DUST = (205, 192, 170, 200)

GREEN = {"base": (112, 202, 122, 255), "shade": (66, 152, 92, 255), "light": (172, 236, 166, 255)}
BELLY = {"base": (248, 228, 162, 255), "shade": (222, 196, 124, 255), "light": (255, 244, 205, 255)}
WING = {"base": (94, 182, 172, 255), "shade": (60, 136, 132, 255), "light": (140, 215, 200, 255)}
HORN = {"base": (246, 214, 140, 255), "shade": (210, 170, 96, 255), "light": (255, 238, 190, 255)}
SHELL = {"base": (248, 240, 222, 255), "shade": (214, 198, 168, 255), "light": (255, 252, 244, 255)}
SPOT = (124, 200, 132, 255)

MOODS = ["idle", "focus", "sleep", "happy", "sad", "petted", "walk", "nudge", "sneeze"]
STAGES = ["egg", "baby", "teen"]

# Offset vertikal per frame (bob/hop).
BOB = {
    "idle": [0, 0, -1, -1],
    "focus": [0, 0, 0, 0],
    "sleep": [0, 0, 1, 1],
    "happy": [0, -2, -3, -1],
    "sad": [1, 1, 1, 1],
    "petted": [0, -1, 0, -1],
    "walk": [0, -1, 0, -1],
    "nudge": [0, -1, 0, -1],
    "sneeze": [0, 1, -1, 0],
}


# ---------- Shape helpers ----------
class Group:
    """Sekumpulan shape yang berbagi satu outline."""

    def __init__(self):
        self.px = {}

    def ellipse(self, cx, cy, rx, ry, pal, top_narrow=0.0, shade=True):
        for y in range(SIZE):
            for x in range(SIZE):
                ty = (y + 0.5 - cy) / ry
                if abs(ty) > 1:
                    continue
                rxe = rx * (1 - top_narrow * (1 - ty) / 2) if top_narrow else rx
                tx = (x + 0.5 - cx) / rxe
                if tx * tx + ty * ty <= 1:
                    col = pal["base"]
                    if shade:
                        if tx * 0.55 + ty * 0.85 > 0.62:
                            col = pal["shade"]
                        elif tx * -0.6 + ty * -0.8 > 0.55:
                            col = pal["light"]
                    self.px[(x, y)] = col

    def pixels(self, coords, col):
        for c in coords:
            self.px[c] = col

    def outline(self):
        out = set()
        for (x, y) in self.px:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n not in self.px and 0 <= n[0] < SIZE and 0 <= n[1] < SIZE:
                    out.add(n)
        return out


def composite(groups):
    canvas = {}
    for g in groups:
        for p in g.outline():
            canvas[p] = OUTLINE
        canvas.update(g.px)
    return canvas


# ---------- Bentuk per tahap ----------
def build_egg(lift=(0, 0)):
    body = Group()
    body.ellipse(16, 19, 8.5, 10.5, SHELL, top_narrow=0.3)
    # bintik hijau
    for (x, y) in [(10, 13), (21, 11), (13, 26), (22, 22), (16, 10)]:
        body.pixels([(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)], SPOT)
    face = {"eyeL": (12, 17), "eyeR": (18, 17), "eyeH": 2, "mouthY": 21, "blushY": 20}
    return [body], face


def build_baby(lift=(0, 0)):
    back = Group()
    back.ellipse(7.5, 19, 3.2, 3.8, WING)
    back.ellipse(24.5, 19, 3.2, 3.8, WING)
    back.ellipse(25, 26, 4, 2, GREEN)
    front = Group()
    front.ellipse(16, 22, 8, 7, GREEN)
    front.ellipse(16, 13, 8.5, 7, GREEN)
    front.ellipse(16, 23.5, 5, 4.5, BELLY)
    front.ellipse(11.5, 28.5 - lift[0], 2.6, 1.6, GREEN, shade=False)
    front.ellipse(20.5, 28.5 - lift[1], 2.6, 1.6, GREEN, shade=False)
    horns = Group()
    horns.pixels([(10, 6), (11, 6), (10, 5), (21, 6), (20, 6), (21, 5)], HORN["base"])
    face = {"eyeL": (11, 11), "eyeR": (19, 11), "eyeH": 3, "mouthY": 16, "blushY": 15}
    return [back, front, horns], face


def build_teen(lift=(0, 0)):
    back = Group()
    # sayap lebih besar, sedikit ke atas
    back.ellipse(6.5, 16, 4.6, 6, WING)
    back.ellipse(25.5, 16, 4.6, 6, WING)
    back.ellipse(26, 27, 5, 2.2, GREEN)
    front = Group()
    front.ellipse(16, 22, 7, 7.5, GREEN)
    front.ellipse(16, 11.5, 7.5, 6, GREEN)
    front.ellipse(16, 22.5, 4.2, 6, BELLY)
    front.ellipse(12, 29.5 - lift[0], 2.4, 1.4, GREEN, shade=False)
    front.ellipse(20, 29.5 - lift[1], 2.4, 1.4, GREEN, shade=False)
    horns = Group()
    horns.pixels([(11, 6), (10, 5), (10, 4), (9, 3),
                  (20, 6), (21, 5), (21, 4), (22, 3)], HORN["base"])
    # duri punggung kecil di atas kepala
    horns.pixels([(16, 5), (15, 5)], HORN["shade"])
    face = {"eyeL": (12, 10), "eyeR": (18, 10), "eyeH": 2, "mouthY": 14, "blushY": 13}
    return [back, front, horns], face


BUILDERS = {"egg": build_egg, "baby": build_baby, "teen": build_teen}


# ---------- Wajah ----------
def put(canvas, x, y, col):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        canvas[(x, y)] = col


def draw_eyes(canvas, face, mood, frame):
    h = face["eyeH"]
    for side, (ex, ey) in (("L", face["eyeL"]), ("R", face["eyeR"])):
        inner_is_right = side == "L"
        if mood == "sleep":
            put(canvas, ex, ey + h - 1, EYE)
            put(canvas, ex + 1, ey + h - 1, EYE)
            put(canvas, ex - 1 if side == "L" else ex + 2, ey + h - 2, EYE)
        elif mood == "happy":
            put(canvas, ex, ey, EYE)
            put(canvas, ex + 1, ey, EYE)
            put(canvas, ex - 1, ey + 1, EYE)
            put(canvas, ex + 2, ey + 1, EYE)
        elif mood == "focus":
            # mata menyipit + alis turun ke dalam
            for dy in range(h - 2 if h > 2 else 1, h):
                put(canvas, ex, ey + dy, EYE)
                put(canvas, ex + 1, ey + dy, EYE)
            if inner_is_right:
                put(canvas, ex - 1, ey - 1, EYE)
                put(canvas, ex, ey - 1, EYE)
                put(canvas, ex + 1, ey, EYE)
            else:
                put(canvas, ex + 2, ey - 1, EYE)
                put(canvas, ex + 1, ey - 1, EYE)
                put(canvas, ex, ey, EYE)
        else:
            blink = mood == "idle" and frame == 3
            if blink:
                put(canvas, ex, ey + h - 1, EYE)
                put(canvas, ex + 1, ey + h - 1, EYE)
            else:
                for dy in range(h):
                    put(canvas, ex, ey + dy, EYE)
                    put(canvas, ex + 1, ey + dy, EYE)
                put(canvas, ex, ey, WHITE)
            if mood == "sad":
                # alis turun ke luar
                if inner_is_right:
                    put(canvas, ex + 1, ey - 2, EYE)
                    put(canvas, ex, ey - 1, EYE)
                    put(canvas, ex - 1, ey - 1, EYE)
                else:
                    put(canvas, ex, ey - 2, EYE)
                    put(canvas, ex + 1, ey - 1, EYE)
                    put(canvas, ex + 2, ey - 1, EYE)


def draw_mouth(canvas, face, mood):
    y = face["mouthY"]
    cx = 16
    if mood == "o":
        put(canvas, cx - 1, y, EYE)
        put(canvas, cx, y, EYE)
        put(canvas, cx - 1, y + 1, EYE)
        put(canvas, cx, y + 1, EYE)
    elif mood == "happy":
        for x in (cx - 2, cx - 1, cx, cx + 1):
            put(canvas, x, y, EYE)
        put(canvas, cx - 1, y + 1, TONGUE)
        put(canvas, cx, y + 1, TONGUE)
        put(canvas, cx - 2, y + 1, EYE)
        put(canvas, cx + 1, y + 1, EYE)
    elif mood == "sad":
        put(canvas, cx - 1, y, EYE)
        put(canvas, cx, y, EYE)
        put(canvas, cx - 2, y + 1, EYE)
        put(canvas, cx + 1, y + 1, EYE)
    elif mood == "sleep":
        put(canvas, cx - 1, y, EYE)
    elif mood == "focus":
        for x in (cx - 2, cx - 1, cx, cx + 1):
            put(canvas, x, y, EYE)
    else:  # idle: senyum kecil
        put(canvas, cx - 2, y, EYE)
        put(canvas, cx - 1, y + 1, EYE)
        put(canvas, cx, y + 1, EYE)
        put(canvas, cx + 1, y, EYE)


def draw_blush(canvas, face, mood):
    if mood not in ("idle", "happy"):
        return
    y = face["blushY"] + (1 if face["eyeH"] == 2 else 1)
    lx = face["eyeL"][0] - 2
    rx = face["eyeR"][0] + 3
    for x in (lx, lx + 1):
        put(canvas, x, y, BLUSH)
    for x in (rx - 1, rx):
        put(canvas, x, y, BLUSH)


# ---------- Efek ----------
Z_GLYPH = [(0, 0), (1, 0), (2, 0), (1, 1), (0, 2), (1, 2), (2, 2)]


def draw_effects(canvas, mood, frame, face):
    if mood == "sleep":
        zx, zy = 25, 7 - frame
        for dx, dy in Z_GLYPH:
            put(canvas, zx + dx, zy + dy, ZCOL)
        if frame >= 2:
            for dx, dy in Z_GLYPH:
                put(canvas, 28 + dx, 3 - (frame - 2) + dy, ZCOL)
    elif mood == "happy":
        spots = [(4, 6), (27, 9)] if frame % 2 == 0 else [(26, 3), (5, 12)]
        for sx, sy in spots:
            put(canvas, sx, sy, WHITE)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                put(canvas, sx + dx, sy + dy, SPARK)
    elif mood == "focus":
        fx, fy = 27, 4
        tall = frame % 2 == 0
        flame = [(0, 2), (1, 2), (-1, 2), (0, 1), (1, 1), (0, 3), (-1, 3), (1, 3)]
        if tall:
            flame += [(0, 0)]
        for dx, dy in flame:
            put(canvas, fx + dx, fy + dy, FLAME)
        put(canvas, fx, fy + 2, FLAME_IN)
        put(canvas, fx, fy + 3, FLAME_IN)
    elif mood == "petted":
        # hati melayang naik
        hearts = [[(23, 8)], [(4, 7)], [(24, 4), (4, 10)], [(3, 3), (25, 9)]][frame]
        for hx, hy in hearts:
            draw_heart(canvas, hx, hy)
    elif mood == "nudge":
        # tanda seru berkedip di atas kepala
        if frame != 3:
            for dy in (0, 1, 2):
                put(canvas, 26, 2 + dy, ALERT)
                put(canvas, 27, 2 + dy, ALERT)
            put(canvas, 26, 6, ALERT)
            put(canvas, 27, 6, ALERT)
    elif mood == "walk":
        # debu kecil di belakang kaki
        if frame in (1, 3):
            x = 8 if frame == 1 else 23
            put(canvas, x, 30, DUST)
            put(canvas, x + 1, 29, DUST)
    elif mood == "sneeze":
        mx, my = face["mouthX"], face["mouthY"]
        if frame == 2:
            # semburan api kecil ke kanan
            for dx in range(0, 8):
                for dy in range(-3, 4):
                    d = ((dx - 3.5) / 4) ** 2 + ((dy + 0.5) / 3) ** 2
                    if d <= 1:
                        put(canvas, mx + 2 + dx, my + dy, FLAME_IN if d < 0.35 else FLAME)
        elif frame == 3:
            # sisa asap
            for dx in range(0, 6):
                for dy in range(-3, 2):
                    if ((dx - 2.5) / 3) ** 2 + ((dy + 1) / 2.2) ** 2 <= 1:
                        put(canvas, mx + 5 + dx, my + dy - 1, CLOUD)
    elif mood == "sad":
        # awan mendung kecil + air mata
        for x in range(22, 29):
            put(canvas, x, 2, CLOUD)
            put(canvas, x, 3, CLOUD_D)
        for x in range(23, 27):
            put(canvas, x, 1, CLOUD)
        drop_y = 5 + frame
        put(canvas, 23 + (frame % 2) * 3, drop_y, TEAR)
        ex, ey = face["eyeL"]
        ty = ey + face["eyeH"] + frame // 2
        put(canvas, ex, ty, TEAR)


def draw_heart(canvas, x, y):
    for dx, dy in [(1, 0), (3, 0), (0, 1), (1, 1), (2, 1), (3, 1), (4, 1),
                   (1, 2), (2, 2), (3, 2), (2, 3)]:
        put(canvas, x + dx, y + dy, HEART)
    put(canvas, x + 1, y + 1, HEART_HI)


# Mood baru memakai ekspresi wajah yang sudah ada:
# (mood mata, mood mulut, mood blush) per frame.
def face_moods(mood, frame):
    if mood == "petted":
        return "happy", "idle", "happy"
    if mood == "walk":
        return "walkeyes", "idle", "idle"
    if mood == "nudge":
        return "walkeyes", "o", "none"
    if mood == "sneeze":
        return ("sleep", "sleep", "none") if frame < 2 else ("walkeyes", "o", "none")
    return mood, mood, mood


# ---------- Render ----------
def render_frame(stage, mood, frame):
    lift = (0, 0)
    if mood == "walk" and stage != "egg":
        lift = [(0, 0), (1, 0), (0, 0), (0, 1)][frame]
    groups, face = BUILDERS[stage](lift=lift)
    canvas = composite(groups)

    bob = BOB[mood][frame]
    if stage == "egg" and mood == "idle":
        bob = 0  # telur bergoyang ke samping, tidak naik-turun
    wobble = stage == "egg" and mood in ("idle", "walk")
    dx = [0, 1, 0, -1][frame] if wobble else 0

    # wajah digambar sebelum digeser supaya ikut bergerak
    eye_mood, mouth_mood, blush_mood = face_moods(mood, frame)
    # "walkeyes": mata terbuka tanpa kedip
    draw_eyes(canvas, face, "idle" if eye_mood == "walkeyes" else eye_mood,
              0 if eye_mood == "walkeyes" else frame)
    draw_mouth(canvas, face, mouth_mood)
    draw_blush(canvas, face, blush_mood)

    img = Image.new("RGBA", (SIZE, SIZE), CLEAR)
    # bayangan tetap di tanah
    for y in range(SIZE):
        for x in range(SIZE):
            tx = (x + 0.5 - 16) / 7.5
            ty = (y + 0.5 - 30.8) / 1.3
            if tx * tx + ty * ty <= 1:
                img.putpixel((x, y), SHADOW)
    for (x, y), col in canvas.items():
        nx, ny = x + dx, y + bob
        if 0 <= nx < SIZE and 0 <= ny < SIZE:
            img.putpixel((nx, ny), col)

    # efek tidak ikut bob
    fx = {}
    draw_effects(fx, mood, frame, {**face,
                                   "eyeL": (face["eyeL"][0] + dx, face["eyeL"][1] + bob),
                                   "mouthX": 16 + dx,
                                   "mouthY": face["mouthY"] + bob})
    for (x, y), col in fx.items():
        img.putpixel((x, y), col)
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="tulis preview semua sprite (skala 6x) ke path ini")
    ap.add_argument("--check", action="store_true",
                    help="jangan tulis apa pun; gagal kalau sprite di repo beda dengan hasil generator")
    args = ap.parse_args()

    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, "Pomopet", "Resources", "Sprites")

    sheets = {}
    for stage in STAGES:
        for mood in MOODS:
            sheet = Image.new("RGBA", (SIZE * FRAMES, SIZE), CLEAR)
            for f in range(FRAMES):
                sheet.paste(render_frame(stage, mood, f), (f * SIZE, 0))
            sheets[(stage, mood)] = sheet

    if args.check:
        # Bandingkan piksel, bukan byte file (encoder PNG bisa beda antar versi Pillow).
        bad = []
        for (stage, mood), sheet in sheets.items():
            path = os.path.join(out_dir, f"dragon_{stage}_{mood}.png")
            if not os.path.exists(path):
                bad.append(f"hilang: {path}")
                continue
            existing = Image.open(path).convert("RGBA")
            if existing.size != sheet.size or existing.tobytes() != sheet.tobytes():
                bad.append(f"beda: {path}")
        if bad:
            print("\n".join(bad))
            print("Sprite tidak sinkron. Jalankan: python3 tools/generate_sprites.py")
            raise SystemExit(1)
        print(f"{len(sheets)} sprite sinkron.")
        return

    os.makedirs(out_dir, exist_ok=True)
    for (stage, mood), sheet in sheets.items():
        sheet.save(os.path.join(out_dir, f"dragon_{stage}_{mood}.png"))
    print(f"{len(sheets)} sprite sheet ditulis ke {out_dir}")

    if args.preview:
        scale, pad = 6, 8
        w = (SIZE * FRAMES * scale + pad) * len(MOODS) + pad
        h = (SIZE * scale + pad) * len(STAGES) + pad
        prev = Image.new("RGBA", (w, h), (235, 235, 240, 255))
        for si, stage in enumerate(STAGES):
            for mi, mood in enumerate(MOODS):
                big = sheets[(stage, mood)].resize((SIZE * FRAMES * scale, SIZE * scale), Image.NEAREST)
                x = pad + mi * (SIZE * FRAMES * scale + pad)
                y = pad + si * (SIZE * scale + pad)
                prev.alpha_composite(big, (x, y))
        prev.save(args.preview)
        print(f"preview: {args.preview}")


if __name__ == "__main__":
    main()
