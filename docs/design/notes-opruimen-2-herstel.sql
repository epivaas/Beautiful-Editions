-- =====================================================================================================
-- Herstel van notes-opruimen-2-*.sql: zet de oude teksten terug uit public.notes_opruimen_2_backup en haalt de
-- teruggezette porties uit de back-up (dan kan een portie opnieuw gedraaid worden). Gegenereerd door
-- scripts/genereer-notes-opruimen-2.mjs.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
--
-- Standaard alle gedraaide porties. Eén portie: haal de delete-regel in blok 1 uit commentaar.
-- Het script stopt (alles teruggedraaid) als een tekst sinds de opruiming opnieuw gewijzigd is
-- (huidige tekst ≠ nieuwe_tekst in de back-up): dan niets overschrijven, eerst bekijken.
-- =====================================================================================================

begin;

-- 0. Is er al een portie gecommit? (de back-uptabel ontstaat pas bij een droogloop of commit, en is na een droogloop leeg)
do $$
begin
  if to_regclass('public.notes_opruimen_2_backup') is null
     or not exists (select 1 from public.notes_opruimen_2_backup) then
    raise exception 'Niets te herstellen: er is nog geen portie van notes-opruimen-2 gecommit.';
  end if;
end $$;

-- 1. Welke porties
create temp table nh2_portie on commit drop as
select distinct portie from public.notes_opruimen_2_backup;
-- delete from nh2_portie where portie <> '01';   -- alleen deze portie herstellen

create temp view nh2_rijen as
select b.portie, b.tabel, b.id, b.veld, b.oude_tekst, b.nieuwe_tekst,
       case
         when b.tabel = 'editions' and b.veld = 'binding_type' then (select x.binding_type from public.editions x where x.id = b.id)
         when b.tabel = 'editions' and b.veld = 'notes' then (select x.notes from public.editions x where x.id = b.id)
         when b.tabel = 'editions' and b.veld = 'size_dimensions' then (select x.size_dimensions from public.editions x where x.id = b.id)
         when b.tabel = 'sub_editions' and b.veld = 'binding_type' then (select x.binding_type from public.sub_editions x where x.id = b.id)
         when b.tabel = 'sub_editions' and b.veld = 'impression_label' then (select x.impression_label from public.sub_editions x where x.id = b.id)
         when b.tabel = 'sub_editions' and b.veld = 'size_dimensions' then (select x.size_dimensions from public.sub_editions x where x.id = b.id)
       end as huidig
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie);

-- 2. Controles vooraf
do $$
declare fouten text;
begin
  if not exists (select 1 from nh2_rijen) then raise exception 'Geen rijen voor de gekozen porties.'; end if;
  if exists (select tabel, id, veld from nh2_rijen group by tabel, id, veld having count(*) > 1) then
    raise exception 'Een veld staat meer dan één keer in de back-up: eerst bekijken.';
  end if;
  select string_agg(portie || ' ' || tabel || ' ' || id || ' ' || veld, E'\n' order by portie, tabel, id, veld)
  into fouten from nh2_rijen where huidig is distinct from nieuwe_tekst;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd. Deze teksten zijn sinds de opruiming opnieuw gewijzigd:\n%', fouten;
  end if;
end $$;

create temp table nh2_aantal on commit drop as select count(*) as n from nh2_rijen;

-- 3. Terugzetten
update public.editions x set binding_type = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'editions' and b.veld = 'binding_type' and x.id = b.id;

update public.editions x set notes = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'editions' and b.veld = 'notes' and x.id = b.id;

update public.editions x set size_dimensions = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'editions' and b.veld = 'size_dimensions' and x.id = b.id;

update public.sub_editions x set binding_type = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'sub_editions' and b.veld = 'binding_type' and x.id = b.id;

update public.sub_editions x set impression_label = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'sub_editions' and b.veld = 'impression_label' and x.id = b.id;

update public.sub_editions x set size_dimensions = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = 'sub_editions' and b.veld = 'size_dimensions' and x.id = b.id;

-- 4. Controle achteraf
do $$
declare fouten text;
begin
  select string_agg(portie || ' ' || tabel || ' ' || id || ' ' || veld, ', ')
  into fouten from nh2_rijen where huidig is distinct from oude_tekst;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
end $$;

drop view nh2_rijen;
delete from public.notes_opruimen_2_backup where portie in (select portie from nh2_portie);

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(portie, ', ' order by portie) || ': ' || (select n from nh2_aantal) || ' velden teruggezet'
  into rapport from nh2_portie;
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou terugzetten: %', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regel uit commentaar.
-- commit;
