#!/usr/bin/env python3
"""Widgdows OS (Hyprland) wallpaper: soft white shapes seen through fluted (ribbed) glass, in black and white.
Run: python3 hypr/tools/make-wallpaper.py   (needs numpy and opencv-python)"""
import os, numpy as np, cv2

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'wallpapers')
rng = np.random.default_rng(7)

def render(W, H):
    s = H / 1440
    img = np.zeros((H, W), np.float32)
    # soft white shapes: a loose flower of overlapping blobs, off to the right
    cx, cy = W * 0.6, H * 0.52
    for k in range(6):
        a = k / 6 * 2 * np.pi + 0.4
        x, y = cx + np.cos(a) * 330 * s, cy + np.sin(a) * 300 * s
        cv2.ellipse(img, (int(x), int(y)), (int(250 * s), int(170 * s)), np.degrees(a), 0, 360, 0.9, -1)
    cv2.circle(img, (int(W * 0.22), int(H * 0.8)), int(260 * s), 0.55, -1)
    cv2.circle(img, (int(W * 0.9), int(H * 0.12)), int(200 * s), 0.35, -1)
    img = cv2.GaussianBlur(img, (0, 0), 70 * s) ** 1.4  # very soft, like out of focus
    # fluted glass: each vertical rib shows a squeezed, shifted slice of what is behind it
    rib = max(8, int(26 * s))
    xs = np.arange(W, dtype=np.float32)
    u = (xs % rib) / rib
    base = xs - xs % rib
    src_x = base + rib * (0.5 + (u - 0.5) * 0.28) + np.sin(base / rib * 0.9) * rib * 2.2
    map_x = np.tile(src_x, (H, 1))
    map_y = np.tile(np.arange(H, dtype=np.float32)[:, None], (1, W))
    glass = cv2.remap(img, map_x, map_y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    shade = 0.78 + 0.22 * np.sin(u * np.pi) ** 0.6           # darker at the edge of each rib
    hi = np.exp(-((u - 0.18) / 0.05) ** 2) * 0.08            # thin light line on each rib
    out = glass * shade[None, :] + hi[None, :] * (0.25 + glass)
    out = cv2.GaussianBlur(out, (0, 0), 0.7 * s)
    out += rng.normal(0, 0.012, out.shape).astype(np.float32)  # film grain
    out = np.clip(out * 0.85 + 0.03, 0, 1)
    return (out * 255).astype(np.uint8)

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    big = render(3840, 2160)
    cv2.imwrite(os.path.join(OUT, 'widgdows-glass-3840x2160.png'), big)
    for w, h in ((2560, 1440), (1920, 1080)):
        cv2.imwrite(os.path.join(OUT, f'widgdows-glass-{w}x{h}.png'), cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA))
    cv2.imwrite(os.path.join(OUT, 'widgdows-glass-1080x1920.png'), render(1080, 1920))
    # frosted copy for the liquid glass cards: they bend this picture at their edges
    cv2.imwrite(os.path.join(OUT, 'widgdows-glass-frost.png'), cv2.GaussianBlur(cv2.resize(big, (1920, 1080), interpolation=cv2.INTER_AREA), (0, 0), 22))
    print('wallpapers written to', OUT)
