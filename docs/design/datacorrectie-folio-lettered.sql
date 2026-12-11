-- =====================================================================================================
-- Datacorrectie The Folio Society: Numbered en Lettered voor 2 facsimile's (FA-005 E3010, FA-007 E3048).
-- Gegenereerd door scripts/genereer-lettered.mjs. Niet met de hand aanpassen behalve blok 1.
--
-- Per editie: de bestaande subeditie wordt de Numbered (soort, naam, oplage uit de notes); er komt een Lettered bij
-- (oplage 25, catalogusnummer C.2, label "25 lettered copies not for sale"); de editie wordt een container
-- (is_limited_edition false, oplage leeg). Foto's blijven bij de Numbered. Los van de porties van patroon A.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3010 (twee limited edition-kaarten, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-lettered-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als een editie al in het logboek staat, niet bestaat of niet van
-- The Folio Society is, niet (meer) limited is, een oplage heeft, eigen foto's heeft, niet precies de verwachte ene
-- subeditie heeft (of die al een naam, soort, oplage of count_note heeft), of als C.2 al ergens bestaat.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (schrap een regel om een editie over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table fl_param (edition_id int primary key) on commit drop;
insert into fl_param (edition_id) values
  (3010),    -- FA-005
  (3048);    -- FA-007

-- -----------------------------------------------------------------------------------------------------
-- 2. Wat het script verwacht en maakt (niet aanpassen; genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table fl_editie (groep text, edition_id int primary key, cat text not null, numbered int not null,
                             numbered_cat text not null, oplage int not null, lettered_cat text not null) on commit drop;
insert into fl_editie values
  ('FA-005', 3010, '1384', 6760, '1384.1', 1750, '1384.2'),
  ('FA-007', 3048, '1422', 6801, '1422.1', 2750, '1422.2');

-- -----------------------------------------------------------------------------------------------------
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_lettered (
  run_at timestamptz not null, edition_id int not null, numbered int not null, lettered int not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_sub_editions as
  select now() as backup_at, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_lettered enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_backup_sub_editions enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  uitgever_id int;
begin
  if not exists (select 1 from fl_param) then raise exception 'Geen edities in blok 1.'; end if;
  if exists (select 1 from fl_param p where not exists (select 1 from fl_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct n from (values ('Numbered'), ('Lettered')) t(n)
           where (select count(*) from public.limited_states ls where ls.name = t.n) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.n;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db
           from fl_editie v join fl_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_lettered x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from true then raise exception 'E% is niet (meer) limited.', r.edition_id; end if;
    if r.limited_edition_count is not null then raise exception 'E% heeft een oplage (%).', r.edition_id, r.limited_edition_count; end if;
    if r.cat_db is distinct from r.cat then raise exception 'E% heeft catalogusnummer %, verwacht %.', r.edition_id, r.cat_db, r.cat; end if;
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is null) then
      raise exception 'E% heeft eigen foto''s.', r.edition_id;
    end if;
    if (select count(*) from public.sub_editions s where s.edition_id = r.edition_id) <> 1
       or not exists (select 1 from public.sub_editions s where s.id = r.numbered and s.edition_id = r.edition_id
                      and s.is_limited_edition and trim(s.catalogue_number::text) = r.numbered_cat
                      and s.limited_state_id is null and s.name is null and s.count_note is null
                      and s.limited_edition_count is null) then
      raise exception 'E%: niet precies de ene verwachte subeditie S% (leeg: soort, naam, oplage, count_note).', r.edition_id, r.numbered;
    end if;
    if exists (select 1 from public.sub_editions s where trim(s.catalogue_number::text) = r.lettered_cat)
       or exists (select 1 from public.editions e where trim(e.catalogue_number::text) = r.lettered_cat) then
      raise exception 'E%: catalogusnummer % bestaat al.', r.edition_id, r.lettered_cat;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'lettered', e from public.editions e join fl_param p on p.edition_id = e.id;
insert into public.datacorrectie_fs_backup_sub_editions (backup_at, groep, r)
select now(), 'E' || v.edition_id, s from public.sub_editions s join fl_editie v on v.numbered = s.id join fl_param p on p.edition_id = v.edition_id;

create temp table fl_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;
create temp table fl_fotos_voor on commit drop as
select v.edition_id, (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered) as n
from fl_editie v join fl_param p using (edition_id);

-- -----------------------------------------------------------------------------------------------------
-- 6. De wijzigingen
-- -----------------------------------------------------------------------------------------------------
update public.sub_editions s
set limited_state_id = (select id from public.limited_states where name = 'Numbered'),
    name = 'Numbered Edition',
    limited_edition_count = v.oplage
from fl_editie v join fl_param p using (edition_id)
where s.id = v.numbered;

create temp table fl_nieuw (edition_id int, sub_edition_id int) on commit drop;
with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, catalogue_number, impression_label, sequence_number)
  select v.edition_id, true, (select id from public.limited_states where name = 'Lettered'), 'Lettered Edition',
         25, v.lettered_cat, '25 lettered copies not for sale', coalesce(s.sequence_number, 1) + 1
  from fl_editie v join fl_param p using (edition_id) join public.sub_editions s on s.id = v.numbered
  returning id, edition_id
)
insert into fl_nieuw select edition_id, id from nieuw;

insert into public.datacorrectie_fs_lettered (run_at, edition_id, numbered, lettered)
select now(), n.edition_id, v.numbered, n.sub_edition_id from fl_nieuw n join fl_editie v using (edition_id);

update public.editions e
set is_limited_edition = false, limited_edition_count = null
from fl_param p where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 7. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'lettered', v.groep, 1, 'subedities (soort, naam, oplage, nummer)', null,
       (select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || coalesce(ls.name, '-') || ' "' || coalesce(s.name, '-')
                          || '" ' || coalesce(s.limited_edition_count::text, '-'), '; ' order by s.sequence_number, s.id)
        from public.sub_editions s left join public.limited_states ls on ls.id = s.limited_state_id where s.edition_id = v.edition_id),
       true
from fl_editie v join fl_param p using (edition_id)
union all
select now(), 'lettered', v.groep, 101, 'CONTROLE editie is container (niet limited, oplage leeg)', null,
       e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg'),
       e.is_limited_edition = false and e.limited_edition_count is null
from fl_editie v join fl_param p using (edition_id) join public.editions e on e.id = v.edition_id
union all
select now(), 'lettered', v.groep, 102, 'CONTROLE Numbered: soort, naam, oplage', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s join public.limited_states ls on ls.id = s.limited_state_id
                    where s.id = v.numbered and s.edition_id = v.edition_id and ls.name = 'Numbered'
                      and s.name = 'Numbered Edition' and s.limited_edition_count = v.oplage and s.is_limited_edition) x
union all
select now(), 'lettered', v.groep, 103, 'CONTROLE precies één nieuwe Lettered met nummer C.2', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) as n from fl_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                    join public.limited_states ls on ls.id = s.limited_state_id
                    where n.edition_id = v.edition_id and s.edition_id = v.edition_id and ls.name = 'Lettered'
                      and s.name = 'Lettered Edition' and s.limited_edition_count = 25 and s.is_limited_edition
                      and s.catalogue_number::text = v.lettered_cat and s.impression_label = '25 lettered copies not for sale') x
union all
select now(), 'lettered', v.groep, 104, 'CONTROLE twee subedities, allebei limited', null, x.n::text, x.n = 2
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) filter (where s.is_limited_edition) as n from public.sub_editions s where s.edition_id = v.edition_id) x
union all
select now(), 'lettered', v.groep, 105, 'CONTROLE nummer C.2 komt maar één keer voor', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select (select count(*) from public.sub_editions s where trim(s.catalogue_number::text) = v.lettered_cat)
                         + (select count(*) from public.editions e where trim(e.catalogue_number::text) = v.lettered_cat) as n) x
union all
select now(), 'lettered', v.groep, 106, 'CONTROLE foto''s blijven bij de Numbered', f.n::text,
       (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered)::text,
       (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered) = f.n
from fl_editie v join fl_fotos_voor f using (edition_id);

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'lettered', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from fl_param)
from fl_totaal_voor t
union all
select now(), 'lettered', 'ALLE', 901, 'CONTROLE foto''s ongewijzigd', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from fl_totaal_voor t;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || case when nr >= 100 then case when ok then '  ok' else '  FOUT' end else '' end
                    || E'\n    voor: ' || coalesce(voor, '-') || E'\n    na:   ' || coalesce(na, '-'),
                    E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'lettered' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'lettered')
-- order by groep, nr;
