-- Üret mi, Satın Al mı? · Örnek (demo) veri: beyaz eşya fabrikası
--
-- NOT: Bu dosyayı yalnızca BİR KEZ çalıştırın (Supabase SQL Editor).
-- Tüm değerler örnektir, gerçek firma ya da kişi bilgisi içermez.
-- Dosya tekrar çalıştırılırsa hata vermez (on conflict / where not exists kullanılır),
-- ama tedarikçiler yeniden eklenmez; sadece eksik kayıtlar tamamlanır.
-- Ön koşul: 0001_schema.sql ve 0002_grants.sql çalıştırılmış olmalı.
-- Geri almak için: ornek_veri_sil.sql

-- ---------------------------------------------------------------
-- 1) Parçalar
-- ---------------------------------------------------------------
insert into public.parcalar (parca_kodu, parca_adi, birim, urun, yillik_talep_d, emniyet_stogu) values
  ('BD-101', 'Dış kapı sacı',                       'adet',  'Buzdolabı',        42000,  1500),
  ('BD-102', 'İç kasa (vakum formlu plastik)',      'adet',  'Buzdolabı',        42000,  1200),
  ('BD-103', 'Manyetik kapı contası',               'm',     'Buzdolabı',       168000,  5000),
  ('BD-104', 'Kapı menteşe seti',                   'takım', 'Buzdolabı',        84000,  2500),
  ('BD-105', 'Cam raf',                             'adet',  'Buzdolabı',       126000,  3000),
  ('CM-201', 'Paslanmaz çelik kazan',               'adet',  'Çamaşır makinesi', 30000,   800),
  ('CM-202', 'Motor koruma sacı',                   'adet',  'Çamaşır makinesi', 30000,   900),
  ('CM-203', 'Kablo demeti',                        'adet',  'Çamaşır makinesi', 30000,   700),
  ('CM-204', 'Kapı emniyet kilidi',                 'adet',  'Çamaşır makinesi', 30000,   600),
  ('CM-205', 'Kumanda paneli (PCB)',                'adet',  'Çamaşır makinesi', 30000,   500)
on conflict (parca_kodu) do nothing;

-- ---------------------------------------------------------------
-- 2) Tedarikçiler (her parça için 3 tedarikçi, parca_id parca_kodu üzerinden bağlanır)
--    BD-101 değerleri verilen örnektir; diğerleri benzer, gerçekçi örnek değerlerdir.
-- ---------------------------------------------------------------
with v (parca_kodu, ad, para_birimi, birim_fiyat_c, siparis_maliyeti_a, teslim_suresi_tau_gun, minimum_siparis, kalite_puani) as (values
  ('BD-101', 'Tedarikçi A', 'USD',  24.00,   6, 10,  500, 4),
  ('BD-101', 'Tedarikçi B', 'USD',  23.00,   8, 21,  800, 3),
  ('BD-101', 'Tedarikçi C', 'EUR',  25.00,   4,  7,  400, 5),
  ('BD-102', 'Tedarikçi A', 'USD',  48.00,   9, 12,  500, 4),
  ('BD-102', 'Tedarikçi B', 'TL',  1450.00, 12, 25,  800, 3),
  ('BD-102', 'Tedarikçi C', 'EUR',   42.00,  7,  9,  600, 5),
  ('BD-103', 'Tedarikçi A', 'USD',    1.80,  3, 14, 2000, 4),
  ('BD-103', 'Tedarikçi B', 'TL',    52.00,  5, 28, 3000, 3),
  ('BD-103', 'Tedarikçi C', 'EUR',    1.60,  2, 10, 2500, 5),
  ('BD-104', 'Tedarikçi A', 'USD',    9.50,  7, 15, 1000, 4),
  ('BD-104', 'Tedarikçi B', 'TL',   310.00,  9, 30, 1500, 3),
  ('BD-104', 'Tedarikçi C', 'EUR',    8.70,  5, 12, 1200, 5),
  ('BD-105', 'Tedarikçi A', 'USD',    6.20,  6, 18, 2000, 3),
  ('BD-105', 'Tedarikçi B', 'TL',   205.00,  8, 35, 2500, 4),
  ('BD-105', 'Tedarikçi C', 'EUR',    5.60,  4, 14, 2200, 5),
  ('CM-201', 'Tedarikçi A', 'USD',   58.00, 10, 20,  300, 4),
  ('CM-201', 'Tedarikçi B', 'TL',  1950.00, 12, 40,  400, 3),
  ('CM-201', 'Tedarikçi C', 'EUR',   54.00,  8, 15,  350, 5),
  ('CM-202', 'Tedarikçi A', 'USD',   14.00,  6, 12,  500, 4),
  ('CM-202', 'Tedarikçi B', 'TL',   480.00,  9, 22,  600, 3),
  ('CM-202', 'Tedarikçi C', 'EUR',   13.00,  5, 10,  650, 5),
  ('CM-203', 'Tedarikçi A', 'USD',    9.00,  4,  8,  800, 4),
  ('CM-203', 'Tedarikçi B', 'TL',   300.00,  6, 18,  900, 3),
  ('CM-203', 'Tedarikçi C', 'EUR',    8.20,  3,  7, 1000, 5),
  ('CM-204', 'Tedarikçi A', 'USD',   11.00,  5, 14,  600, 4),
  ('CM-204', 'Tedarikçi B', 'TL',   370.00,  7, 26,  700, 3),
  ('CM-204', 'Tedarikçi C', 'EUR',   10.00,  4, 10,  800, 5),
  ('CM-205', 'Tedarikçi A', 'USD',   32.00, 12, 28,  200, 4),
  ('CM-205', 'Tedarikçi B', 'TL',  1080.00, 14, 45,  250, 3),
  ('CM-205', 'Tedarikçi C', 'EUR',   29.00, 10, 21,  250, 5)
)
insert into public.tedarikciler
  (ad, para_birimi, birim_fiyat_c, siparis_maliyeti_a, teslim_suresi_tau_gun, minimum_siparis, kalite_puani, parca_id)
select v.ad, v.para_birimi, v.birim_fiyat_c, v.siparis_maliyeti_a, v.teslim_suresi_tau_gun, v.minimum_siparis, v.kalite_puani, p.id
from v
join public.parcalar p on p.parca_kodu = v.parca_kodu
where not exists (
  select 1 from public.tedarikciler t
  where t.parca_id = p.id and t.ad = v.ad
);

-- ---------------------------------------------------------------
-- 3) Kurlar (bugünkü tarih; 1 birim para biriminin TL karşılığı)
-- ---------------------------------------------------------------
insert into public.kurlar (para_birimi, oran, tarih) values
  ('TL',  1, current_date),
  ('USD', 35, current_date),
  ('EUR', 38, current_date)
on conflict (para_birimi, tarih) do nothing;

-- ---------------------------------------------------------------
-- 4) Üretim parametreleri (tek satır: "varsayilan")
-- ---------------------------------------------------------------
insert into public.parametreler (ad, p, c_u, a_u, i, h) values
  ('varsayilan', 120000, 22, 50, 15, null)
on conflict (ad) do nothing;

-- ---------------------------------------------------------------
-- Doğrulama (yorum satırı; isterseniz SQL Editor'de ayrıca çalıştırın)
-- Beklenen: her parça için 3 tedarikçi var ve hiçbir tedarikçinin parca_id'si boş değil.
--
-- select p.parca_kodu, count(t.id) as tedarikci_sayisi
-- from public.parcalar p
-- left join public.tedarikciler t on t.parca_id = p.id
-- where p.parca_kodu in ('BD-101','BD-102','BD-103','BD-104','BD-105',
--                        'CM-201','CM-202','CM-203','CM-204','CM-205')
-- group by p.parca_kodu
-- having count(t.id) <> 3;
-- -- Boş sonuç = tamam.
--
-- select count(*) as parca_id_bos from public.tedarikciler where parca_id is null;
-- -- 0 olmalı (bu dosyanın eklediği satırlar için; başka kayıtlar da varsa onları yoksayın).
