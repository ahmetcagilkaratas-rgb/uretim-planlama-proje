-- Üret mi, Satın Al mı? · 0004: karar günlüğü ve onay, tedarikçi performansı, fiyat geçmişi
-- Önkoşul: 0001, 0002 ve 0003 çalıştırılmış olmalı. SQL Editor'de bir kez çalıştırın.

-- 1) Karar günlüğü: satın alımcı önerir, yönetici onaylar veya reddeder
create table if not exists public.kararlar (
  id uuid primary key default gen_random_uuid(),
  tarih timestamptz not null default now(),
  parca_id uuid references public.parcalar(id) on delete set null,
  oneri text not null check (oneri in ('Üret', 'Satın al')),
  q_s numeric,
  q_u numeric,
  k_s numeric,
  k_u numeric,
  girdiler jsonb not null default '{}'::jsonb,
  gerekce text,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'onaylandi', 'reddedildi')),
  hazirlayan uuid references auth.users(id) on delete set null,
  onaylayan uuid references auth.users(id) on delete set null,
  onay_tarihi timestamptz
);

-- 2) Tedarikçi olayları: teslimat zamanlaması ve kalite sorunları
create table if not exists public.tedarikci_olaylari (
  id uuid primary key default gen_random_uuid(),
  tedarikci_id uuid not null references public.tedarikciler(id) on delete cascade,
  tarih date not null default current_date,
  tur text not null check (tur in ('teslim', 'kalite')),
  gecikme_gun numeric,
  not_metni text,
  kaydeden uuid references auth.users(id) on delete set null
);

-- 3) Tedarikçi fiyat geçmişi: fiyat veya para birimi değişince otomatik kayıt
create table if not exists public.tedarikci_fiyat_gecmisi (
  id bigint generated always as identity primary key,
  tedarikci_id uuid not null references public.tedarikciler(id) on delete cascade,
  tarih timestamptz not null default now(),
  para_birimi text not null,
  birim_fiyat_c numeric not null,
  siparis_maliyeti_a numeric not null
);

-- Mevcut tedarikçiler için ilk fiyat kaydı
insert into public.tedarikci_fiyat_gecmisi (tedarikci_id, para_birimi, birim_fiyat_c, siparis_maliyeti_a)
select t.id, t.para_birimi, t.birim_fiyat_c, t.siparis_maliyeti_a
from public.tedarikciler t
where not exists (select 1 from public.tedarikci_fiyat_gecmisi g where g.tedarikci_id = t.id);

create or replace function public.fiyat_kaydi_ekle()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.tedarikci_fiyat_gecmisi (tedarikci_id, para_birimi, birim_fiyat_c, siparis_maliyeti_a)
  values (new.id, new.para_birimi, new.birim_fiyat_c, new.siparis_maliyeti_a);
  return new;
end;
$$;

create or replace function public.fiyat_kaydi_guncelle()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.birim_fiyat_c is distinct from old.birim_fiyat_c
     or new.siparis_maliyeti_a is distinct from old.siparis_maliyeti_a
     or new.para_birimi is distinct from old.para_birimi then
    insert into public.tedarikci_fiyat_gecmisi (tedarikci_id, para_birimi, birim_fiyat_c, siparis_maliyeti_a)
    values (new.id, new.para_birimi, new.birim_fiyat_c, new.siparis_maliyeti_a);
  end if;
  return new;
end;
$$;

drop trigger if exists tedarikciler_fiyat_ekle on public.tedarikciler;
create trigger tedarikciler_fiyat_ekle
  after insert on public.tedarikciler
  for each row execute function public.fiyat_kaydi_ekle();

drop trigger if exists tedarikciler_fiyat_guncelle on public.tedarikciler;
create trigger tedarikciler_fiyat_guncelle
  after update on public.tedarikciler
  for each row execute function public.fiyat_kaydi_guncelle();

-- 4) Yetkiler (0002 ile aynı mantık: yalnızca authenticated)
grant select, insert on public.kararlar to authenticated;
grant update (durum, onaylayan, onay_tarihi) on public.kararlar to authenticated;
grant select, insert, delete on public.tedarikci_olaylari to authenticated;
grant select on public.tedarikci_fiyat_gecmisi to authenticated;

-- 5) RLS
alter table public.kararlar enable row level security;
alter table public.tedarikci_olaylari enable row level security;
alter table public.tedarikci_fiyat_gecmisi enable row level security;

create policy kararlar_okuma on public.kararlar
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy kararlar_ekleme on public.kararlar
  for insert with check (public.mevcut_rol() in ('yonetici', 'satin_alimci') and hazirlayan = auth.uid());
create policy kararlar_onay on public.kararlar
  for update using (public.mevcut_rol() = 'yonetici')
  with check (public.mevcut_rol() = 'yonetici');

create policy olaylar_okuma on public.tedarikci_olaylari
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
create policy olaylar_ekleme on public.tedarikci_olaylari
  for insert with check (public.mevcut_rol() in ('yonetici', 'satin_alimci') and kaydeden = auth.uid());
create policy olaylar_silme on public.tedarikci_olaylari
  for delete using (public.mevcut_rol() = 'yonetici');

create policy fiyat_okuma on public.tedarikci_fiyat_gecmisi
  for select using (public.mevcut_rol() in ('yonetici', 'satin_alimci'));
