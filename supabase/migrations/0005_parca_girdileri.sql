-- Üret mi, Satın Al mı? · 0005: her parçanın satın alma girdileri
-- Önkoşul: 0003 (parametreler.parca_id) çalıştırılmış olmalı. SQL Editor'de bir kez çalıştırın.
-- Parça girdileri: D (parcalar.yillik_talep_d), P, c_ü, A_ü, i, h (parametreler) ve
-- satın alma c_s, A_s (parametreler.c_s, a_s).

alter table public.parametreler add column if not exists c_s numeric check (c_s is null or c_s >= 0);
alter table public.parametreler add column if not exists a_s numeric check (a_s is null or a_s >= 0);
