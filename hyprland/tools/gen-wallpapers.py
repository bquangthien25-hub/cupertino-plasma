#!/usr/bin/env python3
"""Tạo bộ hình nền Cupertino (gốc, GPL-3.0 cùng project) theo phong cách macOS.

    python3 tools/gen-wallpapers.py [thư mục ra]      (cần numpy + pillow)

Ba kiểu: "ribbon" (dải lụa uốn lượn, chuyển sắc), "dunes" (lớp đồi xa gần, phối cảnh
không khí), "bloom" (mảng màu loang mềm). Mỗi ảnh 2560×1600, có hạt nhiễu nhẹ để không
bị sọc màu. Toàn bộ là hình học + màu do script này sinh ra — không dùng ảnh của ai.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

W, H = 2560, 1600
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "wallpapers")


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255.0


def lerp(a, b, t):
    return a + (b - a) * t


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def grad(colors, t):
    """Chuyển sắc qua nhiều màu, t trong [0,1] (mảng) → mảng màu (...,3)."""
    t = np.clip(t, 0, 1) * (len(colors) - 1)
    i = np.minimum(t.astype(int), len(colors) - 2)
    f = (t - i)[..., None]
    cs = np.stack([hexc(c) for c in colors])
    return cs[i] * (1 - f) + cs[i + 1] * f


YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
X = XX / W            # 0..1
Y = YY / H            # 0..1
PX = 1.0 / H          # một điểm ảnh theo đơn vị Y


def finish(img, name, blur=0.0, grain=1.6, seed=0):
    rng = np.random.default_rng(seed)
    img = np.clip(img, 0, 1)
    im = Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGB")
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(im).astype(np.float32)
    a += rng.normal(0, grain, a.shape)          # hạt nhiễu: chống sọc dải màu
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".jpg")
    im.save(path, quality=90, optimize=True, progressive=True, subsampling=0)
    print(path)


# ── Kiểu 1: dải lụa ──────────────────────────────────────────────────────────
def ribbon(name, bg, bands, seed, sheen=0.35):
    rng = np.random.default_rng(seed)
    img = grad(bg, Y * 0.9 + X * 0.1)
    n = len(bands)
    for k, cols in enumerate(bands):
        base = 0.18 + 0.68 * (k + 0.5) / n + rng.uniform(-0.04, 0.04)
        f1, f2 = rng.uniform(2.0, 3.6), rng.uniform(4.5, 7.0)
        p1, p2 = rng.uniform(0, 6.28), rng.uniform(0, 6.28)
        a1, a2 = rng.uniform(0.07, 0.13), rng.uniform(0.015, 0.035)
        yc = base + a1 * np.sin(f1 * X * math.pi + p1) + a2 * np.sin(f2 * X * math.pi + p2) - 0.12 * (X - 0.5)
        th = 0.09 + 0.05 * np.sin(rng.uniform(1.5, 3.0) * X * math.pi + rng.uniform(0, 6.28))
        d = (Y - yc) / th                                    # -1 mép trên … 1 mép dưới
        # bóng đổ mềm phía dưới dải
        sh = np.exp(-np.maximum(d - 0.6, 0) ** 2 * 3.5) * smoothstep(-1, 0.2, d) * (1 - smoothstep(0.8, 3.5, d))
        img = img * (1 - 0.28 * sh[..., None])
        cover = smoothstep(-1.0 - 1.5 * PX / th, -1.0 + 1.5 * PX / th, d) * (1 - smoothstep(1.0 - 1.5 * PX / th, 1.0 + 1.5 * PX / th, d))
        col = grad(cols, X * 0.85 + 0.15 * (d * 0.5 + 0.5))
        # khối 3D: sáng ở mép trên (ánh bóng), tối dần xuống mép dưới
        shade = 1.0 + sheen * np.exp(-((d + 0.55) / 0.35) ** 2) - 0.32 * smoothstep(-0.2, 1.0, d)
        col = col * shade[..., None]
        img = img * (1 - cover[..., None]) + col * cover[..., None]
    finish(img, name, blur=1.2, seed=seed)


# ── Kiểu 2: đồi cát ──────────────────────────────────────────────────────────
def dunes(name, sky, layers, seed, haze="#ffffff", sun=None):
    rng = np.random.default_rng(seed)
    img = grad(sky, Y / 0.75)
    if sun is not None:
        sx, sy, sc = sun
        r = np.sqrt(((X - sx) * W / H) ** 2 + (Y - sy) ** 2)
        img = img + hexc(sc) * (np.exp(-(r / 0.05) ** 2) * 0.9 + np.exp(-(r / 0.28) ** 2) * 0.35)[..., None]
    n = len(layers)
    hz = hexc(haze)
    for k, (top, bot) in enumerate(layers):
        depth = k / max(1, n - 1)                            # 0 xa … 1 gần
        base = 0.42 + 0.48 * depth ** 1.1
        f1, p1 = rng.uniform(1.2, 2.6), rng.uniform(0, 6.28)
        f2, p2 = rng.uniform(3.5, 6.0), rng.uniform(0, 6.28)
        a1 = 0.06 * (1 - 0.4 * depth)
        big = base + a1 * np.sin(f1 * X * math.pi + p1) + 0.025 * np.sin(f2 * X * math.pi + p2)
        y = big + 0.006 * np.sin(rng.uniform(11, 17) * X * math.pi + rng.uniform(0, 6.28))
        cover = smoothstep(y - 1.2 * PX, y + 1.2 * PX, Y)
        t = np.clip((Y - y) / 0.35, 0, 1)
        col = lerp(hexc(top), hexc(bot), t[..., None])
        # sườn đồi đón sáng theo dáng đồi lớn (đạo hàm giải tích, không theo gợn nhỏ → không sọc),
        # mạnh ở gần đỉnh rồi nhạt dần xuống chân đồi
        slope = (a1 * f1 * math.pi * np.cos(f1 * X * math.pi + p1)
                 + 0.025 * f2 * math.pi * np.cos(f2 * X * math.pi + p2)) * H / W
        near = np.exp(-np.clip(Y - y, 0, None) / 0.12)
        col = col * (1 + 0.16 * np.tanh(-slope * 1.5) * near)[..., None]
        col = lerp(col, hz, (0.45 * (1 - depth) ** 1.6))     # phối cảnh không khí
        # viền sáng mảnh trên đỉnh
        rim = np.exp(-((Y - y) / (3 * PX)) ** 2) * 0.10
        col = col + rim[..., None]
        img = img * (1 - cover[..., None]) + col * cover[..., None]
    finish(img, name, blur=0.8, seed=seed)


# ── Kiểu 3: màu loang ────────────────────────────────────────────────────────
def bloom(name, base, blobs, seed):
    """Mesh gradient: mỗi màu là một điểm neo, màu ở mỗi điểm ảnh = trung bình có trọng số
    (Gauss) của các điểm neo → phủ kín khung, chuyển sắc mềm như hình nền iOS/macOS."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((H, W, 3), np.float32)
    wsum = np.zeros((H, W), np.float32)
    pts = [(c, rng.uniform(0.05, 0.95), rng.uniform(0.05, 0.95)) for c in blobs]
    pts.append((base, 0.5, 0.5))
    for c, cx, cy in pts:
        s2 = rng.uniform(0.10, 0.18)
        w = np.exp(-(((X - cx) * W / H) ** 2 + (Y - cy) ** 2) / s2) + 1e-4
        acc += hexc(c) * w[..., None]
        wsum += w
    img = acc / wsum[..., None]
    finish(img, name, blur=4, grain=2.0, seed=seed)


# ── Bộ 20 tấm ────────────────────────────────────────────────────────────────
ribbon("01-ribbon-sunrise", ["#ffd9a8", "#ff9f80"],
       [["#ff6a3d", "#ff3d77"], ["#ffb347", "#ff6f61"], ["#ff4f81", "#c837ab"], ["#ffd166", "#ff8c42"]], 11)
ribbon("02-ribbon-midnight", ["#0b1026", "#1a1446"],
       [["#3a1c71", "#d76d77"], ["#4e54c8", "#8f94fb"], ["#6a11cb", "#2575fc"], ["#ff5f6d", "#ffc371"]], 12, sheen=0.5)
ribbon("03-ribbon-ocean", ["#dff3ff", "#a8d8ff"],
       [["#0061ff", "#60efff"], ["#00c6ff", "#0072ff"], ["#43cea2", "#185a9d"], ["#2af598", "#009efd"]], 13)
ribbon("04-ribbon-deepsea", ["#020b1a", "#06223d"],
       [["#0f4c81", "#22c1c3"], ["#1cb5e0", "#000851"], ["#00d2ff", "#3a7bd5"], ["#5ee7df", "#3f51b5"]], 14, sheen=0.5)
ribbon("05-ribbon-orchid", ["#f6e9ff", "#e3c6ff"],
       [["#a855f7", "#ec4899"], ["#c084fc", "#f472b6"], ["#7c3aed", "#db2777"], ["#f0abfc", "#a78bfa"]], 15)
ribbon("06-ribbon-graphite", ["#16171b", "#24262d"],
       [["#4b5563", "#9ca3af"], ["#6b7280", "#d1d5db"], ["#374151", "#6b7280"], ["#9ca3af", "#e5e7eb"]], 16, sheen=0.55)
ribbon("07-ribbon-lime", ["#f2ffe6", "#d4f7c5"],
       [["#16a34a", "#a3e635"], ["#22c55e", "#facc15"], ["#0d9488", "#84cc16"], ["#4ade80", "#14b8a6"]], 17)

dunes("08-dunes-golden-hour", ["#f8c291", "#f6b26b", "#ffe5b4"],
      [("#e58e5a", "#c0583a"), ("#d4693f", "#a8462e"), ("#b9502f", "#7f3122"), ("#8f3a24", "#4d1d14")], 21,
      haze="#ffd6a5", sun=(0.7, 0.36, "#fff3c4"))
dunes("09-dunes-dusk", ["#2b1055", "#7597de", "#f6a5c0"],
      [("#6d5a9e", "#463774"), ("#57458a", "#33265a"), ("#3e2f6b", "#221846"), ("#271c48", "#120c27")], 22,
      haze="#c3a6e0", sun=(0.3, 0.42, "#ffd1dc"))
dunes("10-dunes-coast", ["#bfe9ff", "#e8f7ff", "#ffffff"],
      [("#7fb3d5", "#5d8fb0"), ("#4f8db5", "#2f6690"), ("#2f6f8f", "#1b4965"), ("#1b4965", "#0b2a3c")], 23,
      haze="#e6f4ff")
dunes("11-dunes-night", ["#050816", "#0f1b3d", "#1f2f5c"],
      [("#24345e", "#152242"), ("#1b294d", "#0f1a35"), ("#121d39", "#0a1226"), ("#0a1226", "#04070f")], 24,
      haze="#2a3d6e", sun=(0.78, 0.22, "#e8eefc"))
dunes("12-dunes-desert", ["#ffe8cc", "#ffd8a8", "#fff4e6"],
      [("#f4b183", "#e08e5b"), ("#e8955f", "#c96f3f"), ("#d1773f", "#a4532a"), ("#b05d2c", "#6e3417")], 25,
      haze="#ffe3c2")
dunes("13-dunes-meadow", ["#c9f0ff", "#e9fbff", "#fffbea"],
      [("#9bc99a", "#6fa36e"), ("#78b06f", "#4f8a4c"), ("#5a9353", "#3b6d38"), ("#3f7038", "#21401e")], 26,
      haze="#e3f6ec", sun=(0.25, 0.28, "#fffbe0"))
dunes("14-dunes-rose", ["#ffd1dc", "#ffe4e9", "#fff5f7"],
      [("#f4a7b9", "#e07a95"), ("#e88aa3", "#c45c7b"), ("#cf6b8a", "#9b4462"), ("#a84e6c", "#5e2539")], 27,
      haze="#ffe0e8")

bloom("15-bloom-aurora", "#081226", ["#1fd1a5", "#2b6cff", "#8a2be2", "#14b8a6", "#0ea5e9"], 31)
bloom("16-bloom-peach", "#fff1e6", ["#ffb4a2", "#ffcdb2", "#e5989b", "#fec89a", "#f8edeb"], 32)
bloom("17-bloom-violet", "#120a24", ["#7c3aed", "#db2777", "#4f46e5", "#a21caf", "#f97316"], 33)
bloom("18-bloom-sky", "#eef6ff", ["#93c5fd", "#c4b5fd", "#a5f3fc", "#bfdbfe", "#fbcfe8"], 34)
bloom("19-bloom-ember", "#1a0a06", ["#ea580c", "#dc2626", "#f59e0b", "#9a3412", "#be123c"], 35)
bloom("20-bloom-mint", "#effcf6", ["#6ee7b7", "#a7f3d0", "#67e8f9", "#bef264", "#99f6e4"], 36)
