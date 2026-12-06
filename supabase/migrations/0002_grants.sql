-- Yetki tanımları (grants). 0001_schema.sql çalıştırıldıktan sonra çalıştırılır.
-- anon (giriş yapmamış) rolüne hiçbir yetki verilmez. Yetkiler yalnızca giriş yapmış
-- kullanıcıya (authenticated) verilir; hangi satırlara erişeceği RLS politikalarıyla belirlenir.

grant usage on schema public to authenticated;

grant select on public.profiles          to authenticated;
grant update (ad_soyad) on public.profiles to authenticated;

grant select, insert, update, delete on public.parcalar      to authenticated;
grant select, insert, update, delete on public.tedarikciler  to authenticated;
grant select                         on public.kurlar        to authenticated;
grant select                         on public.parametreler  to authenticated;
grant select                         on public.degisiklik_gecmisi to authenticated;

-- Kurlar ve parametreler yalnızca yönetici tarafından yazılır; RLS bunu zaten zorlar.
grant insert, update, delete on public.kurlar       to authenticated;
grant insert, update, delete on public.parametreler to authenticated;

-- Değişiklik geçmişi yalnızca trigger ile yazılır (security definer); istemci yazamaz.
revoke insert, update, delete on public.degisiklik_gecmisi from authenticated;
