# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
"""
Miras alanı fotoğraflarını Wikimedia Commons'tan indirir ve kaynak listesini yeniden yazar.

Ne yapar?
  1. data/miras_alanlari.csv dosyasını okur.
  2. "gorsel" sütunu BOŞ, "gorsel_kaynak" sütununda bir Wikimedia Commons dosya bağlantısı
     (https://commons.wikimedia.org/wiki/File:....jpg) olan her satır için:
       - dosyanın yazarını ve lisansını Commons'tan okur,
       - lisans serbest değilse (CC0, kamu malı, CC BY, CC BY-SA dışında) İNDİRMEZ ve uyarır,
       - 1280 piksel genişliğinde kopyasını assets/miras/<id>.jpg olarak indirir,
       - gorsel, gorsel_yazar, gorsel_lisans, gorsel_lisans_url sütunlarını doldurur.
  3. assets/KAYNAKLAR_VE_LISANSLAR.md dosyasını iki CSV'den yeniden oluşturur.

Nasıl çalıştırılır? (Python 3 yeterli, ek paket gerekmez)
  Bu klasörün bir üstünde (project.godot'nun olduğu yerde) komut satırı açıp:
      python araclar/miras_gorselleri.py
  Sadece kaynak listesini yenilemek için:
      python araclar/miras_gorselleri.py --sadece-liste

Not: Excel'de CSV'yi açıkken bu aracı çalıştırmayın (dosya kilitli olur).
"""
import csv
import html
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITES = os.path.join(ROOT, "data", "miras_alanlari.csv")
OTHER = os.path.join(ROOT, "data", "gorsel_kaynaklari.csv")
IMG_DIR = os.path.join(ROOT, "assets", "miras")
CREDITS_MD = os.path.join(ROOT, "assets", "KAYNAKLAR_VE_LISANSLAR.md")
UA = {"User-Agent": "MirasinIzindeEgitimOyunu/1.0 (okul projesi; Python urllib)"}
ALLOWED = ("CC0", "PUBLIC DOMAIN", "PD", "CC BY", "CC BY-SA")


def read_csv(path):
    with open(path, encoding="utf-8-sig", newline="") as f:
        first = f.readline()
        delim = ";" if first.count(";") >= first.count(",") else ","
        f.seek(0)
        rows = list(csv.DictReader(f, delimiter=delim))
    return rows, delim


def write_csv(path, rows, delim):
    fields = list(rows[0].keys())
    with open(path, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields, delimiter=delim)
        w.writeheader()
        w.writerows(rows)


def license_ok(lic):
    l = lic.upper().strip()
    dashed = l.replace(" ", "-")
    if "-NC" in dashed or "-ND" in dashed:
        return False
    return any(l.startswith(a) for a in ALLOWED)


def get_json(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def commons_info(file_title):
    q = urllib.parse.urlencode({
        "action": "query", "titles": file_title, "prop": "imageinfo",
        "iiprop": "url|extmetadata", "iiurlwidth": 1280, "format": "json"})
    data = get_json("https://commons.wikimedia.org/w/api.php?" + q)
    page = next(iter(data["query"]["pages"].values()))
    if "imageinfo" not in page:
        return None
    ii = page["imageinfo"][0]
    meta = ii.get("extmetadata", {})
    def m(key):
        return html.unescape(re.sub(r"<[^>]+>", "", meta.get(key, {}).get("value", ""))).strip()
    return {
        "thumb": ii.get("thumburl") or ii.get("url"),
        "author": m("Artist"),
        "license": m("LicenseShortName"),
        "license_url": m("LicenseUrl"),
        "restrictions": m("Restrictions"),
    }


def download_missing(rows):
    changed = False
    os.makedirs(IMG_DIR, exist_ok=True)
    for row in rows:
        src = (row.get("gorsel_kaynak") or "").strip()
        if (row.get("gorsel") or "").strip() or "commons.wikimedia.org/wiki/File:" not in src:
            continue
        rid = (row.get("id") or "").strip()
        title = "File:" + urllib.parse.unquote(src.split("/wiki/File:", 1)[1]).replace("_", " ")
        print(f"- {rid}: {title}")
        try:
            info = commons_info(title)
        except Exception as e:
            print(f"  HATA: Commons'a ulaşılamadı ({e}). Sonra tekrar deneyin.")
            continue
        time.sleep(2)
        if not info:
            print("  HATA: dosya Commons'ta bulunamadı. Bağlantıyı kontrol edin.")
            continue
        if not license_ok(info["license"]):
            print(f"  ATLANDI: lisans serbest değil ({info['license']}). Başka bir fotoğraf seçin.")
            continue
        if info["restrictions"]:
            print(f"  UYARI: ek kısıtlama var: {info['restrictions']} (öğretmeninize sorun)")
        ext = os.path.splitext(info["thumb"].split("?")[0])[1].lower() or ".jpg"
        if ext not in (".jpg", ".jpeg", ".png", ".webp"):
            ext = ".jpg"
        name = rid + ext
        req = urllib.request.Request(info["thumb"], headers=UA)
        with urllib.request.urlopen(req, timeout=120) as r, open(os.path.join(IMG_DIR, name), "wb") as out:
            out.write(r.read())
        time.sleep(2)
        row["gorsel"] = name
        row["gorsel_yazar"] = info["author"]
        row["gorsel_lisans"] = info["license"]
        row["gorsel_lisans_url"] = info["license_url"]
        if not (row.get("gorsel_degisiklik") or "").strip():
            row["gorsel_degisiklik"] = "Küçültüldü (1280 piksel genişlik)"
        print(f"  indirildi: assets/miras/{name} ({info['license']}, {info['author']})")
        changed = True
    return changed


def write_credits(sites, others):
    lines = [
        "# Görsel Kaynakları ve Lisanslar",
        "",
        "Bu dosya `araclar/miras_gorselleri.py` ile `data/miras_alanlari.csv` ve "
        "`data/gorsel_kaynaklari.csv` dosyalarından otomatik oluşturulur. Elle değiştirmeyin; CSV'yi düzeltip aracı yeniden çalıştırın.",
        "",
        "Oyunda yalnızca serbest lisanslı resimler kullanılır: CC0, kamu malı, CC BY, CC BY-SA. "
        "CC BY ve CC BY-SA resimlerde yazar, lisans ve kaynak belirtilir (oyunda fotoğrafın altında ve "
        "\"Görsel Kaynakları\" ekranında da görünür). CC BY-SA resimlerin değiştirilmiş hâlleri aynı lisansla paylaşılır.",
        "",
        "## Miras alanlarının fotoğrafları",
        "",
        "| Miras alanı | Dosya | Yazar | Lisans | Kaynak | Değişiklik |",
        "| --- | --- | --- | --- | --- | --- |",
    ]
    def cell(v):
        return (v or "").replace("|", "/").strip()
    for r in sites:
        if not (r.get("gorsel") or "").strip():
            continue
        lic = cell(r.get("gorsel_lisans"))
        lic_link = f"[{lic}]({r.get('gorsel_lisans_url')})" if r.get("gorsel_lisans_url") else lic
        lines.append(f"| {cell(r.get('ad'))} | assets/miras/{cell(r.get('gorsel'))} | {cell(r.get('gorsel_yazar'))} | "
                     f"{lic_link} | {cell(r.get('gorsel_kaynak'))} | {cell(r.get('gorsel_degisiklik'))} |")
    lines += ["", "## Simgeler ve öteki resimler", "",
              "| Dosya | Açıklama | Yazar | Lisans | Kaynak | Değişiklik |",
              "| --- | --- | --- | --- | --- | --- |"]
    for r in others:
        lic = cell(r.get("lisans"))
        lic_link = f"[{lic}]({r.get('lisans_url')})" if r.get("lisans_url") else lic
        lines.append(f"| {cell(r.get('dosya'))} | {cell(r.get('aciklama'))} | {cell(r.get('yazar'))} | "
                     f"{lic_link} | {cell(r.get('kaynak'))} | {cell(r.get('degisiklik'))} |")
    lines.append("")
    with open(CREDITS_MD, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"Kaynak listesi yazıldı: {os.path.relpath(CREDITS_MD, ROOT)}")


def main():
    sites, delim = read_csv(SITES)
    others, _ = read_csv(OTHER)
    if "--sadece-liste" not in sys.argv:
        if download_missing(sites):
            write_csv(SITES, sites, delim)
            print("data/miras_alanlari.csv güncellendi.")
        else:
            print("İndirilecek yeni fotoğraf yok.")
    for r in sites:
        if (r.get("gorsel") or "").strip() and not license_ok(r.get("gorsel_lisans") or ""):
            print(f"UYARI: {r.get('id')} fotoğrafının lisansı eksik veya serbest değil: '{r.get('gorsel_lisans')}'")
    write_credits(sites, others)


if __name__ == "__main__":
    main()
