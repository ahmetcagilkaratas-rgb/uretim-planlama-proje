-- Üret mi, Satın Al mı? · Veritabanı şeması, RLS ve değişiklik geçmişi
-- Not: Bu dosya Supabase SQL editöründe veya `supabase db push` ile çalıştırılır.
-- Tüm tablolarda RLS açıktır. Service role anahtarı bu dosyada ya da tarayıcıda kullanılmaz.

-- ---------------------------------------------------------------
-- Tablolar
-- ---------------------------------------------------------------

-- Kullanıcı rolleri. auth.users ile birebir eşleşir.
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  ad_soyad    text,
  rol         text not null default 'satin_alimci'
              check (rol in ('yonetici', 'satin_alimci')),
  olusturma   timestamptz not null default now()
);

-- Parçalar
create table if not exists public.parcalar (
  id               uuid primary key default gen_random_uuid(),
  parca_kodu       text not null unique,
  parca_adi        text not null,
  birim            text not null default 'adet',
  urun             text,
  yillik_talep_d   numeric not null check (yillik_talep_d >= 0),   -- D
  emniyet_stogu    numeric not null default 0 check (emniyet_stogu >= 0),
  guncelleme       timestamptz not null default now()
);

-- Tedarikçiler (her satır kendi c ve A değerleriyle çalışır)
create table if not exists public.tedarikciler (
  id                    uuid primary key default gen_random_uuid(),
  ad                    text not null,
  para_birimi           text not null default 'USD' check (para_birimi in ('TL', 'USD', 'EUR')),
  birim_fiyat_c         numeric not null check (birim_fiyat_c >= 0),          -- c
  siparis_maliyeti_a    numeric not null check (siparis_maliyeti_a >= 0),     -- A
  teslim_suresi_tau_gun numeric not null default 0 check (teslim_suresi_tau_gun >= 0), -- τ (gün)
  minimum_siparis       numeric not null default 0 check (minimum_siparis >= 0),
  kalite_puani          integer not null default 3 check (kalite_puani between 1 and 5),
  parca_id              uuid references public.parcalar(id) on delete cascade,
  guncelleme            timestamptz not null default now()
);

-- Tarihli kur geçmişi (TL/USD/EUR)
create table if not exists public.kurlar (
  id            uuid primary key default gen_random_uuid(),
  para_birimi   text not null check (para_birimi in ('TL', 'USD', 'EUR')),
  oran          numeric not null check (oran > 0),
  tarih         date not null default current_date,
  unique (para_birimi, tarih)
);

-- Üretim tarafı parametreleri (yalnızca yönetici yazar)
create table if not exists public.parametreler (
  id      uuid primary key default gen_random_uuid(),
  ad      text not null unique,      -- örn. 'varsayilan'
  p       numeric not null check (p > 0),        -- üretim hızı P
  c_u     numeric not null check (c_u >= 0),     -- üretim birim maliyeti c_ü
  a_u     numeric not null check (a_u >= 0),     -- üretim hazırlık maliyeti A_ü
  i       numeric not null check (i >= 0),       -- taşıma oranı
  h       numeric check (h is null or h >= 0),   -- doğrudan h (girilirse)
  guncelleme timestamptz not null default now()
);

-- Değişiklik geçmişi
create table if not exists public.degisiklik_gecmisi (
  id           bigint generated always as identity primary key,
  tablo_adi    text not null,
  kayit_id     uuid not null,
  eski_deger   jsonb,
  yeni_deger   jsonb,
  kullanici_id uuid,
  zaman        timestamptz not null default now()
);

-- ---------------------------------------------------------------
-- Yardımcı fonksiyonlar
-- ---------------------------------------------------------------

-- Oturumdaki kullanıcının rolü. security definer: RLS politikalarının kendi
-- kendini tetiklemesini önler.
create or replace function public.mevcut_rol()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select rol from public.profiles where id = auth.uid();
$$;

-- Yeni kayıt olan kullanıcı için profil oluşturur (varsayılan: satin_alimci).
create or replace function public.yeni_kullanici_profili()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, ad_soyad, rol)
  values (new.id, coalesce(new.raw_user_meta_data->>'ad_soyad', new.email), 'satin_alimci');
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.yeni_kullanici_profili();

-- Güncellemeleri degisiklik_gecmisi tablosuna yazar.
create or replace function public.degisiklik_kaydet()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.degisiklik_gecmisi (tablo_adi, kayit_id, eski_deger, yeni_deger, kullanici_id)
  values (tg_table_name, new.id, to_jsonb(old), to_jsonb(new), auth.uid());
  return new;
end;
$$;

drop trigger if exists tedarikciler_gecmis on public.tedarikciler;
create trigger tedarikciler_gecmis
  after update on public.tedarikciler
  for each row execute function public.degisiklik_kaydet();

drop trigger if exists parcalar_gecmis on public.parcalar;
create trigger parcalar_gecmis
  after update on public.parcalar
  for each row execute function public.degisiklik_kaydet();

-- ---------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------

alter table public.profiles          enable row level security;
alter table public.parcalar          enable row level security;
alter table public.tedarikciler      enable row level security;
alter table public.kurlar            enable row level security;
alter table public.parametreler      enable row level security;
alter table public.degisiklik_gecmisi enable row level security;

-- profiles: herkes yalnızca kendi kaydını okur; yönetici hepsini okur ve yazar.
create policy profiles_kendi_okuma on public.profiles
  for select using (id = auth.uid() or public.mevcut_rol() = 'yonetici');
create policy profiles_yonetici_yazma on public.profiles
  for all using (public.mevcut_rol() = 'yonetici')
  with check (public.mevcut_rol() = 'yonetici');

-- parcalar ve tedarikciler: yönetici tam yetkili; satın alımcı okur, ekler, günceller.
create policy parcalar_okuma on public.parcalar
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy parcalar_yazma on public.parcalar
  for insert with check (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy parcalar_guncelleme on public.parcalar
  for update using (public.mevcut_rol() in ('yonetici', 'satin_alimci'))
  with check (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy parcalar_silme on public.parcalar
  for delete using (public.mevcut_rol() = 'yonetici');

create policy tedarikciler_okuma on public.tedarikciler
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy tedarikciler_yazma on public.tedarikciler
  for insert with check (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy tedarikciler_guncelleme on public.tedarikciler
  for update using (public.mevcut_rol() in ('yonetici', 'satin_alimci'))
  with check (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy tedarikciler_silme on public.tedarikciler
  for delete using (public.mevcut_rol() = 'yonetici');

-- kurlar ve parametreler: satın alımcı yalnızca okur (varsayım, onay bekliyor).
create policy kurlar_okuma on public.kurlar
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy kurlar_yonetici_yazma on public.kurlar
  for all using (public.mevcut_rol() = 'yonetici')
  with check (public.mevcut_rol() = 'yonetici');

create policy parametreler_okuma on public.parametreler
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy parametreler_yonetici_yazma on public.parametreler
  for all using (public.mevcut_rol() = 'yonetici')
  with check (public.mevcut_rol() = 'yonetici');

-- degisiklik_gecmisi: yalnızca yönetici okur. Yazma yalnızca trigger'dan (security definer).
create policy gecmis_yonetici_okuma on public.degisiklik_gecmisi
  for select using (public.mevcut_rol() = 'yonetici');

-- ---------------------------------------------------------------
-- Gerçek zamanlı yayın (Realtime)
-- ---------------------------------------------------------------

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'tedarikciler'
  ) then
    alter publication supabase_realtime add table public.tedarikciler;
  end if;
end;
$$;
