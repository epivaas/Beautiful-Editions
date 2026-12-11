-- =====================================================================================================
-- Herstel The Folio Society: zet groepen terug uit de back-uptabellen van datacorrectie-folio-a-NN.sql
-- (alle porties: ze delen dezelfde back-uptabellen)
-- Gegenereerd door scripts/genereer-patroon-a.mjs.
--
-- Teruggezet per groep (editie):
--   editions:     is_limited_edition, limited_edition_count, notes
--   sub_editions: is_limited_edition, limited_state_id, name, count_note
--   photos:       edition_id, sub_edition_id, is_main
-- Daarna verdwijnen de back-uprijen van die groepen, zodat het correctiescript ze opnieuw kan verwerken.
-- Het rapport van de correctie (datacorrectie_fa_rapport) blijft staan.
--
-- Gebruik: zoals het correctiescript. Eerst blok A (droogloop), dan blok B (commit).
-- Standaard herstelt het script ALLE groepen in de back-up; beperk dat in blok 1 als het om één groep gaat.
-- Het script stopt als een rij intussen verdwenen is (dan klopt de back-up niet meer met de database).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen
-- -----------------------------------------------------------------------------------------------------
create temp table herstel_param on commit drop as
select distinct fa_edition_id as edition_id from public.datacorrectie_fa_backup_editions;
-- Alleen bepaalde groepen, bv. alleen FA-008 (editie 3552): haal de volgende regel uit commentaar.
-- delete from herstel_param where edition_id not in (3552);

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare n int;
begin
  if not exists (select 1 from herstel_param) then
    raise exception 'Niets te herstellen: de back-up is leeg (of blok 1 laat niets over).';
  end if;

  -- één back-up per editie (het correctiescript weigert een tweede, dus dit hoort altijd te kloppen)
  select count(*) into n from (
    select fa_edition_id from public.datacorrectie_fa_backup_editions b join herstel_param p on p.edition_id = b.fa_edition_id
    group by fa_edition_id having count(*) > 1) x;
  if n > 0 then raise exception '% edities staan meer dan één keer in de back-up.', n; end if;

  select count(*) into n from public.datacorrectie_fa_backup_editions b
  join herstel_param p on p.edition_id = b.fa_edition_id
  where not exists (select 1 from public.editions e where e.id = b.id);
  if n > 0 then raise exception '% edities uit de back-up bestaan niet meer.', n; end if;

  select count(*) into n from public.datacorrectie_fa_backup_sub_editions b
  join herstel_param p on p.edition_id = b.fa_edition_id
  where not exists (select 1 from public.sub_editions s where s.id = b.id);
  if n > 0 then raise exception '% subedities uit de back-up bestaan niet meer.', n; end if;

  select count(*) into n from public.datacorrectie_fa_backup_photos b
  join herstel_param p on p.edition_id = b.fa_edition_id
  where not exists (select 1 from public.photos ph where ph.id = b.id);
  if n > 0 then raise exception '% foto''s uit de back-up bestaan niet meer.', n; end if;
end $$;

-- Hoeveel rijen wijken af van de back-up, vóór het herstel (voor het rapport)
create temp table herstel_voor on commit drop as
select p.edition_id,
  (select count(*) from public.datacorrectie_fa_backup_editions b join public.editions e on e.id = b.id
   where b.fa_edition_id = p.edition_id
     and (e.is_limited_edition, e.limited_edition_count, e.notes)
         is distinct from (b.is_limited_edition, b.limited_edition_count, b.notes)) as editions,
  (select count(*) from public.datacorrectie_fa_backup_sub_editions b join public.sub_editions s on s.id = b.id
   where b.fa_edition_id = p.edition_id
     and (s.is_limited_edition, s.limited_state_id, s.name, s.count_note)
         is distinct from (b.is_limited_edition, b.limited_state_id, b.name, b.count_note)) as subs,
  (select count(*) from public.datacorrectie_fa_backup_photos b join public.photos ph on ph.id = b.id
   where b.fa_edition_id = p.edition_id
     and (ph.edition_id, ph.sub_edition_id, ph.is_main)
         is distinct from (b.edition_id, b.sub_edition_id, b.is_main)) as fotos
from herstel_param p;

-- -----------------------------------------------------------------------------------------------------
-- 3. Terugzetten
-- -----------------------------------------------------------------------------------------------------
update public.editions e
set is_limited_edition = b.is_limited_edition,
    limited_edition_count = b.limited_edition_count,
    notes = b.notes
from public.datacorrectie_fa_backup_editions b
join herstel_param p on p.edition_id = b.fa_edition_id
where e.id = b.id;

update public.sub_editions s
set is_limited_edition = b.is_limited_edition,
    limited_state_id = b.limited_state_id,
    name = b.name,
    count_note = b.count_note
from public.datacorrectie_fa_backup_sub_editions b
join herstel_param p on p.edition_id = b.fa_edition_id
where s.id = b.id;

update public.photos ph
set edition_id = b.edition_id,
    sub_edition_id = b.sub_edition_id,
    is_main = b.is_main
from public.datacorrectie_fa_backup_photos b
join herstel_param p on p.edition_id = b.fa_edition_id
where ph.id = b.id;

-- -----------------------------------------------------------------------------------------------------
-- 4. Rapport en controles achteraf: na het herstel wijkt niets meer af van de back-up
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fa_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fa_rapport enable row level security;

insert into public.datacorrectie_fa_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'editie ' || v.edition_id, x.nr, x.onderdeel, x.voor::text, x.na::text, x.na = 0
from herstel_voor v
cross join lateral (
  select 1 as nr, 'editierij wijkt af van de back-up' as onderdeel, v.editions as voor,
    (select count(*) from public.datacorrectie_fa_backup_editions b join public.editions e on e.id = b.id
   where b.fa_edition_id = v.edition_id
     and (e.is_limited_edition, e.limited_edition_count, e.notes)
         is distinct from (b.is_limited_edition, b.limited_edition_count, b.notes)) as na
  union all
  select 2, 'subedities wijken af van de back-up', v.subs,
    (select count(*) from public.datacorrectie_fa_backup_sub_editions b join public.sub_editions s on s.id = b.id
   where b.fa_edition_id = v.edition_id
     and (s.is_limited_edition, s.limited_state_id, s.name, s.count_note)
         is distinct from (b.is_limited_edition, b.limited_state_id, b.name, b.count_note))
  union all
  select 3, 'foto''s wijken af van de back-up', v.fotos,
    (select count(*) from public.datacorrectie_fa_backup_photos b join public.photos ph on ph.id = b.id
   where b.fa_edition_id = v.edition_id
     and (ph.edition_id, ph.sub_edition_id, ph.is_main)
         is distinct from (b.edition_id, b.sub_edition_id, b.is_main))
) x;

insert into public.datacorrectie_fa_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'ALLE', 902, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n')
  into fouten
  from public.datacorrectie_fa_rapport where run_at = now() and script = 'herstel' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
end $$;

-- 5. De back-up van de herstelde groepen opruimen (pas na de controles)
delete from public.datacorrectie_fa_backup_photos b using herstel_param p where b.fa_edition_id = p.edition_id;
delete from public.datacorrectie_fa_backup_sub_editions b using herstel_param p where b.fa_edition_id = p.edition_id;
delete from public.datacorrectie_fa_backup_editions b using herstel_param p where b.fa_edition_id = p.edition_id;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ': voor ' || coalesce(voor, '-') || ', na ' || coalesce(na, '-'),
                    E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fa_rapport where run_at = now() and script = 'herstel';
  raise exception E'DROOGLOOP HERSTEL, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fa_rapport
-- where script = 'herstel' and run_at = (select max(run_at) from public.datacorrectie_fa_rapport where script = 'herstel')
-- order by groep, nr;
