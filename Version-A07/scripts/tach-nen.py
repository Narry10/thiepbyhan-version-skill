#!/usr/bin/env python3
"""Tách nền ảnh chụp phông trơn (hoặc dùng ảnh PNG/WebP đã tách sẵn), thêm viền trắng kiểu sticker.

  python3 cutout.py anh.png out.webp [--bottom 0.85] [--keep "x,y x,y x,y"] [--drop "x,y x,y x,y"] [--border 13]

--bottom: giữ phần trên của ảnh (0-1). --keep / --drop: đa giác (pixel ảnh gốc) buộc giữ / buộc bỏ,
dùng khi áo trắng bị mất hoặc nền còn sót; lặp lại được nhiều lần.
Cần: pip install opencv-python-headless pillow numpy "rembg[cpu]"   (rembg tải model u2net_human_seg ~170 MB lần đầu)
"""
import argparse
import cv2, numpy as np
from PIL import Image, ImageOps

p = argparse.ArgumentParser()
p.add_argument("src"); p.add_argument("out")
p.add_argument("--bottom", type=float, default=.88); p.add_argument("--border", type=int, default=13)
p.add_argument("--max", default="520x800", help="khung tối đa của ảnh kết quả, dạng RỘNGxCAO (mặc định 520x800)")
p.add_argument("--grabcut", action="store_true", help="không dùng AI, tách bằng grabCut (chỉ hợp ảnh phông trơn)")
p.add_argument("--keep", action="append", default=[]); p.add_argument("--drop", action="append", default=[])
o = p.parse_args()
src = ImageOps.exif_transpose(Image.open(o.src))
rgba = src.convert("RGBA"); al0 = rgba.split()[3]
# ảnh đã tách nền sẵn (PNG/WebP trong suốt): dùng luôn kênh trong suốt, chỉ thêm viền trắng
co_alpha = (np.array(al0) < 250).mean() > .02
im = rgba.convert("RGB")
z = min(1, 1300 / max(im.size)); im = im.resize((round(im.width * z), round(im.height * z)), 3)
a = cv2.cvtColor(np.array(im), cv2.COLOR_RGB2BGR); H, W = a.shape[:2]

def lon_nhat(k):
    n, l, s, _ = cv2.connectedComponentsWithStats(k)
    return (l == 1 + s[1:, 4].argmax()).astype(np.uint8) * 255

def ai():
    """Tách người bằng rembg (model u2net_human_seg: giữ đủ tay chân, hợp ảnh nền rối). Lỗi/chưa cài thì trả None."""
    if o.grabcut: return None
    try:
        from rembg import remove, new_session
        g = Image.fromarray(cv2.cvtColor(a, cv2.COLOR_BGR2RGB))
        up = 3 if max(g.size) < 700 else 1  # ảnh nhỏ: phóng to cho model nhìn rõ tay
        if up > 1: g = g.resize((g.width * up, g.height * up), 1)
        al = np.array(remove(g, session=new_session("u2net_human_seg")))[..., 3]
        return cv2.resize(al, (W, H), interpolation=cv2.INTER_AREA)
    except Exception as e:
        print("CHÚ Ý: không dùng được rembg (" + str(e)[:80] + "), chuyển sang grabCut"); return None

ai_alpha = None if co_alpha else ai()
if co_alpha:
    k = lon_nhat((np.array(al0.resize(im.size, 3)) > 127).astype(np.uint8) * 255)
elif ai_alpha is not None:
    for s_ in o.keep: cv2.fillPoly(ai_alpha, [(np.array([[float(v) for v in q.split(",")] for q in s_.split()]) * z).astype(np.int32)], 255)
    for s_ in o.drop: cv2.fillPoly(ai_alpha, [(np.array([[float(v) for v in q.split(",")] for q in s_.split()]) * z).astype(np.int32)], 0)
    k = lon_nhat((ai_alpha > 127).astype(np.uint8) * 255)
else:
    f = a.astype(np.float32); yy, xx = np.mgrid[0:H, 0:W] / np.float32(1000)
    X = np.stack([np.ones_like(xx), xx, yy, xx * yy, xx**2, yy**2], -1)
    # mẫu nền: dải trên cùng và hai bên, loại dần điểm lệch màu
    b = np.zeros((H, W), bool); b[:H // 20] = 1; b[:H * 4 // 5, :W // 30] = 1; b[:H * 4 // 5, -(W // 30):] = 1
    for _ in range(4):
        co = [np.linalg.lstsq(X[b], f[..., c][b], rcond=None)[0] for c in range(3)]
        d = np.abs(f - np.stack([X @ c for c in co], -1)).max(2); b &= d < 25
    m = np.full((H, W), cv2.GC_PR_BGD, np.uint8); m[d > 22] = cv2.GC_PR_FGD; m[d > 70] = cv2.GC_FGD; m[b] = cv2.GC_BGD
    def poly(s): return (np.array([[float(v) for v in q.split(",")] for q in s.split()]) * z).astype(np.int32)
    for s_ in o.keep: cv2.fillPoly(m, [poly(s_)], cv2.GC_FGD)
    for s_ in o.drop: cv2.fillPoly(m, [poly(s_)], cv2.GC_BGD)
    cv2.grabCut(a, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
    k = lon_nhat(((m == 1) | (m == 3)).astype(np.uint8) * 255)
    n, l, s, _ = cv2.connectedComponentsWithStats(255 - k)
    for i in range(1, n):
        if s[i, 4] < W * H * .0015: k[l == i] = 255
k = np.clip((cv2.GaussianBlur(k, (5, 5), 0).astype(int) - 100) * 2.2, 0, 255).astype(np.uint8)
B = o.border; P = B * 2; E = lambda r: cv2.getStructuringElement(2, (2 * r + 1, 2 * r + 1))
A = cv2.copyMakeBorder(a, P, 0, P, P, cv2.BORDER_REPLICATE); K = cv2.copyMakeBorder(k, P, 0, P, P, cv2.BORDER_CONSTANT, value=0)
O = cv2.GaussianBlur(cv2.dilate(cv2.morphologyEx(K, cv2.MORPH_CLOSE, E(12)), E(B)), (5, 5), 0) if B else K
al = K[..., None] / 255.0
r = np.dstack([(A * al + 255 * (1 - al)).astype(np.uint8), O])[: P + round(H * o.bottom)]
x = np.where(r[..., 3].max(0) > 0)[0]; y = np.where(r[..., 3].max(1) > 0)[0]
r = cv2.cvtColor(r[y[0]:, x[0]:x[-1] + 1], cv2.COLOR_BGRA2RGBA); i = Image.fromarray(r); i.thumbnail(tuple(int(v) for v in o.max.lower().split("x")))
i.save(o.out, quality=88, method=6)
pv = Image.new("RGB", i.size, (120, 170, 140)); pv.paste(i, (0, 0), i); pv.save(o.out + ".preview.png")
print("Đã lưu", o.out, i.size, "- mở", o.out + ".preview.png", "để kiểm tra viền")
