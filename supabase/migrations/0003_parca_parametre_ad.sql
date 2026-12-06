-- Üret mi, Satın Al mı? · 0003: parça başına parametre ve kullanıcının kendi adını güncellemesi
-- Önkoşul: 0001 ve 0002 çalıştırılmış olmalı. Bu dosyayı SQL Editor'de bir kez çalıştırın.

-- 1) Parametreler parça ile ilişkilendirilir. parca_id boşsa genel "varsayilan" satırıdır.
alter table public.parametreler
  add column if not exists parca_id uuid references public.parcalar(id) on delete cascade;

-- Her parça için en fazla bir parametre satırı (boş parca_id değerlerine kısıt uygulanmaz).
create unique index if not exists parametreler_parca_id_key on public.parametreler (parca_id);

-- 2) Kullanıcı kendi profil satırını güncelleyebilir. Yalnızca ad_soyad sütununa yetki vardır
--    (0002), rol sütunu güncellenemez.
drop policy if exists profiles_kendi_ad_guncelleme on public.profiles;
create policy profiles_kendi_ad_guncelleme on public.profiles
  for update using (id = auth.uid())
  with check (id = auth.uid());
