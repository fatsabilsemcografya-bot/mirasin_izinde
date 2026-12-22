# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
"""
İki görseli bilgisayarda sıfırdan üretir (indirilmiş görsel yok, CC0):

  1. assets/dokular/bulutlar.webp : gökyüzüne serilen 360 derecelik bulut resmi (siyah = bulut yok).
  2. assets/modeller/kenney_mini_characters/Models/GLB format/Textures/colormap.png :
     Kenney Mini Characters modellerinin renk atlası. Depodaki eski dosya BAŞKA bir pakete aitti;
     bu yüzden yüzler turuncu ya da yeşil görünüyordu. Hangi karenin ne işe yaradığı modellerin
     UV koordinatlarından okundu (baş = ten, göz = koyu, taban = beyaz...) ve renkler buna göre kondu.

Çalıştırma (numpy ve pillow gerekir):  python araclar/gokyuzu_ve_renk_uret.py
"""
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def clouds(path, w=2048, h=1024, count=17):
    """Yuvarlak yumaklardan kurulan, tabanı düz, tepesi parlak bahar bulutları."""
    rng = np.random.default_rng(2204)
    big = Image.new("L", (w, h), 0)
    lons = (np.arange(count) + rng.uniform(-0.35, 0.35, count)) * w / count
    for i in range(count):
        lat = [13, 24, 37][i % 3] + rng.uniform(-3, 4)      # ufuktan yükseklik (derece)
        size = [0.62, 1.0, 1.25][i % 3] * rng.uniform(0.75, 1.25)
        base = h / 2 - lat / 180 * h
        half = 78 * size
        tile = Image.new("L", (int(half * 4), int(half * 3)), 0)
        d = ImageDraw.Draw(tile)
        cx, by = tile.width / 2, tile.height * 0.72
        for _ in range(26):
            t = rng.uniform(-1, 1)
            r = half * (0.40 - 0.26 * abs(t)) * rng.uniform(0.7, 1.15)
            x = cx + t * half
            y = by - r * rng.uniform(0.35, 1.0) - half * 0.30 * (1 - abs(t)) * rng.random()
            tone = int(205 + 50 * np.clip((by - y) / (half * 0.7), 0, 1))
            d.ellipse([x - r, y - r, x + r, y + r], fill=tone)
        d.rectangle([0, by, tile.width, tile.height], fill=0)
        tile = tile.filter(ImageFilter.GaussianBlur(2.6 * size + 0.8))
        x0, y0 = int(lons[i] - tile.width / 2), int(base - by)
        for shift in (-w, 0, w):                              # sol-sağ kenarda dikiş olmasın
            big.paste(ImageChops.lighter(big.crop((x0 + shift, y0, x0 + shift + tile.width, y0 + tile.height)), tile), (x0 + shift, y0))
    a = np.asarray(big, float) / 255.0
    rgb_img = np.stack([a * 0.93, a * 0.96, a], axis=-1)
    Image.fromarray((np.clip(rgb_img, 0, 1) * 255).astype("uint8")).save(path, quality=84, method=6)


# (sütun çifti, satır): (açık ton, koyu ton). Atlas 8 sütun çifti x 4 satırdır.
PALETTE = {
    (0, 1): ("#5b8fc7", "#3b649c"),   # mavi: kot, minder
    (2, 1): ("#4fa79b", "#2f7a72"),   # deniz yeşili: pantolon, tişört
    (0, 2): ("#91603f", "#6b432b"),   # kahverengi: koyu ten, saç, ahşap
    (1, 2): ("#d9a077", "#c08259"),   # buğday ten
    (2, 2): ("#f6cfae", "#e7b18b"),   # açık ten
    (3, 2): ("#e98a4e", "#c9692f"),   # turuncu
    (4, 2): ("#7fb06a", "#578a49"),   # yeşil
    (5, 2): ("#6f9ed6", "#4a73b3"),
    (6, 2): ("#dfe6ec", "#b8c2cc"),
    (7, 2): ("#dc6553", "#b6402f"),   # kırmızı
    (0, 3): ("#f4bd55", "#dd9430"),   # sarı: baret, toka
    (1, 3): ("#5c5f6b", "#3c3f49"),   # koyu gri: ayakkabı, tekerlek
    (2, 3): ("#ccd2db", "#a3abb8"),   # açık gri: metal, gözlük
    (3, 3): ("#46372f", "#2c211c"),   # koyu kahve: göz, saç
    (4, 3): ("#ffffff", "#dcdce4"),
    (5, 3): ("#e79a72", "#bd6b46"),
    (6, 3): ("#a95f42", "#7f4b38"),
    (7, 3): ("#fbf8f1", "#e2dccf"),   # beyaz: taban, yaka
}


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float)


def colormap(path):
    img = np.zeros((512, 512, 3))
    img[:] = rgb("#cfc7b8")
    ramp = np.linspace(0, 1, 128)[:, None]
    for (pair, row), (light, dark) in PALETTE.items():
        x, y = pair * 64, row * 128
        img[y:y + 128, x:x + 32] = rgb(light)
        img[y:y + 128, x + 32:x + 64] = (rgb(light) * (1 - ramp) + rgb(dark) * ramp)[:, None, :]
    Image.fromarray(img.astype("uint8")).save(path)


if __name__ == "__main__":
    clouds(os.path.join(ROOT, "assets", "dokular", "bulutlar.webp"))
    colormap(os.path.join(ROOT, "assets", "modeller", "kenney_mini_characters", "Models", "GLB format", "Textures", "colormap.png"))
