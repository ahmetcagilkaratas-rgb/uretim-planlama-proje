-- Üret mi, Satın Al mı? · Örnek veriyi geri alma
--
-- ornek_veri.sql ile eklenen kayıtları siler. Başka kayıtlara dokunmaz.
-- Yalnızca bu örnek parça kodlarına ait tedarikçiler ve parçalar silinir.
-- Dikkat: Bu işlem geri alınamaz. Önce gerçek veri eklediyseniz çalıştırmayın.

-- 1) Örnek parçalara bağlı tedarikçiler
delete from public.tedarikciler
where parca_id in (
  select id from public.parcalar
  where parca_kodu in ('BD-101','BD-102','BD-103','BD-104','BD-105',
                       'CM-201','CM-202','CM-203','CM-204','CM-205')
);

-- 2) Örnek parçalar
delete from public.parcalar
where parca_kodu in ('BD-101','BD-102','BD-103','BD-104','BD-105',
                     'CM-201','CM-202','CM-203','CM-204','CM-205');

-- 3) Örnek kurlar (ornek_veri.sql'in eklediği değerler, aynı tarih için)
delete from public.kurlar
where tarih = current_date
  and (para_birimi, oran) in (('TL', 1), ('USD', 35), ('EUR', 38));

-- 4) Örnek üretim parametresi
delete from public.parametreler
where ad = 'varsayilan';
