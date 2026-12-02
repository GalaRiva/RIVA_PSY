#!/usr/bin/env python3
"""Builds the course step covers from the supplied square art, without cropping it.

For every (source image -> cover name) pair it writes
  assets/images/audio_covers/<name>.jpg   600x600, the whole picture scaled down
  assets/images/step_covers/<name>.jpg    1200x600: sharp picture on the right
                                          (feathered edges), a darkened blur of the
                                          same picture on the left for white text.

  python3 tools/make_course_covers.py
"""
import os
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw

SRC = "/Users/galinaegorova/Documents/Приложение/IZO/IZO расставание"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SQ = os.path.join(ROOT, "assets/images/audio_covers")
WIDE = os.path.join(ROOT, "assets/images/step_covers")

# source file suffix (the _N index of the Midjourney grid + prompt id) -> cover name
MAP = {
    "7a94cabf-60d3-47b5-a98b-a1bb50d3d6a1_0": "program_return_compassion",
    "7a94cabf-60d3-47b5-a98b-a1bb50d3d6a1_1": "program_return_urge",
    "7a94cabf-60d3-47b5-a98b-a1bb50d3d6a1_2": "program_return_life",
    "696d5a41-4596-420a-8e1b-917bef2dde2f_1": "program_return_loss",
    "696d5a41-4596-420a-8e1b-917bef2dde2f_2": "program_return_wave",
    "696d5a41-4596-420a-8e1b-917bef2dde2f_3": "program_return_night",
    "c391d79d-4d9a-4d17-9fa5-ccdf7114ec99_3": "program_return_take_back",
    "4d3226f0-88b0-4024-8718-ef3fda96a2ea_0": "program_return_future",
    "4d3226f0-88b0-4024-8718-ef3fda96a2ea_1": "program_return_thoughts",
    "4d3226f0-88b0-4024-8718-ef3fda96a2ea_2": "program_return_control",
    "4d3226f0-88b0-4024-8718-ef3fda96a2ea_3": "program_return_jealousy",
    "20b604f0-dfc2-43a7-9f78-0b31f80ad111_0": "program_return_direct",
    "20b604f0-dfc2-43a7-9f78-0b31f80ad111_1": "program_return_intimacy",
    "20b604f0-dfc2-43a7-9f78-0b31f80ad111_3": "program_return_meeting",
    "57f8363f-e7b6-420a-9498-6ab7598a6250_0": "program_return_worth",
    "57f8363f-e7b6-420a-9498-6ab7598a6250_2": "program_return_traits",
    "57f8363f-e7b6-420a-9498-6ab7598a6250_3": "program_return_invested",
}


def find(suffix):
    for f in os.listdir(SRC):
        if f.endswith(suffix + ".png"):
            return os.path.join(SRC, f)
    raise SystemExit("missing source: " + suffix)


def feather_mask(w, h, left, right):
    """Alpha mask: soft on the left and right edges so the sharp picture
    dissolves into the blurred background instead of ending at a seam."""
    m = Image.new("L", (w, h), 255)
    d = ImageDraw.Draw(m)
    for i in range(left):
        d.line([(i, 0), (i, h)], fill=int(255 * (i / left) ** 1.6))
    for i in range(right):
        d.line([(w - 1 - i, 0), (w - 1 - i, h)], fill=int(255 * (i / right) ** 1.6))
    return m.filter(ImageFilter.GaussianBlur(4))


# covers whose picture is light (would make the text area grey): dim the
# blurred background more
LIGHT = {"program_return_take_back": 0.55}


def wide(img, name):
    W, H, S = 1200, 600, 600
    # background: the same picture, stretched to fill and heavily blurred
    bg = img.resize((W, W), Image.LANCZOS).crop((0, (W - H) // 2, W, (W - H) // 2 + H))
    bg = bg.filter(ImageFilter.GaussianBlur(55))
    k = LIGHT.get(name)
    if k:
        bg = ImageEnhance.Brightness(bg).enhance(k)
    # dark toward the left edge (never at the picture) so white text reads
    shade = Image.new("L", (W, H))
    sd = ImageDraw.Draw(shade)
    for x in range(W):
        t = max(0.0, 1 - x / 700)
        sd.line([(x, 0), (x, H)], fill=int(215 * t ** 1.3))
    bg = Image.composite(Image.new("RGB", (W, H), (5, 12, 16)), bg, shade)
    sq = img.resize((S, S), Image.LANCZOS)
    bg.paste(sq, (580, 0), feather_mask(S, S, 150, 90))
    return bg


def main():
    for suffix, name in MAP.items():
        im = Image.open(find(suffix)).convert("RGB")
        sq = im.resize((600, 600), Image.LANCZOS)
        sq.save(os.path.join(SQ, name + ".jpg"), quality=88, optimize=True, progressive=True)
        wide(im, name).save(os.path.join(WIDE, name + ".jpg"), quality=86, optimize=True, progressive=True)
        print("wrote", name)


if __name__ == "__main__":
    main()
