# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Oyundaki gerçekçi yüzey dokularını ve parşömen arayüz görsellerini SIFIRDAN üretir
# (indirilen hiçbir görsel kullanılmaz; çıktılar proje ekibinindir, CC0 olarak paylaşılabilir).
#   python3 araclar/doku_uret.py            -> assets/dokular/*.png ve assets/ui/parsomen*.png
# Dokular gri tonludur; oyunda yapının rengiyle çarpılır (ör. kiremit rengi x kiremit dokusu).
# *_n.png dosyaları normal haritasıdır (yüzeye kabartma hissi verir).
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOKU = os.path.join(KOK, "assets", "dokular")
UI = os.path.join(KOK, "assets", "ui")
N = 512
FONT_B = os.path.join(KOK, "assets", "fonts", "LiberationSerif-Bold.ttf")


def fbm(size, beta=2.0, seed=0, shape=None):
    """Döşenebilir (kenarları birleşen) gürültü, 0..1."""
    rng = np.random.default_rng(seed)
    h, w = shape if shape else (size, size)
    white = rng.standard_normal((h, w))
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    spec = np.fft.fft2(white) / f ** (beta / 2.0)
    spec[0, 0] = 0
    out = np.real(np.fft.ifft2(spec))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def blur_wrap(a, r):
    """Kenarları saran yumuşatma (FFT ile Gauss)."""
    h, w = a.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    g = np.exp(-2 * (np.pi * r) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def save_gray(a, name, tint=(1.0, 1.0, 1.0)):
    a = np.clip(a, 0, 1)
    rgb = np.stack([a * tint[0], a * tint[1], a * tint[2]], -1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(DOKU, name + ".png"))


def save_normal(height, name, strength=4.0):
    h = blur_wrap(height, 0.8)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nx, ny, nz = -dx, dy, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
    Image.fromarray((rgb * 255).astype(np.uint8)).save(os.path.join(DOKU, name + "_n.png"))


def rows_of_blocks(row_h, wmin, wmax, mortar, seed, offset_half=False, bw=None):
    """Taş/tuğla örgüsü. Döner: (blok_id, kenara_uzaklık)."""
    rng = np.random.default_rng(seed)
    ids = np.zeros((N, N), np.int32)
    dist = np.zeros((N, N), np.float32)
    nid = 1
    for r in range(N // row_h):
        y0 = r * row_h
        if bw:
            widths = [bw] * (N // bw)
            shift = (bw // 2) if (offset_half and r % 2) else 0
        else:
            widths, tot = [], 0
            while tot < N:
                w = int(rng.integers(wmin, wmax))
                if N - tot - w < wmin:
                    w = N - tot
                widths.append(w)
                tot += w
            shift = int(rng.integers(0, N))
        x = 0
        for w in widths:
            xs = (np.arange(x, x + w) + shift) % N
            for yy in range(row_h):
                ids[y0 + yy, xs] = nid
                dy = min(yy, row_h - 1 - yy)
                dxs = np.minimum(np.arange(w), w - 1 - np.arange(w))
                dist[y0 + yy, xs] = np.minimum(dxs, dy)
            nid += 1
            x += w
    return ids, dist, nid


def block_material(ids, dist, nid, mortar, seed, var=0.16, mortar_val=0.62, chip=0.5):
    rng = np.random.default_rng(seed)
    tone = rng.uniform(1 - var, 1.0, nid + 1)
    base = tone[ids]
    grain = fbm(N, 1.6, seed + 1)
    spots = fbm(N, 2.6, seed + 2)
    edge_noise = fbm(N, 1.2, seed + 3) * chip * 3.0
    is_mortar = dist + edge_noise < mortar
    col = base * (0.86 + 0.14 * grain) * (0.92 + 0.08 * spots)
    bevel = np.clip((dist - mortar) / 4.0, 0, 1)
    col = col * (0.88 + 0.12 * bevel)
    col = np.where(is_mortar, mortar_val * (0.9 + 0.1 * grain), col)
    height = np.where(is_mortar, 0.0, 0.6 + 0.4 * bevel) + 0.15 * grain
    return col, height


def tas():
    ids, dist, nid = rows_of_blocks(64, 90, 190, 3, 11)
    col, h = block_material(ids, dist, nid, 2.5, 12)
    save_gray(col, "tas"); save_normal(h, "tas", 5)


def tugla():
    ids, dist, nid = rows_of_blocks(32, 0, 0, 2, 21, offset_half=True, bw=64)
    col, h = block_material(ids, dist, nid, 2.2, 22, var=0.28, mortar_val=1.0, chip=0.3)
    save_gray(col, "tugla"); save_normal(h, "tugla", 6)


def kiremit():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    cw, rh = 32.0, 48.0
    rng = np.random.default_rng(31)
    col_shift = rng.uniform(0, rh, int(N / cw) + 1)
    ci = (x // cw).astype(int)
    u = (x % cw) / cw
    v = ((y + col_shift[ci]) % rh) / rh
    curve = np.sin(np.pi * u)
    shade = 0.62 + 0.38 * curve
    lap = np.clip((1 - v) * 6.0, 0, 1)            # alttaki kiremidin üstüne binen gölge
    tone = rng.uniform(0.82, 1.0, (int(N / cw) + 1, int(N / rh) + 2))
    ri = (((y + col_shift[ci]) // rh).astype(int)) % tone.shape[1]
    t = tone[ci, ri]
    grain = fbm(N, 1.8, 32)
    moss = fbm(N, 2.8, 33)
    col = shade * (0.55 + 0.45 * lap) * t * (0.88 + 0.12 * grain) * (1 - 0.12 * np.clip(moss - 0.6, 0, 1) * 4)
    h = curve * 0.7 + (1 - v) * 0.3 + grain * 0.1
    save_gray(col, "kiremit"); save_normal(h, "kiremit", 7)


def siva():
    stain = fbm(N, 2.8, 41)
    grain = fbm(N, 1.2, 42)
    mid = fbm(N, 2.0, 43)
    col = 0.80 + 0.12 * stain + 0.06 * mid + 0.05 * (grain - 0.5)
    drip = blur_wrap(np.random.default_rng(44).random((N, N)) < 0.0007, 1.0)
    save_gray(col, "siva"); save_normal(grain * 0.5 + mid * 0.5, "siva", 3)


def mermer():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    turb = fbm(N, 2.2, 51) * 2 + fbm(N, 1.6, 52) * 0.6
    v = np.abs(np.sin((x + y) / N * 2 * np.pi * 2 + turb * 5.0))
    veins = np.clip(1 - v / 0.06, 0, 1) ** 1.5
    soft = fbm(N, 2.6, 53)
    col = 0.93 + 0.06 * soft - 0.28 * veins
    save_gray(col, "mermer")


def ahsap():
    rng = np.random.default_rng(61)
    g = fbm(N, 2.0, 62, shape=(N // 16, N))       # uzun lifler
    g = np.array(Image.fromarray((g * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255.0
    g = g.T                                     # lifler dikey
    rings = 0.5 + 0.5 * np.sin(g * 40.0)
    plank_w = 64
    x = np.arange(N)
    pid = x // plank_w
    tone = rng.uniform(0.78, 1.0, N // plank_w + 1)[pid][None, :]
    edge = np.minimum(x % plank_w, plank_w - 1 - x % plank_w)[None, :]
    gap = np.clip(edge / 2.5, 0, 1)
    col = tone * (0.72 + 0.18 * rings + 0.1 * g) * (0.45 + 0.55 * gap)
    save_gray(col, "ahsap"); save_normal(rings * 0.3 + gap * 1.0, "ahsap", 4)


def cimen():
    a = fbm(N, 2.6, 71)
    b = fbm(N, 1.4, 72)
    c = fbm(N, 0.6, 73)
    col = 0.78 + 0.14 * a + 0.08 * b + 0.1 * (c - 0.5)
    rgb = np.stack([col * (0.96 + 0.08 * a), col, col * (0.94 + 0.04 * b)], -1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(DOKU, "cimen.png"))


def toprak():
    a = fbm(N, 2.4, 81)
    b = fbm(N, 1.0, 82)
    rng = np.random.default_rng(83)
    peb = blur_wrap((rng.random((N, N)) < 0.004).astype(float), 1.6)
    peb = np.clip(peb * 18, 0, 1)
    col = 0.8 + 0.12 * a + 0.08 * (b - 0.5) - 0.12 * peb + 0.06 * peb
    save_gray(col, "toprak"); save_normal(peb + b * 0.3, "toprak", 4)


def kaldirim():
    """Arnavut kaldırımı / taş döşeme (döşenebilir Voronoi)."""
    rng = np.random.default_rng(91)
    pts = rng.random((150, 2)) * N
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy(); idx = np.zeros((N, N), np.int32)
    for i, (px, py) in enumerate(pts):
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d = np.hypot(x - px - ox, y - py - oy)
                closer = d < d1
                d2 = np.where(closer, d1, np.minimum(d2, d))
                idx = np.where(closer, i, idx)
                d1 = np.where(closer, d, d1)
    edge = d2 - d1
    tone = rng.uniform(0.75, 1.0, len(pts))[idx]
    grain = fbm(N, 1.5, 92)
    stone = np.clip(edge / 6.0, 0, 1)
    col = np.where(edge < 2.5, 0.5, tone * (0.85 + 0.15 * grain) * (0.85 + 0.15 * stone))
    save_gray(col, "kaldirim"); save_normal(stone + grain * 0.15, "kaldirim", 6)


# --- Parşömen arayüz görselleri ----------------------------------------------------

def parsomen(name, w, h, border=True, seed=101, dark=False):
    rng = np.random.default_rng(seed)
    big = max(w, h)
    a = fbm(big, 2.6, seed)[:h, :w]
    b = fbm(big, 1.3, seed + 1)[:h, :w]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    burn = np.clip(1 - (edge + a * 14) / 34.0, 0, 1) ** 1.6
    base = np.array([0.95, 0.89, 0.74]) if not dark else np.array([0.36, 0.22, 0.12])
    burnt = np.array([0.62, 0.43, 0.22]) if not dark else np.array([0.18, 0.1, 0.05])
    t = (0.93 + 0.07 * a + 0.04 * (b - 0.5))[..., None]
    col = base * t * (1 - burn[..., None]) + burnt * burn[..., None]
    alpha = np.clip((edge + a * 6 - 1.5) / 2.0, 0, 1)    # hafif yırtık kenar
    img = Image.fromarray((np.dstack([np.clip(col, 0, 1), alpha]) * 255).astype(np.uint8), "RGBA")
    if border:
        d = ImageDraw.Draw(img)
        ink = (92, 52, 26, 235) if not dark else (214, 170, 92, 235)
        d.rectangle([14, 14, w - 15, h - 15], outline=ink, width=3)
        d.rectangle([21, 21, w - 22, h - 22], outline=ink[:3] + (150,), width=1)
        for cx, cy in [(14, 14), (w - 15, 14), (14, h - 15), (w - 15, h - 15)]:   # köşe süsleri
            d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=ink)
            d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=tuple(int(c) for c in base * 255) + (255,))
    img.save(os.path.join(UI, name + ".png"))


def serit(name="serit", w=256, h=64, seed=141):
    """İnce deri şerit (pusula, tuş yardımı, düğmeler): kenarda pirinç rengi çift çizgi."""
    a = fbm(w, 2.4, seed)[:h, :w]
    b = fbm(w, 1.2, seed + 1)[:h, :w]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    base = np.array([0.36, 0.22, 0.12]) * (0.85 + 0.15 * a + 0.06 * (b - 0.5))[..., None]
    base = base * (0.75 + 0.25 * np.clip(edge / 10.0, 0, 1))[..., None]
    # yuvarlatılmış köşe
    r = 10.0
    cx = np.clip(x, r, w - 1 - r); cy = np.clip(y, r, h - 1 - r)
    alpha = np.clip(r + 0.5 - np.hypot(x - cx, y - cy), 0, 1)
    img = Image.fromarray((np.dstack([np.clip(base, 0, 1), alpha]) * 255).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([4, 4, w - 5, h - 5], radius=7, outline=(214, 170, 92, 230), width=2)
    d.rounded_rectangle([8, 8, w - 9, h - 9], radius=4, outline=(214, 170, 92, 120), width=1)
    img.save(os.path.join(UI, name + ".png"))


def muhur():
    """Pasaport damgası: ÇÖZÜLDÜ (alan çözülünce panoda)."""
    s = 512
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    red = (170, 32, 28, 230)
    d.ellipse([16, 16, s - 16, s - 16], outline=red, width=18)
    d.ellipse([54, 54, s - 54, s - 54], outline=red, width=6)
    f = ImageFont.truetype(FONT_B, 72)
    f2 = ImageFont.truetype(FONT_B, 40)
    for txt, fo, yy in [("ÇÖZÜLDÜ", f, s / 2), ("• MİRAS •", f2, s / 2 - 100), ("PASAPORT", f2, s / 2 + 100)]:
        bb = d.textbbox((0, 0), txt, font=fo)
        d.text((s / 2 - (bb[2] - bb[0]) / 2, yy - (bb[3] - bb[1]) / 2 - bb[1]), txt, font=fo, fill=red)
    img = img.rotate(-14, resample=Image.BICUBIC)
    a = np.array(img).astype(np.float32)
    worn = fbm(s, 1.0, 201)
    a[..., 3] *= np.clip((worn - 0.18) * 2.2, 0, 1)        # mürekkep yer yer az basmış
    Image.fromarray(a.astype(np.uint8), "RGBA").save(os.path.join(UI, "damga_cozuldu.png"))


if __name__ == "__main__":
    os.makedirs(DOKU, exist_ok=True)
    for fn in [tas, tugla, kiremit, siva, mermer, ahsap, cimen, toprak, kaldirim]:
        N = 1024 if fn in (tas, ahsap, kaldirim) else 512
        fn(); print("doku:", fn.__name__)
    parsomen("parsomen", 256, 256)
    parsomen("pano_parsomen", 640, 560, seed=131)
    serit()
    muhur()
    print("arayüz görselleri tamam")
