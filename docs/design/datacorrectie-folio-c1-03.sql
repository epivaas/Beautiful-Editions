-- =====================================================================================================
-- Datacorrectie The Folio Society, ronde C1, portie 03 van 05: 10 limited edities zonder subeditie.
-- Gegenereerd door scripts/genereer-folio-c1.mjs uit folio-ronde-47-66.csv (ronde = C1). Niet met de hand aanpassen
-- behalve blok 1; pas anders het csv aan en genereer opnieuw. Onderzoek en besluiten: folio-ronde-47-66.md.
--
-- Per editie: een nieuwe limited subeditie met soort, naam, oplage (of count_note) en label uit het csv, het hele
-- catalogusnummer van de editie (geen .1; alleen 1002.5 krijgt de geneste vorm 1002.5.1; E874 krijgt 407.0, dat
-- ook 34 subedities van de toneelstukken dragen: dat mag, die blijven onaangeroerd), notes uit het csv,
-- sequence_number 1, jaar leeg, en de fysieke velden van de editie
-- (binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface). De eigen foto's van de editie gaan naar die subeditie (is_main blijft).
-- De editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/2277 (één limited edition-kaart met de foto's, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-c1-herstel.sql (één herstelscript voor alle porties).
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - niet limited gemarkeerd is, al een subeditie heeft, of een ander nummer, jaar of andere oplage heeft dan hieronder;
--   - foto's heeft die ook aan een subeditie hangen;
--   - als het nieuwe nummer al gebruikt wordt door een subeditie (waar dan ook) of door een andere editie: de
--     foutmelding zegt welke rij het is (bij een gedeeld nummer: als het niet precies het verwachte aantal
--     subedities van andere edities is);
--   - of als een controle achteraf faalt (één nieuwe subeditie, velden, foto's, catalogusnummers, de editie zelf).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table c1_param (edition_id int primary key) on commit drop;
insert into c1_param (edition_id) values
  (2277),    -- Leaves from the Journal of Our Life in the Highlands from 1848 to 1861
  (2726),    -- Tractatus de Herbis
  (2792),    -- The life of Saint Edmund, king & martyr. 2 vols (see below).
  (2940),    -- A Dictionary of the English Language: In Which the Words Are Deduced f
  (2974),    -- The Surinam Album
  (3126),    -- Les Misérables
  (3144),    -- Alice's Adventures Under Ground
  (3177),    -- King Henry's Map of the British Isles
  (3279),    -- The Aeneid
  (874);    -- The Folio Press Shakespeare

-- -----------------------------------------------------------------------------------------------------
-- 2. Wat het script verwacht en maakt (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table c1_editie (
  edition_id int primary key, cat text not null, jaar int not null, oplage_editie int,
  state text not null, name text not null, oplage int, count_note text, nieuw_nr text not null, label text not null,
  notes text, gedeeld int not null
) on commit drop;
insert into c1_editie values
  (2277, '1106.0', 2002, 1850, 'Numbered', 'Numbered Edition', 1850, 'Plus 50 unnumbered copies for private distribution.', '1106',
   'Limited to 1850 numbered copies',
   null, 0),
  (2726, '1132.0', 2003, null, 'Numbered', 'Numbered Edition', 1000, 'Plus 100 copies for private distribution.', '1132',
   '1000 numbered copies',
   null, 0),
  (2792, '1183', 2004, 1010, 'Limited', 'Limited Edition', 1010, null, '1183',
   '1010 copies bound for The Folio Society',
   'A further 1000 copies were published by the British Library in a different binding (Folio 78).', 0),
  (2940, '1314', 2006, 1000, 'Numbered', 'Numbered Edition', 1000, null, '1314',
   'Limited to 1000 numbered copies',
   null, 0),
  (2974, '1348', 2006, 1000, 'Limited', 'Limited Edition', 1000, null, '1348',
   'Limited to 1000 copies',
   null, 0),
  (3126, '1500.0', 2008, 1750, 'Numbered', 'Numbered Edition', 1750, null, '1500',
   'Limited to 1750 numbered copies',
   null, 0),
  (3144, '1517.0', 2008, 3750, 'Limited', 'Limited Edition', 3750, null, '1517',
   'Limited to 3750 copies',
   null, 0),
  (3177, '1549', 2009, 2750, 'Limited', 'Limited Edition', 2750, null, '1549',
   'Limited to 2750 copies',
   null, 0),
  (3279, '1649.0', 2010, 1750, 'Numbered', 'Numbered Edition', 1750, null, '1649',
   'Limited to 1750 numbered copies',
   null, 0),
  (874, '407.0', 1976, null, 'Limited', 'Limited Edition', 675, null, '407.0',
   'Limited to 675 sets',
   'Some Folio prospectuses give 750 sets.', 34);

-- -----------------------------------------------------------------------------------------------------
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_c1 (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_photos as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_c1 enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_backup_photos enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  uitgever_id int;
  bezet text;
  n_gedeeld int;
begin
  if not exists (select 1 from c1_param) then raise exception 'Geen edities in blok 1.'; end if;
  if (select count(*) from c1_param) > 10 then raise exception 'Meer dan 10 edities in blok 1: verdeel in porties.'; end if;
  if exists (select 1 from c1_param p where not exists (select 1 from c1_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct v.state from c1_editie v join c1_param p using (edition_id)
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db, e.publication_year as jaar_db
           from c1_editie v join c1_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_c1 x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from true then raise exception 'E% is niet limited gemarkeerd.', r.edition_id; end if;
    if r.cat_db is distinct from r.cat or r.jaar_db is distinct from r.jaar then
      raise exception 'E% heeft catalogusnummer % en jaar %, verwacht % en %.', r.edition_id, r.cat_db, r.jaar_db, r.cat, r.jaar;
    end if;
    if r.limited_edition_count is distinct from r.oplage_editie then
      raise exception 'E% heeft oplage %, verwacht %.', r.edition_id, r.limited_edition_count, r.oplage_editie;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id) then
      raise exception 'E% heeft al een subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is not null) then
      raise exception 'E% heeft foto''s die ook aan een subeditie hangen.', r.edition_id;
    end if;
    -- het nieuwe nummer mag nergens anders in gebruik zijn (de editie zelf draagt het, dat is het patroon);
    -- bij een uitdrukkelijk gedeeld nummer: precies r.gedeeld subedities (van andere edities) en geen andere editie
    select string_agg(x.wat, '; '), count(*) filter (where x.soort = 's') into bezet, n_gedeeld from (
      select 's' as soort, 'subeditie S' || s.id || ' van E' || s.edition_id || ' ' || coalesce(e.title, '?') || ' ("'
             || coalesce(s.impression_label, s.name, '') || '")' as wat
      from public.sub_editions s left join public.editions e on e.id = s.edition_id
      where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(r.nieuw_nr, '\.0$', '')
      union all
      select 'e', 'editie E' || e.id || ' ' || e.title
      from public.editions e
      where e.id <> r.edition_id
        and regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(r.nieuw_nr, '\.0$', '')
    ) x;
    if r.gedeeld > 0 then
      if n_gedeeld <> r.gedeeld or exists (select 1 from public.editions e where e.id <> r.edition_id
                 and regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(r.nieuw_nr, '\.0$', '')) then
        raise exception 'E%: nummer % mag alleen gedeeld worden met % subedities, maar het is in gebruik door %.',
          r.edition_id, r.nieuw_nr, r.gedeeld, bezet;
      end if;
    elsif bezet is not null then
      raise exception 'E%: nummer % is al in gebruik door %.', r.edition_id, r.nieuw_nr, bezet;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'c1', e from public.editions e join c1_param p on p.edition_id = e.id;

insert into public.datacorrectie_fs_backup_photos (backup_at, groep, r)
select now(), 'C1-E' || ph.edition_id, ph from public.photos ph join c1_param p on p.edition_id = ph.edition_id;

create temp table c1_voor on commit drop as
select p.edition_id,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id) as fotos,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id and ph.is_main) as hoofd
from c1_param p;

create temp table c1_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 6. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- 6a. Eén nieuwe limited subeditie per editie
create temp table c1_nieuw (edition_id int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, count_note,
     catalogue_number, impression_label, notes, sequence_number, binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface)
  select e.id, true, ls.id, v.name, v.oplage, v.count_note, v.nieuw_nr, v.label, v.notes, 1, e.binding_type, e.slipcase, e.dustjacket, e.clamshell, e.size_dimensions, e.typeface
  from c1_editie v join c1_param p using (edition_id)
  join public.editions e on e.id = v.edition_id
  join public.limited_states ls on ls.name = v.state
  returning id, edition_id
)
insert into c1_nieuw (edition_id, sub_edition_id) select edition_id, id from nieuw;

insert into public.datacorrectie_fs_c1 (run_at, edition_id, sub_edition_id, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, v.nieuw_nr from c1_nieuw n join c1_editie v using (edition_id);

-- 6b. De eigen foto's van de editie naar de nieuwe subeditie; is_main blijft alleen als die er nog geen heeft
update public.photos ph
set sub_edition_id = n.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = n.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from c1_nieuw n
where ph.edition_id = n.edition_id
  and ph.sub_edition_id is null;

-- 6c. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from c1_param p
where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 7. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c1', 'E' || v.edition_id, 1, 'nieuwe subeditie', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || ls.name || ' "' || s.name || '" '
                                   || coalesce(s.limited_edition_count::text, '-') || coalesce(' (' || s.count_note || ')', '')
                                   || ', "' || s.impression_label || '", ' || coalesce(s.binding_type, '-') || ', '
                                   || coalesce(s.size_dimensions, '-') || coalesce(', notes: ' || s.notes, ''), '; ')
                 from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                 left join public.limited_states ls on ls.id = s.limited_state_id
                 where n.edition_id = v.edition_id), 'geen'),
       true
from c1_editie v join c1_param p using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 2, 'editie (limited / oplage)',
       'true / ' || coalesce(v.oplage_editie::text, 'leeg'),
       (select e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg') from public.editions e where e.id = v.edition_id),
       true
from c1_editie v join c1_param p using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 3, 'foto''s (hoofdfoto''s): editie → subeditie',
       f.fotos || ' (' || f.hoofd || ') op de editie',
       (select count(*) || ' (' || count(*) filter (where ph.is_main) || ') op de subeditie'
        from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id),
       true
from c1_editie v join c1_voor f using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 101, 'CONTROLE precies één subeditie, de nieuwe', null, x.n::text,
       x.n = 1 and exists (select 1 from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                           where n.edition_id = v.edition_id and s.edition_id = v.edition_id)
from c1_editie v join c1_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = v.edition_id) x
union all
select now(), 'c1', 'E' || v.edition_id, 102, 'CONTROLE soort, naam, oplage, count_note, label, notes, volgorde; jaar en rest leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 1
from c1_editie v join c1_param p using (edition_id)
left join lateral (
  select count(*) as n from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.limited_states ls on ls.id = s.limited_state_id
  where n.edition_id = v.edition_id and s.is_limited_edition = true and ls.name = v.state and s.name = v.name
    and s.limited_edition_count is not distinct from v.oplage and s.count_note is not distinct from v.count_note
    and s.impression_label = v.label and s.sequence_number = 1 and s.publication_year is null
    and s.impression_number is null and s.limitation_number is null and s.isbn is null and s.details is null
    and s.publisher_url is null and s.pages_description is null and s.printer is null and s.binder is null
    and s.notes is not distinct from v.notes
) x on true
union all
select now(), 'c1', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden gelijk aan de editie', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from c1_editie v join c1_param p using (edition_id)
left join lateral (
  select count(*) as n from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id and (s.binding_type is distinct from e.binding_type or s.slipcase is distinct from e.slipcase or s.dustjacket is distinct from e.dustjacket or s.clamshell is distinct from e.clamshell or s.size_dimensions is distinct from e.size_dimensions or s.typeface is distinct from e.typeface)
) x on true
union all
select now(), 'c1', 'E' || v.edition_id, 104, 'CONTROLE alle foto''s op de nieuwe subeditie, geen meer op de editie', null,
       x.op_sub || ' / ' || x.op_editie || ' / ' || x.hoofd,
       x.op_sub = f.fotos and x.op_editie = 0 and x.hoofd = f.hoofd
from c1_editie v join c1_voor f using (edition_id)
cross join lateral (
  select (select count(*) from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id) as op_sub,
         (select count(*) from public.photos ph where ph.edition_id = v.edition_id) as op_editie,
         (select count(*) from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id
          where n.edition_id = v.edition_id and ph.is_main) as hoofd
) x
union all
select now(), 'c1', 'E' || v.edition_id, 105, 'CONTROLE catalogusnummers: editie ongewijzigd, subeditie = voorgesteld nummer, nergens dubbel (behalve uitdrukkelijk gedeeld)', null,
       x.cat_e || ' / ' || coalesce(x.cat_s, '-') || ' / ' || x.n,
       x.cat_e = v.cat and x.cat_s = v.nieuw_nr and x.n = 1 + v.gedeeld
from c1_editie v join c1_param p using (edition_id)
cross join lateral (
  select (select trim(e.catalogue_number::text) from public.editions e where e.id = v.edition_id) as cat_e,
         (select s.catalogue_number::text from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id where n.edition_id = v.edition_id) as cat_s,
         (select count(*) from public.sub_editions s
          where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(v.nieuw_nr, '\.0$', '')) as n
) x
union all
select now(), 'c1', 'E' || v.edition_id, 106, 'CONTROLE editie: alleen vlag en oplage gewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk and x.vlag
from c1_editie v join c1_param p using (edition_id)
cross join lateral (
  select (to_jsonb(b.r) - 'is_limited_edition' - 'limited_edition_count') = (to_jsonb(e) - 'is_limited_edition' - 'limited_edition_count') as gelijk,
         e.is_limited_edition = false and e.limited_edition_count is null as vlag
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'c1'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c1', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from c1_param)
from c1_totaal_voor t
union all
select now(), 'c1', 'ALLE', 901, 'CONTROLE foto''s in de hele database', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from c1_totaal_voor t
union all
select now(), 'c1', 'ALLE', 902, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c1' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c1')
-- order by groep, nr;
