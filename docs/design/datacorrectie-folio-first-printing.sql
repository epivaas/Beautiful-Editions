-- =====================================================================================================
-- Datacorrectie The Folio Society: een First printing voor 8 gewone edities die limited editions hebben maar
-- geen printing (voorstel-datacorrectie-edities.md §8). Los van de porties van patroon B.
-- Gegenereerd door scripts/genereer-first-printing.mjs. Niet met de hand aanpassen behalve blok 1.
--
-- Per editie komt er één niet-limited subeditie bij: label "First printing: {jaar van de editie}", jaar leeg (het jaar
-- staat in het label, zoals bij alle Folio-printings), sequence_number 1, catalogusnummer C.1 en de fysieke velden
-- van de editie (binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface); de rest blijft leeg. De editie zelf verandert niet.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: de editiepagina van een van de edities (Printings of the standard edition, 1 printing).
--   Terugzetten: datacorrectie-folio-first-printing-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - als limited gemarkeerd is, geen limited subeditie heeft of al een niet-limited subeditie heeft;
--   - een ander catalogusnummer of jaar heeft dan hieronder;
--   - of als het nieuwe nummer C.1 al ergens bestaat (editions of sub_editions), of een controle achteraf faalt.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table fp_param (edition_id int primary key) on commit drop;
insert into fp_param (edition_id) values
  (3717),
  (4092),
  (4138),
  (4140),
  (4164),
  (4192),
  (4195),
  (4218)
;

-- -----------------------------------------------------------------------------------------------------
-- 2. Wat het script verwacht en maakt (niet aanpassen; genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table fp_editie (edition_id int primary key, cat text not null, jaar int not null, nieuw_nr text not null,
                             label text not null) on commit drop;
insert into fp_editie values
  (3717, '2086', 2017, '2086.1', 'First printing: 2017'),
  (4092, '2458.0', 2024, '2458.1', 'First printing: 2024'),
  (4138, '2503', 2025, '2503.1', 'First printing: 2025'),
  (4140, '2505', 2025, '2505.1', 'First printing: 2025'),
  (4164, '2530', 2025, '2530.1', 'First printing: 2025'),
  (4192, '2559', 2026, '2559.1', 'First printing: 2026'),
  (4195, '2562', 2026, '2562.1', 'First printing: 2026'),
  (4218, '2586', 2026, '2586.1', 'First printing: 2026');

-- -----------------------------------------------------------------------------------------------------
-- 3. Logboek (het herstelscript leest het), back-up van de edities en het rapport. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_first_printing (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_first_printing enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  uitgever_id int;
begin
  if not exists (select 1 from fp_param) then raise exception 'Geen edities in blok 1.'; end if;
  if exists (select 1 from fp_param p where not exists (select 1 from fp_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.catalogue_number::text as cat_db,
                  e.publication_year as jaar_db
           from fp_editie v join fp_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_first_printing x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from false then raise exception 'E% is als limited gemarkeerd.', r.edition_id; end if;
    if trim(r.cat_db) is distinct from r.cat or r.jaar_db is distinct from r.jaar then
      raise exception 'E% heeft catalogusnummer % en jaar %, verwacht % en %.', r.edition_id, r.cat_db, r.jaar_db, r.cat, r.jaar;
    end if;
    if not exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.is_limited_edition) then
      raise exception 'E% heeft geen limited subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.is_limited_edition is not true) then
      raise exception 'E% heeft al een niet-limited subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where trim(s.catalogue_number::text) = r.nieuw_nr)
       or exists (select 1 from public.editions e where trim(e.catalogue_number::text) = r.nieuw_nr) then
      raise exception 'E%: catalogusnummer % bestaat al.', r.edition_id, r.nieuw_nr;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'first printing', e
from public.editions e join fp_param p on p.edition_id = e.id;

create temp table fp_voor on commit drop as
select p.edition_id,
  (select count(*) from public.sub_editions s where s.edition_id = p.edition_id) as subs,
  (select count(*) from public.sub_editions s where s.edition_id = p.edition_id and s.is_limited_edition) as limited
from fp_param p;

create temp table fp_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 6. De wijziging: één First printing per editie
-- -----------------------------------------------------------------------------------------------------
create temp table fp_nieuw (edition_id int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, impression_label, sequence_number, catalogue_number, binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface)
  select e.id, false, v.label, 1, v.nieuw_nr, e.binding_type, e.slipcase, e.dustjacket, e.clamshell, e.size_dimensions, e.typeface
  from fp_editie v join fp_param p using (edition_id) join public.editions e on e.id = v.edition_id
  returning id, edition_id
)
insert into fp_nieuw (edition_id, sub_edition_id) select edition_id, id from nieuw;

insert into public.datacorrectie_fs_first_printing (run_at, edition_id, sub_edition_id, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, v.nieuw_nr from fp_nieuw n join fp_editie v using (edition_id);

-- -----------------------------------------------------------------------------------------------------
-- 7. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'first-printing', 'E' || v.edition_id, 1, 'subedities (limited / totaal)',
       f.limited || ' / ' || f.subs,
       (select count(*) filter (where s.is_limited_edition) || ' / ' || count(*) from public.sub_editions s where s.edition_id = v.edition_id),
       true
from fp_editie v join fp_voor f using (edition_id)
union all
select now(), 'first-printing', 'E' || v.edition_id, 2, 'nieuwe subeditie', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' "' || s.impression_label || '" '
                                   || coalesce(s.binding_type, '-') || ', ' || coalesce(s.size_dimensions, '-'), '; ')
                 from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id where n.edition_id = v.edition_id), 'geen'),
       true
from fp_editie v join fp_param p using (edition_id)
union all
select now(), 'first-printing', 'E' || v.edition_id, 101, 'CONTROLE precies één nieuwe niet-limited subeditie', null,
       x.n::text, x.n = 1
from fp_editie v join fp_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s
                    where s.edition_id = v.edition_id and s.is_limited_edition is not true) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 102, 'CONTROLE label, nummer, volgorde, jaar leeg, rest leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 1
from fp_editie v join fp_param p using (edition_id)
left join lateral (
  select count(*) as n from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  where n.edition_id = v.edition_id and s.edition_id = v.edition_id
    and s.impression_label = v.label and s.catalogue_number::text = v.nieuw_nr and s.sequence_number = 1
    and s.is_limited_edition = false and s.publication_year is null
    and s.limited_state_id is null and s.name is null and s.limited_edition_count is null
    and s.pages_description is null and s.printer is null and s.binder is null and s.notes is null
    and s.isbn is null and s.publisher_url is null
) x on true
union all
select now(), 'first-printing', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden gelijk aan de editie', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fp_editie v join fp_param p using (edition_id)
left join lateral (
  select count(*) as n from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id and (s.binding_type is distinct from e.binding_type or s.slipcase is distinct from e.slipcase or s.dustjacket is distinct from e.dustjacket or s.clamshell is distinct from e.clamshell or s.size_dimensions is distinct from e.size_dimensions or s.typeface is distinct from e.typeface)
) x on true
union all
select now(), 'first-printing', 'E' || v.edition_id, 104, 'CONTROLE limited subedities ongewijzigd in aantal', null,
       x.n::text, x.n = f.limited
from fp_editie v join fp_voor f using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = v.edition_id and s.is_limited_edition) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 105, 'CONTROLE nummer C.1 komt maar één keer voor', null,
       x.n::text, x.n = 1
from fp_editie v join fp_param p using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where trim(s.catalogue_number::text) = v.nieuw_nr)
       + (select count(*) from public.editions e where trim(e.catalogue_number::text) = v.nieuw_nr) as n
) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 106, 'CONTROLE editie zelf ongewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk
from fp_editie v join fp_param p using (edition_id)
cross join lateral (
  select (b.r)::text = e::text as gelijk
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'first printing'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'first-printing', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from fp_param)
from fp_totaal_voor t
union all
select now(), 'first-printing', 'ALLE', 901, 'CONTROLE foto''s ongewijzigd', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from fp_totaal_voor t;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'first-printing' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'first-printing')
-- order by groep, nr;
