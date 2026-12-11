"""Shared drawing helpers: supersampled vector-ish painting with pillow shading + bold outlines."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 4  # supersample

def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)

def shade(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))), max(0, min(255, int(c[2] * f))), 255)

def new(w, h):
    return Image.new('RGBA', (int(w * S), int(h * S)), (0, 0, 0, 0))

class D:
    """Draw in final-pixel coordinates onto a supersampled image."""
    def __init__(s, im):
        s.im = im
        s.d = ImageDraw.Draw(im)
    def ell(s, cx, cy, rx, ry, fill):
        s.d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=fill)
    def poly(s, pts, fill):
        s.d.polygon([(x * S, y * S) for x, y in pts], fill=fill)
    def rr(s, x0, y0, x1, y1, r, fill):
        s.d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=r * S, fill=fill)
    def line(s, pts, w, fill):
        pp = [(x * S, y * S) for x, y in pts]
        s.d.line(pp, width=max(1, int(w * S)), fill=fill, joint='curve')
        r = w * S / 2
        for (x, y) in (pp[0], pp[-1]):
            s.d.ellipse([x - r, y - r, x + r, y + r], fill=fill)
    def arc(s, cx, cy, rx, ry, a0, a1, w, fill):
        s.d.arc([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], a0, a1, fill=fill, width=max(1, int(w * S)))

def finish(im, w, h, ol=(24, 14, 34), ow=2.2, gain=1.0, blur=5.0, detail=None, rim=None):
    """Pillow-shade the flat colours by alpha height-map, add bold outline, add detail layer, downsample."""
    arr = np.asarray(im).astype(np.float32) / 255.0
    a = arr[..., 3]
    hm = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur * S))).astype(np.float32) / 255.0
    gy, gx = np.gradient(hm)
    lam = (0.6 * gx + 0.8 * gy) * blur * S * 2.4 * gain
    # soft vertical ambient: darker toward bottom of silhouette
    H = a.shape[0]
    ys = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    f = 1.0 + 0.85 * lam - 0.18 * (ys - 0.5)
    f = np.clip(f, 0.55, 1.5)
    rgb = arr[..., :3] * f[..., None]
    hi = np.clip(f - 1.12, 0, 1)[..., None]
    rgb = rgb + hi * 0.6
    rgb = np.clip(rgb, 0, 1)
    out = np.dstack([rgb, a])
    sh = Image.fromarray((out * 255).astype(np.uint8), 'RGBA')
    # outline: rounded dilation of alpha
    am = Image.fromarray((a * 255).astype(np.uint8))
    k = int(round(ow * S)) * 2 + 1
    dil = am.filter(ImageFilter.MaxFilter(k)).filter(ImageFilter.GaussianBlur(0.7 * S))
    dil = dil.point(lambda v: 255 if v > 110 else int(v * 255 / 110))
    olim = Image.new('RGBA', im.size, ol + (255,) if len(ol) == 3 else ol)
    olim.putalpha(dil)
    res = Image.alpha_composite(olim, sh)
    if detail is not None:
        dl = Image.new('RGBA', im.size, (0, 0, 0, 0))
        detail(D(dl))
        # clip details to silhouette (dilated slightly so outline details survive)
        da = np.asarray(dl).astype(np.float32)
        da[..., 3] *= (np.asarray(dil).astype(np.float32) / 255.0)
        dl = Image.fromarray(da.astype(np.uint8), 'RGBA')
        res = Image.alpha_composite(res, dl)
    # avoid dark halos: set rgb of fully transparent to outline colour
    res = res.resize((int(w), int(h)), Image.LANCZOS)
    return res

def glow_white(im):
    a = np.asarray(im).copy()
    a[..., :3] = 255
    return Image.fromarray(a, 'RGBA')

def radial(w, h, power=2.0, color=(255, 255, 255)):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt(((xx - w / 2 + .5) / (w / 2)) ** 2 + ((yy - h / 2 + .5) / (h / 2)) ** 2)
    a = np.clip(1 - d, 0, 1) ** power
    arr = np.zeros((h, w, 4), np.uint8)
    arr[..., 0], arr[..., 1], arr[..., 2] = color
    arr[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(arr, 'RGBA')

def tileable_noise(n, octaves=4, seed=0, base=4):
    """Tileable value noise via FFT low-pass of random fields."""
    rng = np.random.RandomState(seed)
    tot = np.zeros((n, n), np.float32)
    amp = 1.0
    norm = 0
    fx = np.fft.fftfreq(n)[:, None]
    fy = np.fft.fftfreq(n)[None, :]
    rr = np.sqrt(fx * fx + fy * fy)
    for o in range(octaves):
        cutoff = (base * (2 ** o)) / n / 2.0
        r = rng.rand(n, n).astype(np.float32)
        F = np.fft.fft2(r) * np.exp(-(rr / max(cutoff, 1e-4)) ** 2)
        v = np.real(np.fft.ifft2(F))
        v = (v - v.min()) / (v.max() - v.min() + 1e-9)
        tot += v * amp
        norm += amp
        amp *= 0.5
    return tot / norm
