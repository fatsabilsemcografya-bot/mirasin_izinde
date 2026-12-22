# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
"""MEB izinli araştırmada kullanılacak sabit ayarları data/settings.json dosyasına yazar.

Projenin KOPYASINDA çalıştırın; asıl projede çalıştırırsanız normal oyun araştırma sürümüne döner.
Kullanım: python araclar/arastirma_surumu.py <proje klasörü> <sürüm no>
Ardından Godot'da Proje → Dışa Aktar → Windows ile oyunu üretin.
"""
import json
import pathlib
import sys

# Bilgi kartlarıyla (karşılaştırma grubu) aynı üç ülke ve altı alan.
AYARLAR = {
    "enabled_countries": ["ITA", "JPN", "EGY"],
    "enabled_sites": ["kolezyum", "pisa", "himeji", "unesco_662", "giza", "unesco_87"],
}

yol = pathlib.Path(sys.argv[1]) / "data" / "settings.json"
ayar = json.loads(yol.read_text(encoding="utf-8-sig"))
ayar.update(AYARLAR)
ayar["research_version"] = sys.argv[2]
ayar["question_rules"]["require_pretest"] = False
ayar.pop("supabase", None)
yol.write_text(json.dumps(ayar, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
print("Yazıldı:", yol)
