# Đổi tone ảnh webp của mẫu A07 sang đỏ (thẻ xanh, bì thư hồng, dấu niêm phong, trang trí).
# Chạy sau khi build:  python patch.py <output/.../public/index.html>
import sys, re, io, base64
import numpy as np
from PIL import Image
import colorsys

def recolor(im):
    im = im.convert('RGBA'); a = np.array(im).astype(np.float32) / 255
    rgb = a[..., :3]; mx = rgb.max(-1); mn = rgb.min(-1); d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0); v = mx
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.zeros_like(mx)
    dd = np.maximum(d, 1e-6)
    h = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) * 60
    blue = (h >= 185) & (h <= 255) & (s > .05)
    pink = ((h >= 335) | (h <= 22)) & (s > .07) & (s < .5) & (v > .78)
    # xanh -> đỏ thẫm
    nh = np.where(blue | pink, 352.0, h)
    ns = np.where(blue, np.clip(s * 5.0, 0, .86), np.where(pink, np.clip(s * 2.6, 0, .8), s))
    nv = np.where(blue, v * .72, np.where(pink, v * .76, v))
    # hsv -> rgb
    H = (nh % 360) / 60; C = nv * ns; X = C * (1 - np.abs(H % 2 - 1)); m = nv - C
    z = np.zeros_like(H)
    idx = H.astype(int) % 6
    R = np.choose(idx, [C, X, z, z, X, C]); G = np.choose(idx, [X, C, C, X, z, z]); B = np.choose(idx, [z, z, X, C, C, X])
    out = np.stack([R + m, G + m, B + m, a[..., 3]], -1)
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), 'RGBA')

p = sys.argv[1]
s = open(p, 'rb').read().decode('utf8')
n = 0
def sub(m):
    global n
    raw = base64.b64decode(m.group(2))
    try:
        im = Image.open(io.BytesIO(raw))
    except Exception:
        return m.group(0)
    if im.width < 40: return m.group(0)
    buf = io.BytesIO(); recolor(im).save(buf, 'WEBP', quality=88, method=4)
    n += 1
    return m.group(1) + base64.b64encode(buf.getvalue()).decode()
# chỉ ảnh webp trang trí (img.deco) và lớp scrapbook trong SVG, không đụng ảnh khách (jpeg/png) và nhạc
s = re.sub(r'(<image href="data:image/webp;base64,)([A-Za-z0-9+/=]+)(?=" width="736")', sub, s)
s = re.sub(r'(<img class="deco" alt="" src="data:image/webp;base64,)([A-Za-z0-9+/=]+)', sub, s)
assert n >= 2, n
open(p, 'wb').write(s.encode('utf8')); print('patch ngochanthaibinh OK', n, 'anh')
