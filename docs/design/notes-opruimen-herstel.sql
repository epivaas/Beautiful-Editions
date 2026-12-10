-- =====================================================================================================
-- Herstel van notes-opruimen.sql: zet de oude teksten terug uit public.notes_opruimen_backup.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
--
-- Standaard de laatste run. Een andere run: vul in blok 1 het run_at-tijdstip in.
-- Het script stopt (alles teruggedraaid) als een tekst sinds de opruiming opnieuw gewijzigd is
-- (huidige tekst ≠ nieuwe_tekst in de back-up): dan niets overschrijven, eerst bekijken.
-- =====================================================================================================

begin;

-- 0. Is er al een opruiming gecommit? (de back-uptabel ontstaat pas bij blok B van notes-opruimen.sql)
do $$
begin
  if to_regclass('public.notes_opruimen_backup') is null then
    raise exception 'Niets te herstellen: public.notes_opruimen_backup bestaat niet. notes-opruimen.sql is nog niet gecommit (een droogloop laat geen back-up achter).';
  end if;
end $$;

-- 1. Welke run
create temp table nh_run on commit drop as
select max(run_at) as run_at from public.notes_opruimen_backup;
-- Andere run: vervang de regel hierboven door bv.
-- select '2026-12-10 14:00:00+00'::timestamptz as run_at;

create temp view nh_rijen as
select b.tabel, b.id, b.veld, b.oude_tekst, b.nieuwe_tekst,
       case
         when b.tabel = 'editions' and b.veld = 'notes'   then (select e.notes   from public.editions e where e.id = b.id)
         when b.tabel = 'editions' and b.veld = 'details' then (select e.details from public.editions e where e.id = b.id)
         when b.tabel = 'sub_editions' and b.veld = 'impression_label'
                                                          then (select s.impression_label from public.sub_editions s where s.id = b.id)
       end as huidig
from public.notes_opruimen_backup b
where b.run_at = (select run_at from nh_run);

-- 2. Controles vooraf
do $$
declare fouten text; aantal int;
begin
  if (select run_at from nh_run) is null then
    raise exception 'Geen back-up gevonden in public.notes_opruimen_backup.';
  end if;
  select count(*) into aantal from nh_rijen;
  select string_agg(tabel || ' ' || id || ' ' || veld, E'\n' order by tabel, veld, id)
  into fouten from nh_rijen where huidig is distinct from nieuwe_tekst;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd. Deze teksten zijn sinds de opruiming opnieuw gewijzigd:\n%', fouten;
  end if;
end $$;

-- 3. Terugzetten
update public.editions e set notes = b.oude_tekst
from public.notes_opruimen_backup b
where b.run_at = (select run_at from nh_run) and b.tabel = 'editions' and b.veld = 'notes' and e.id = b.id;

update public.editions e set details = b.oude_tekst
from public.notes_opruimen_backup b
where b.run_at = (select run_at from nh_run) and b.tabel = 'editions' and b.veld = 'details' and e.id = b.id;

update public.sub_editions s set impression_label = b.oude_tekst
from public.notes_opruimen_backup b
where b.run_at = (select run_at from nh_run) and b.tabel = 'sub_editions' and b.veld = 'impression_label' and s.id = b.id;

-- 4. Controle achteraf
do $$
declare fouten text;
begin
  select string_agg(tabel || ' ' || id || ' ' || veld, ', ')
  into fouten from nh_rijen where huidig is distinct from oude_tekst;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(tabel || '.' || veld || ': ' || n || ' rijen teruggezet', E'\n' order by tabel, veld)
  into rapport
  from (select tabel, veld, count(*) as n from nh_rijen group by tabel, veld) x;
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou terugzetten:\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- drop view nh_rijen;
-- commit;
-- select 'hersteld' as status, (select max(run_at) from public.notes_opruimen_backup) as run_at;
