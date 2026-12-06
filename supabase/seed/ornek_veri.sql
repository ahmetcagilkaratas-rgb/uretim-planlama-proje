-- Üret mi, Satın Al mı? · Örnek (demo) veri: beyaz eşya fabrikası
--
-- NOT: Bu dosyayı yalnızca BİR KEZ çalıştırın (Supabase SQL Editor).
-- Tüm değerler örnektir, gerçek firma ya da kişi bilgisi içermez.
-- Tekrar çalıştırılırsa hata vermez: parçalar ve kurlar "on conflict" ile, tedarikçiler "where not exists" ile korunur.
-- Ön koşul: 0001_schema.sql ve 0002_grants.sql çalıştırılmış olmalı.
-- Geri almak için: ornek_veri_sil.sql

-- 1) Parçalar (10 adet)
insert into public.parcalar (parca_kodu, parca_adi, birim, urun, yillik_talep_d, emniyet_stogu) values
  ('BD-101', 'Dış kapı sacı', 'adet', 'Buzdolabı', 42000, 1500),
  ('BD-102', 'İç kasa (vakum formlu plastik)', 'adet', 'Buzdolabı', 42000, 1200),
  ('BD-103', 'Manyetik kapı contası', 'm', 'Buzdolabı', 168000, 5000),
  ('BD-104', 'Kapı menteşe seti', 'takım', 'Buzdolabı', 84000, 2500),
  ('BD-105', 'Cam raf', 'adet', 'Buzdolabı', 126000, 3000),
  ('CM-201', 'Paslanmaz çelik kazan', 'adet', 'Çamaşır makinesi', 30000, 800),
  ('CM-202', 'Motor koruma sacı', 'adet', 'Çamaşır makinesi', 30000, 900),
  ('CM-203', 'Kablo demeti', 'adet', 'Çamaşır makinesi', 30000, 700),
  ('CM-204', 'Kapı emniyet kilidi', 'adet', 'Çamaşır makinesi', 30000, 600),
  ('CM-205', 'Kumanda paneli (PCB)', 'adet', 'Çamaşır makinesi', 30000, 500)
on conflict (parca_kodu) do nothing;

-- 2) Tedarikçiler (5 adet, şimdilik hiçbir parçaya bağlı değil)
with v (ad, para_birimi, birim_fiyat_c, siparis_maliyeti_a, teslim_suresi_tau_gun, minimum_siparis, kalite_puani) as (values
  ('Tedarikçi A', 'USD', 24, 6, 10, 500, 4),
  ('Tedarikçi B', 'USD', 23, 8, 21, 800, 3),
  ('Tedarikçi C', 'EUR', 25, 4, 7, 400, 5),
  ('Tedarikçi D', 'TL', 1450, 12, 25, 800, 3),
  ('Tedarikçi E', 'EUR', 42, 7, 9, 600, 5)
)
insert into public.tedarikciler
  (ad, para_birimi, birim_fiyat_c, siparis_maliyeti_a, teslim_suresi_tau_gun, minimum_siparis, kalite_puani)
select v.ad, v.para_birimi, v.birim_fiyat_c, v.siparis_maliyeti_a, v.teslim_suresi_tau_gun, v.minimum_siparis, v.kalite_puani
from v
where not exists (select 1 from public.tedarikciler t where t.ad = v.ad and t.parca_id is null);

-- 3) Kurlar (bugünkü tarih; 1 birim para biriminin TL karşılığı)
--    Not: Güncel kurlar yönetici tarafından Yönetim > Kurlar bölümünden girilmelidir.
--    Burada örnek değer kullanılır; gerçek kur olarak yorumlanmamalıdır.
insert into public.kurlar (para_birimi, oran, tarih) values
  ('TL', 1, current_date),
  ('USD', 50, current_date),
  ('EUR', 55, current_date)
on conflict (para_birimi, tarih) do nothing;

-- 4) Üretim parametreleri (tek satır: "varsayilan")
insert into public.parametreler (ad, p, c_u, a_u, i, h) values
  ('varsayilan', 120000, 22, 50, 15, null)
on conflict (ad) do nothing;

-- Doğrulama (yorum satırı):
-- select parca_kodu from public.parcalar where parca_kodu like 'BD-%' or parca_kodu like 'CM-%';  -- 10 satır
-- select ad, para_birimi from public.tedarikciler order by ad;                                    -- 5 satır
