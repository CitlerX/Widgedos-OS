#!/usr/bin/env python3
"""Draws all Widgdows OS artwork from scratch: the red vinyl logo, wallpapers, the boot menu picture,
the boot animation (Plymouth) and the installer pictures.  Run:  python3 tools/make-art.py
Needs: pip install cairocffi   (and the Inter font for the text, falls back to Sans)."""
import math, os, cairocffi as cairo

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARE = os.path.join(ROOT, 'rootfs', 'usr', 'share')
OSDIR = os.path.join(SHARE, 'widgdows-os')
RED, RED_DARK, CREAM = (0.56, 0.10, 0.13), (0.33, 0.04, 0.07), (0.94, 0.88, 0.76)
FONT = 'Inter'


def out(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def vinyl(c, cx, cy, R, sheen=math.radians(-35), label=True):
    """The Widgdows logo: a red vinyl record with a cream label and a W."""
    c.save()
    # soft shadow
    g = cairo.RadialGradient(cx, cy + R * 0.04, R * 0.9, cx, cy + R * 0.04, R * 1.12)
    g.add_color_stop_rgba(0, 0, 0, 0, 0.55); g.add_color_stop_rgba(1, 0, 0, 0, 0)
    c.set_source(g); c.arc(cx, cy + R * 0.04, R * 1.12, 0, 2 * math.pi); c.fill()
    # disc
    g = cairo.RadialGradient(cx - R * 0.2, cy - R * 0.25, R * 0.1, cx, cy, R)
    g.add_color_stop_rgb(0, 0.66, 0.13, 0.17); g.add_color_stop_rgb(0.6, *RED); g.add_color_stop_rgb(1, *RED_DARK)
    c.set_source(g); c.arc(cx, cy, R, 0, 2 * math.pi); c.fill()
    # grooves
    c.set_line_width(max(0.6, R / 650))
    n = int(max(30, R / 5))
    for i in range(n):
        r = R * (0.36 + 0.6 * i / n)
        c.set_source_rgba(0, 0, 0, 0.16 if i % 2 else 0.07); c.arc(cx, cy, r, 0, 2 * math.pi); c.stroke()
    for r, a in ((0.55, 0.22), (0.78, 0.2)):  # track gaps
        c.set_source_rgba(0, 0, 0, a); c.set_line_width(R / 140); c.arc(cx, cy, R * r, 0, 2 * math.pi); c.stroke()
    # sheen: two light wedges on opposite sides
    for base in (sheen, sheen + math.pi):
        for k, (w, a) in enumerate(((0.32, 0.03), (0.18, 0.04), (0.07, 0.055))):
            c.move_to(cx, cy); c.arc(cx, cy, R * 0.985, base - w, base + w); c.close_path()
            c.set_source_rgba(1, 1, 1, a); c.fill()
    # rim
    c.set_line_width(R / 70); c.set_source_rgba(0.18, 0.02, 0.04, 0.9); c.arc(cx, cy, R * 0.993, 0, 2 * math.pi); c.stroke()
    if label:
        lr = R * 0.33
        g = cairo.RadialGradient(cx - lr * 0.3, cy - lr * 0.3, lr * 0.1, cx, cy, lr)
        g.add_color_stop_rgb(0, 0.98, 0.94, 0.85); g.add_color_stop_rgb(1, *CREAM)
        c.set_source(g); c.arc(cx, cy, lr, 0, 2 * math.pi); c.fill()
        c.set_source_rgba(*RED, 0.55); c.set_line_width(lr / 30); c.arc(cx, cy, lr * 0.9, 0, 2 * math.pi); c.stroke()
        c.select_font_face(FONT, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(lr * 1.15)
        x0, y0, tw, th, _, _ = c.text_extents('W')
        c.set_source_rgb(*RED_DARK); c.move_to(cx - tw / 2 - x0, cy - th / 2 - y0); c.show_text('W')
    c.restore()


def backdrop(c, W, H):
    g = cairo.LinearGradient(0, 0, W, H)
    g.add_color_stop_rgb(0, 0.035, 0.035, 0.05); g.add_color_stop_rgb(1, 0.085, 0.025, 0.04)
    c.set_source(g); c.paint()
    for gx, gy, gr, a in ((0.74, 0.6, 0.75, 0.42), (0.12, 0.1, 0.5, 0.14)):
        g = cairo.RadialGradient(W * gx, H * gy, 0, W * gx, H * gy, H * gr)
        g.add_color_stop_rgba(0, 0.62, 0.08, 0.14, a); g.add_color_stop_rgba(1, 0.62, 0.08, 0.14, 0)
        c.set_source(g); c.paint()


def title(c, x, y, size, text='Widgdows OS', align='left', alpha=1):
    c.select_font_face(FONT, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(size)
    x0, y0, tw, th, _, _ = c.text_extents(text)
    if align == 'center': x -= tw / 2 + x0
    c.set_source_rgba(1, 1, 1, alpha); c.move_to(x, y); c.show_text(text)


def wallpaper(W, H, path):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s)
    backdrop(c, W, H); vinyl(c, W * 0.76, H * 0.64, H * 0.56)
    s.write_to_png(out(path))


def splash(path, W=1920, H=1080):  # boot menu (GRUB + syslinux)
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s)
    backdrop(c, W, H); vinyl(c, W * 0.8, H * 0.7, H * 0.42)
    title(c, W * 0.06, H * 0.14, H * 0.06); title(c, W * 0.06, H * 0.19, H * 0.022, 'Live / Install', alpha=0.6)
    s.write_to_png(out(path))


def image(W, H, draw, path, fmt=cairo.FORMAT_ARGB32):
    s = cairo.ImageSurface(fmt, W, H); c = cairo.Context(s); draw(c); s.write_to_png(out(path))


if __name__ == '__main__':
    wp = os.path.join(SHARE, 'wallpapers', 'Widgdows', 'contents', 'images')
    for w, h in ((3840, 2160), (2560, 1440), (1920, 1080), (2560, 1600)):
        wallpaper(w, h, os.path.join(wp, f'{w}x{h}.png'))
    image(1080, 1920, lambda c: (backdrop(c, 1080, 1920), vinyl(c, 540, 1180, 470)), os.path.join(wp, '1080x1920.png'), cairo.FORMAT_RGB24)  # portrait screens
    for p in (os.path.join(OSDIR, 'widgdows-os.png'), os.path.join(SHARE, 'icons', 'hicolor', '512x512', 'apps', 'widgdows-os.png')):
        image(512, 512, lambda c: vinyl(c, 256, 256, 236), p)
    # installer (Calamares)
    cal = os.path.join(OSDIR, 'calamares')
    image(256, 256, lambda c: vinyl(c, 128, 128, 118), os.path.join(cal, 'logo.png'))
    image(128, 128, lambda c: vinyl(c, 64, 64, 59), os.path.join(cal, 'icon.png'))
    def welcome(c):
        backdrop(c, 900, 300); vinyl(c, 160, 150, 120); title(c, 320, 165, 64); title(c, 322, 210, 22, 'The desktop you design yourself', alpha=0.65)
    image(900, 300, welcome, os.path.join(cal, 'welcome.png'))
    # boot animation (Plymouth two-step): the sheen turns round the record
    ply = os.path.join(SHARE, 'plymouth', 'themes', 'widgdows')
    for i in range(36):
        image(128, 128, lambda c: vinyl(c, 64, 64, 60, sheen=math.radians(-35 + i * 10)), os.path.join(ply, f'throbber-{i + 1:04d}.png'))
    def rounded(c, w, h, r, rgba):
        c.new_sub_path(); c.arc(w - r, r, r, -math.pi / 2, 0); c.arc(w - r, h - r, r, 0, math.pi / 2); c.arc(r, h - r, r, math.pi / 2, math.pi); c.arc(r, r, r, math.pi, 1.5 * math.pi); c.close_path()
        c.set_source_rgba(*rgba); c.fill()
    image(360, 120, lambda c: rounded(c, 360, 120, 18, (0.1, 0.1, 0.12, 0.9)), os.path.join(ply, 'box.png'))
    image(300, 40, lambda c: rounded(c, 300, 40, 10, (1, 1, 1, 0.12)), os.path.join(ply, 'entry.png'))
    image(16, 16, lambda c: (c.arc(8, 8, 6, 0, 2 * math.pi), c.set_source_rgb(1, 1, 1), c.fill()), os.path.join(ply, 'bullet.png'))
    def lock(c):
        c.set_source_rgb(*CREAM); c.set_line_width(4); c.arc(20, 18, 9, math.pi, 0); c.stroke(); rounded_body = (8, 18, 24, 18)
        c.rectangle(*rounded_body); c.fill()
    image(40, 40, lock, os.path.join(ply, 'lock.png'))
    # boot menu pictures for the live ISO
    splash(os.path.join(ROOT, 'boot', 'splash.png'))
    from PIL import Image  # previews for Plasma's theme picker
    lnf = os.path.join(SHARE, 'plasma', 'look-and-feel', 'org.widgdows.desktop', 'contents', 'previews'); os.makedirs(lnf, exist_ok=True)
    im = Image.open(os.path.join(wp, '1920x1080.png')); im.resize((640, 360)).save(os.path.join(lnf, 'preview.png')); im.convert('RGB').resize((1280, 720)).save(os.path.join(lnf, 'fullscreenpreview.jpg'), quality=88)
    print('artwork written')
