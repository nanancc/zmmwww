# -*- coding: utf-8 -*-
"""生成双场景轮播所需的 4 张中性占位图（无人物，仅渐变/几何/文字）。"""
import math
import os
from PIL import Image, ImageDraw, ImageFont

SIZE = 1254
OUT = os.path.join(os.path.dirname(__file__), "..", "glass-reveal", "assets")
FONT = "C:/Windows/Fonts/msyh.ttc"


def font(size):
    return ImageFont.truetype(FONT, size)


def gradient(c1, c2, angle_deg=135):
    """对角线性渐变。"""
    img = Image.new("RGB", (SIZE, SIZE), c1)
    px = img.load()
    rad = math.radians(angle_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    # 投影范围归一化
    denom = dx * (SIZE - 1) + dy * (SIZE - 1)
    for y in range(SIZE):
        for x in range(SIZE):
            t = (dx * x + dy * y) / denom
            t = max(0.0, min(1.0, t))
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img


def add_shapes(img, seed, kind):
    """叠加半透明几何装饰，表层用圆形，隐藏层用方块，便于肉眼区分。"""
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    palette = [(255, 255, 255, 38), (255, 255, 255, 24), (0, 0, 0, 26)]
    positions = [
        (180, 220, 150), (980, 300, 210), (760, 980, 170),
        (260, 880, 120), (1080, 820, 96), (560, 520, 72),
    ]
    for i, (cx, cy, r) in enumerate(positions):
        col = palette[(i + seed) % len(palette)]
        if kind == "circle":
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=col)
        else:
            d.rounded_rectangle((cx - r, cy - r, cx + r, cy + r), radius=28, fill=col)
    return Image.alpha_composite(img.convert("RGBA"), layer)


def add_text(img, numeral, title, sub, replace_hint):
    d = ImageDraw.Draw(img)
    f_num = font(210)
    f_title = font(72)
    f_sub = font(40)
    f_hint = font(32)
    # 大号序号（半透明白）
    d.text((72, 40), numeral, font=f_num, fill=(255, 255, 255, 70))
    # 居中标题组
    def centered(y, text, f, fill):
        bbox = d.textbbox((0, 0), text, font=f)
        w = bbox[2] - bbox[0]
        d.text(((SIZE - w) / 2, y), text, font=f, fill=fill)
    centered(470, title, f_title, (255, 255, 255, 245))
    centered(580, sub, f_sub, (255, 255, 255, 215))
    # 底部替换说明条
    hint = replace_hint
    bbox = d.textbbox((0, 0), hint, font=f_hint)
    w = bbox[2] - bbox[0]
    pad = 26
    x0 = (SIZE - w) / 2 - pad
    x1 = (SIZE + w) / 2 + pad
    y0, y1 = 1110, 1182
    d.rounded_rectangle((x0, y0, x1, y1), radius=36, fill=(0, 0, 0, 90))
    d.text(((SIZE - w) / 2, y0 + 12), hint, font=f_hint, fill=(255, 255, 255, 230))
    return img


def make(name, c1, c2, seed, kind, numeral, title, sub, hint):
    img = gradient(c1, c2)
    img = add_shapes(img, seed, kind)
    img = add_text(img, numeral, title, sub, hint)
    path = os.path.normpath(os.path.join(OUT, name))
    img.convert("RGB").save(path, "PNG")
    print("saved", path)


make(
    "scene1-bg.png", (64, 108, 222), (92, 62, 178), 0, "circle",
    "01", "场景一 · 表层占位图", "默认显示的背景画面",
    "替换文件：assets/scene1-bg.png",
)
make(
    "scene1-hidden.png", (232, 138, 66), (206, 74, 126), 1, "square",
    "01", "场景一 · 隐藏层占位图", "仅透过镜片可见的画面",
    "替换文件：assets/scene1-hidden.png",
)
make(
    "scene2-bg.png", (34, 150, 142), (56, 178, 118), 2, "circle",
    "02", "场景二 · 表层占位图", "默认显示的背景画面",
    "替换文件：assets/scene2-bg.png",
)
make(
    "scene2-hidden.png", (122, 74, 204), (196, 78, 190), 3, "square",
    "02", "场景二 · 隐藏层占位图", "仅透过镜片可见的画面",
    "替换文件：assets/scene2-hidden.png",
)
print("done")
