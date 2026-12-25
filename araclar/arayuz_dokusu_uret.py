# YZ desteğiyle oluşturuldu (Claude, Anthropic).
#
# Arayüz ve keşif dokularını hazırlar. Oyunun çalışması için gerekmez.
#   pip install numpy pillow
#   DOKULAR=<klasör> python arayuz_dokusu_uret.py
# <klasör>: Poly Haven'dan (CC0) indirilen <ad>_Diffuse.jpg ve <ad>_nor_gl.jpg dosyaları (1k); listesi
# assets/KAYNAKLAR_VE_LISANSLAR.md içindedir. Süslemeler, okyanus, gemi ve pusula burada sıfırdan çizilir.
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '')
UI, DK = KOK + 'assets/ui/', KOK + 'assets/dokular/'
D = os.path.join(os.environ.get('DOKULAR', 'dokular'), '')
rng = np.random.default_rng(12)


def gurultu(w, h, adim, bulanik):
    """Kenarları birleşen (döşenebilir) yumuşak gürültü, -1..1."""
    k = rng.random((max(2, h // adim), max(2, w // adim)))
    im = Image.fromarray((np.tile(k, (3, 3)) * 255).astype('uint8')).resize((w * 3, h * 3), Image.BICUBIC)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(bulanik)), np.float32)[h:2 * h, w:2 * w]
    return (a - a.mean()) / (abs(a - a.mean()).max() + 1e-6)


def kesif_dokulari():
    # ad: (Poly Haven adı, boy, ortalama parlaklık, karşıtlık, renk payı)
    T = {'tas': ('large_sandstone_blocks_01', 1024, 214, .75, .45), 'tugla': ('red_brick_03', 512, 212, .8, .35),
         'kiremit': ('roof_09', 512, 208, .8, .45), 'siva': ('plastered_wall', 512, 222, 1.6, .3),
         'mermer': ('marble_01', 512, 224, .7, .25), 'ahsap': ('weathered_planks', 512, 212, .8, .4),
         'toprak': ('sandy_gravel_02', 1024, 216, 1.0, .3), 'kaldirim': ('cobblestone_floor_08', 1024, 210, .75, .6),
         'cimen_ince': ('leafy_grass', 1024, 222, .8, .35)}
    for ad, (kaynak, boy, ort, kar, renk) in T.items():
        a = np.asarray(Image.open(D + kaynak + '_Diffuse.jpg').convert('RGB').resize((boy, boy), Image.LANCZOS), np.float32)
        g = a.mean(-1, keepdims=True)
        m = a.reshape(-1, 3).mean(0)
        oran = (a / m) * renk + (g / g.mean()) * (1 - renk)      # ortalama rengi alınır, renk oyundan gelir
        # büyük leke farkını azalt: döşenince tekrar belli olmasın
        b = np.asarray(Image.fromarray(np.clip(oran.mean(-1) * 110, 0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(boy // 9)), np.float32) / 110
        oran = oran / (1 + (b[..., None] - 1) * .7)
        Image.fromarray(np.clip(ort * (1 + (oran - 1) * kar), 0, 255).astype('uint8')).save(DK + ad + '.jpg', quality=88)
        if ad not in ('mermer', 'cimen_ince'):
            Image.open(D + kaynak + '_nor_gl.jpg').convert('RGB').resize((512, 512), Image.LANCZOS).save(DK + ad + '_n.jpg', quality=90)


def arayuz():
    # parşömen lekesi: saydam zemin üstünde kahverengi lekeler
    n = 512
    a = np.clip(.5 + .55 * gurultu(n, n, 90, 26) + .35 * gurultu(n, n, 24, 6), 0, 1) * 30 + np.clip(gurultu(n, n, 2, .7), 0, 1) * 26
    o = np.zeros((n, n, 4), 'uint8'); o[..., :3] = (128, 80, 34); o[..., 3] = np.clip(a, 0, 60)
    Image.fromarray(o).save(UI + 'doku_parsomen.png')
    # deri ve ahşap: parlaklık farkı siyah/beyaz saydamlık olarak
    for ad, dosya, guc in (('doku_deri', 'brown_leather', 1.5), ('doku_ahsap', 'dark_wood', 1.5), ('doku_kumas', 'rough_linen', 3.0)):
        g = np.asarray(Image.open(D + dosya + '_Diffuse.jpg').convert('L').resize((n, n), Image.LANCZOS), np.float32)
        b = np.asarray(Image.fromarray(g.astype('uint8')).filter(ImageFilter.GaussianBlur(70)), np.float32)
        f = (g - b) / b.mean() * guc
        o = np.zeros((n, n, 4), 'uint8'); o[..., :3] = np.where(f[..., None] > 0, 255, 0); o[..., 3] = np.clip(abs(f) * 150, 0, 110)
        Image.fromarray(o).save(UI + ad + '.png')
    # köşe süslü çerçeve (9 parçalı, köşe 64 px)
    S = 4; n = 192; im = Image.new('L', (n * S, n * S)); d = ImageDraw.Draw(im)
    r = lambda k, w, rad: d.rounded_rectangle((k * S, k * S, (n - k) * S, (n - k) * S), radius=rad * S, outline=255, width=int(w * S))
    r(9, 1.6, 9); r(13, .8, 6)
    q = Image.new('L', (64 * S, 64 * S)); e = ImageDraw.Draw(q)
    def yaprak(x, y, a, L, W):
        p = [(u / 14 * L, W * math.sin(math.pi * (u / 14) ** .75)) for u in range(15)]; p += [(u, -v) for u, v in p[::-1]]
        e.polygon([((x + u * math.cos(a) - v * math.sin(a)) * S, (y + u * math.sin(a) + v * math.cos(a)) * S) for u, v in p], fill=255)
    e.rectangle((5 * S, 5 * S, 21 * S, 21 * S), fill=0)
    for a in (0, math.pi / 2): yaprak(22, 22, a, 24, 3.4)
    yaprak(18, 18, math.pi / 4, 26, 5.2)
    for a in (.36, math.pi / 2 - .36): yaprak(19, 19, a, 19, 2.8)
    e.ellipse((10 * S, 10 * S, 22 * S, 22 * S), fill=255); e.ellipse((13 * S, 13 * S, 19 * S, 19 * S), fill=0); e.ellipse((14.6 * S, 14.6 * S, 17.4 * S, 17.4 * S), fill=255)
    for k in range(4):
        t = q if k == 0 else q.rotate(-90 * k)
        x, y = [(0, 0), (1, 0), (1, 1), (0, 1)][k]
        im.paste(255, (x * (n - 64) * S, y * (n - 64) * S), t)
    m = np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
    yy, xx = np.mgrid[0:n, 0:n]; k = np.minimum.reduce([xx, yy, n - 1 - xx, n - 1 - yy]).astype(np.float32)
    yanik = np.exp(-k / 12) * .34
    al = np.clip(m * .62 + yanik * (1 - m), 0, 1)
    # dış köşeler yuvarlak panelden taşmasın
    mask = Image.new('L', (n * S, n * S)); ImageDraw.Draw(mask).rounded_rectangle((3 * S, 3 * S, (n - 3) * S, (n - 3) * S), radius=13 * S, fill=255)
    al *= np.asarray(mask.resize((n, n), Image.LANCZOS), np.float32) / 255
    o = np.zeros((n, n, 4), 'uint8'); o[..., :3] = (128, 74, 30); o[..., 3] = al * 255
    Image.fromarray(o).resize((114, 114), Image.LANCZOS).save(UI + 'cerceve_susu.png')  # köşe payı 38 px


def harita_susleri():
    # okyanus: eski atlas mavisi-yeşili, ince dalga çizgileri
    w, h = 1280, 720
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = np.clip(np.hypot((xx - w / 2) / (w * .62), (yy - h / 2) / (h * .66)), 0, 1)[..., None]
    c = np.array((112, 158, 152), np.float32) * (1 - t) + np.array((62, 108, 110), np.float32) * t
    c *= 1 + (.07 * gurultu(w, h, 150, 30) + .05 * gurultu(w, h, 24, 6) + .035 * gurultu(w, h, 2, .6))[..., None]
    dalga = np.sin((yy + 3.0 * np.sin(xx / 17.0) + 9 * gurultu(w, h, 160, 40)) * math.tau / 13.0)
    c -= (np.clip(dalga - .93, 0, 1) * 190)[..., None] * np.array((1, .8, .7))
    Image.fromarray(np.clip(c, 0, 255).astype('uint8')).save(UI + 'harita_okyanus.jpg', quality=88)
    S = 3; n = 420
    im = Image.new('RGBA', (n * S, n * S)); d = ImageDraw.Draw(im); C = n * S / 2
    I, A = (58, 40, 22, 235), (240, 222, 180, 235)
    P = lambda a, r: (C + math.cos(a) * r * S, C + math.sin(a) * r * S)
    for r, g in ((150, 2), (143, 1), (92, 1)): d.ellipse((C - r * S, C - r * S, C + r * S, C + r * S), outline=I, width=g * S)
    for i in range(72): d.line((*P(i * math.tau / 72, 143), *P(i * math.tau / 72, 150 if i % 6 else 156)), fill=I, width=S)
    for L, W, off, st in ((118, 13, math.pi / 8, 4), (140, 17, math.pi / 4, 2), (186, 25, 0, 1)):
        for k in range(8 if st == 4 else 4):
            a = off + k * (math.pi / 4 if st == 4 else math.pi / 2)
            for y, renk in ((1, I), (-1, A)):
                d.polygon([(C, C), P(a + y * math.pi / 4, W * 1.2), P(a, L)], fill=renk, outline=I)
    d.ellipse((C - 9 * S, C - 9 * S, C + 9 * S, C + 9 * S), fill=(150, 60, 40, 255), outline=I, width=S)
    from PIL import ImageFont
    f = ImageFont.truetype(KOK + 'assets/fonts/CormorantGaramond-Semibold.ttf', 34 * S)
    for a, y in ((-90, 'K'), (0, 'D'), (90, 'G'), (180, 'B')): d.text(P(math.radians(a), 199), y, font=f, fill=I, anchor='mm')
    im.resize((n, n), Image.LANCZOS).save(UI + 'harita_pusula.png')
    w, h = 360, 330; im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im); s = lambda p: [(x * S, y * S) for x, y in p]
    def egri(p0, p1, p2, m=16): return [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]) for t in (i / m for i in range(m + 1))]
    K = (120, 74, 38, 245)
    for x, y0 in ((110, 52), (182, 22), (252, 66)): d.line(s([(x, y0), (x, 235)]), fill=I, width=4 * S)
    d.line(s([(292, 205), (345, 168)]), fill=I, width=4 * S)
    d.polygon(s(egri((52, 190), (70, 262), (112, 268)) + egri((112, 268), (190, 276), (262, 266)) + egri((262, 266), (300, 246), (314, 206)) + [(284, 214), (92, 220), (84, 188)]), fill=K, outline=I)
    for y in (232, 246): d.line(s(egri((66, y - 12), (180, y + 14), (296, y - 10))), fill=(232, 196, 130, 255), width=2 * S)
    def yelken(x, y, g, u, kabar=20):
        p = egri((x - g / 2, y), (x, y + 8), (x + g / 2, y)) + egri((x + g / 2, y), (x + g / 2 + kabar, y + u / 2), (x + g / 2 + 5, y + u)) + egri((x + g / 2 + 5, y + u), (x + 6, y + u - 13), (x - g / 2 + 5, y + u)) + egri((x - g / 2 + 5, y + u), (x - g / 2 + kabar, y + u / 2), (x - g / 2, y))
        d.polygon(s(p), fill=(243, 228, 192, 248)); d.line(s(p + p[:1]), fill=I, width=2 * S)
        for k in (.33, .66): d.line(s(egri((x - g / 2 + g * k, y + 4), (x - g / 2 + g * k + kabar * .8, y + u / 2), (x - g / 2 + g * k + 5, y + u - 6))), fill=(150, 116, 70, 150), width=S)
    yelken(110, 74, 54, 50); yelken(110, 132, 70, 64); yelken(182, 44, 62, 52); yelken(182, 104, 86, 84); yelken(252, 86, 50, 46); yelken(252, 140, 64, 58)
    cx, cy = 194, 150
    d.ellipse((cx * S - 13 * S, cy * S - 13 * S, cx * S + 13 * S, cy * S + 13 * S), outline=(150, 60, 40, 220), width=3 * S)
    d.polygon(s([(293, 203), (342, 170), (318, 214)]), fill=(243, 228, 192, 240), outline=I)
    for x, y in ((110, 52), (182, 22), (252, 66)): d.polygon(s(egri((x, y - 14), (x + 16, y - 20), (x + 32, y - 9)) + [(x, y)]), fill=(150, 60, 40, 255))
    for j in range(3):
        for x in range(20 + j * 14, 320 - j * 22, 34): d.line(s(egri((x, 278 + j * 13), (x + 9, 267 + j * 13), (x + 20, 278 + j * 13))), fill=I, width=2 * S)
    im.resize((w, h), Image.LANCZOS).save(UI + 'harita_gemi.png')


def eskit(a):
    """Parlak atlas renklerini eski harita tonlarına çevirir (uint8 → uint8)."""
    f = a.astype(np.float32) / 255
    deniz = np.clip((f[..., 2] - f[..., 0] - .12) / .16, 0, 1)[..., None] * np.clip((.62 - f[..., 0:1]) / .1, 0, 1)
    g = (f @ np.array((.3, .55, .15), np.float32))[..., None]
    kara = ((g * .5 + f * .5) * .74 + .19) * np.array((1.06, .97, .74), np.float32)
    su = np.array((.36, .53, .52), np.float32) * (.72 + g * .95)
    return (np.clip(kara * (1 - deniz) + su * deniz, 0, 1) * 255).astype('uint8')


def atlaslar(eski):
    for ad, k in (('dunya_atlasi.webp', 86), ('dunya_atlasi_8k.webp', 84)):
        im = Image.open(os.path.join(eski, ad)).convert('RGB'); o = Image.new('RGB', im.size)
        for y in range(0, im.height, 512):
            p = im.crop((0, y, im.width, min(im.height, y + 512))); o.paste(Image.fromarray(eskit(np.asarray(p))), (0, y))
        o.save(UI + ad, quality=k, method=2)


if __name__ == '__main__':
    kesif_dokulari(); arayuz(); harita_susleri()
    if os.environ.get('ESKI_ATLAS'):      # özgün (parlak) atlas resimlerinin klasörü
        atlaslar(os.environ['ESKI_ATLAS'])
