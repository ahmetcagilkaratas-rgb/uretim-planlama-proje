# Üret mi, Satın Al mı?

Satın alma (Model IV) ile üretim (Model II) seçeneklerini karşılaştırıp düşük maliyetli olanı bulan web uygulaması. Veriler Supabase veritabanında tutulur; giriş e-posta ve şifre ile yapılır.

## İçerik
- `site/index.html` — uygulamanın tek sayfalık kaynağı (GitHub Pages bu dosyayı yayınlar).
- `supabase/migrations/` — veritabanı şeması (`0001_schema.sql`), yetkiler (`0002_grants.sql`).
- `supabase/seed/` — örnek veri (`ornek_veri.sql`) ve geri alma dosyası (`ornek_veri_sil.sql`).
- `.env.example` — Supabase bağlantı bilgisi şablonu. Gerçek değerleri `.env` dosyasına yazın; bu dosya depoya girmez.

## Kurulum
1. Supabase projesinde `0001_schema.sql` ve `0002_grants.sql` dosyalarını SQL Editor'de sırasıyla çalıştırın.
2. İsterseniz `supabase/seed/ornek_veri.sql` ile örnek veriyi ekleyin (bir kez).
3. Yerel çalıştırma: `cd site && python3 -m http.server 8000 --bind 127.0.0.1`

## Roller
- **Yönetici:** Tüm veriyi düzenler, kurları ve üretim parametrelerini girer, değişiklik geçmişini görür.
- **Satın alımcı:** Parça ve tedarikçi kayıtlarını ekler ve düzenler; parametreleri ve kurları görür.

Yetki kontrolü veritabanındaki RLS kurallarıyla yapılır; arayüz yalnızca bilgilendirme amaçlıdır.

## Bilinen eksikler
- Tedarikçiler parçalara bağlı değil; tüm tedarikçiler tek listede görünüyor.
- Üretim parametreleri tek bir `varsayilan` kümesi; parça başına parametre yok.
- Masaüstü uygulamasının kaynak kodu bu depoda yok.
