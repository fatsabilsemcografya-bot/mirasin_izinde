# Supabase Kurulum Rehberi (Test Grubu Odaları)

Bu projede **Test Grubu Girişi** ekranı hem **çevrimdışı / QR modunda** hem de **Supabase canlı veritabanı modunda** çalışır.

## 1. Tabloları Oluşturun
1. Supabase Dashboard'da projenizi açın.
2. **SQL Editor** bölümüne gidin.
3. [`schema.sql`](./schema.sql) dosyasının tamamını yapıştırıp **Run** ile çalıştırın.

Oluşturulan tablolar:
- `public.test_rooms` — Öğretmen tarafından açılan odalar (oda kodu, kapsam: genel/kıta/ülke, sınıf, soru sayısı, test türü, durum).
- `public.room_participants` — Odaya katılan anonim öğrenciler (`participant_code`, `grade`).
- `public.room_responses` — Soru bazlı cevaplar, TYMM kazanım kodları ve çözüm süreleri.
- `public.room_participant_summary` — Öğretmen ekranı için öğrenci bazlı özet görünüm.

## 2. Oyun İçinden Bağlanın
Gizli anahtarlarınızı Git deposuna eklememeniz önerilir:
1. Oyunu açın → **Test grubu girişi** → **Supabase Ayarları** sekmesi.
2. **Supabase Project URL** (`https://<proje>.supabase.co`) ve **Anon Key** değerlerini girin.
3. **Ayarları Kaydet** düğmesine basın (ayarlar yalnızca yerel bilgisayarda `user://supabase.cfg` dosyasına kaydedilir).

## 3. Not
Bu ortamda aktif bir Supabase bağlantı bilgisi tanımlı olmadığı için tablolar doğrudan uzaktaki projede çalıştırılamadı; `schema.sql` dosyası tek tıkla çalıştırılmaya hazır olarak eklendi.
