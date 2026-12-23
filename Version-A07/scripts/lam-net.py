#!/usr/bin/env python3
"""Phóng to và làm nét ảnh đã tách nền (WebP/PNG trong suốt), giữ nguyên viền trắng và nền trong suốt.

  python lam-net.py vao.webp ra.webp [--x 2] [--sharp 0.9]

--x: hệ số phóng (mặc định 2, Lanczos). --sharp: độ làm nét 0-2 (mặc định 0.9, chỉ làm nét phần màu, không đụng kênh trong suốt).
Đây là phóng to bằng toán học, không thêm chi tiết mới: ảnh đỡ bị nhòe khi trình duyệt tự kéo giãn,
nhưng không thay được ảnh gốc độ phân giải cao.
"""
import argparse
import numpy as np
from PIL import Image, ImageFilter

p = argparse.ArgumentParser()
p.add_argument("src"); p.add_argument("out")
p.add_argument("--x", type=float, default=2); p.add_argument("--sharp", type=float, default=.9)
o = p.parse_args()
im = Image.open(o.src).convert("RGBA")
w, h = round(im.width * o.x), round(im.height * o.x)
r, g, b, a = im.split()
# phóng màu trên nền đã nhân alpha để viền không bị ám đen
arr = np.array(im).astype(np.float32); al = arr[..., 3:4] / 255
pre = Image.fromarray((arr[..., :3] * al).astype(np.uint8))
pre = pre.resize((w, h), Image.LANCZOS)
A = a.resize((w, h), Image.LANCZOS)
al2 = np.array(A).astype(np.float32)[..., None] / 255
rgb = np.array(pre).astype(np.float32) / np.maximum(al2, 1e-3)
rgb = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
rgb = rgb.filter(ImageFilter.UnsharpMask(radius=1.4, percent=int(120 * o.sharp), threshold=2))
out = Image.merge("RGBA", (*rgb.split(), A))
out.save(o.out, quality=90, method=6)
print("Đã lưu", o.out, out.size)
