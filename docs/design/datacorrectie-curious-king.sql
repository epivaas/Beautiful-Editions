-- =====================================================================================================
-- Datacorrectie Curious King, patroon A (voorstel-datacorrectie-edities.md §4, §5, §6, §7)
-- Bron: de CK-rijen van datacorrectie-edities-voorstel.csv. Er verhuist niets en er verdwijnen geen rijen:
-- alleen vlaggen, soort, naam en count_note veranderen (en bij CK-001 de notes en één foto).
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Vul in blok 1 de edition-id's in. Standaard alleen 605 (CK-002, de proef).
--   2. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   3. Proef: zelfde edition-id's, zet blok A in commentaar en haal blok B uit commentaar.
--      Daarna de site nakijken (editiepagina, titelpagina, fotopagina). De cache van de
--      overzichten en de zoekindex loopt tot een uur achter.
--   4. Rest: de andere edition-id's in blok 1, eerst weer als droogloop.
--   Terugzetten: datacorrectie-curious-king-herstel.sql.
--
-- De SQL-editor toont alleen het resultaat van de laatste opdracht. Daarom komt het rapport bij de
-- droogloop als foutmelding, en bij commit als query ná de commit (het staat dan in een tabel).
--
-- Het script stopt (alles teruggedraaid) als:
--   - een edition-id geen editie van Curious King is, niet in het csv staat of al verwerkt is;
--   - de oplage van de editie niet meer klopt met het csv;
--   - de oplage van de editie niet gelijk is aan de som van de subedities, of een subeditie geen oplage
--     heeft, tenzij de editie in blok 1b staat (Eric heeft bepaald hoe het totaal bewaard blijft);
--   - de subedities in de database niet dezelfde zijn als in het csv;
--   - name of count_note van een subeditie al ingevuld is (dan niets overschrijven);
--   - een editie eigen foto's heeft zonder doel in blok 1c;
--   - een controle na de wijziging faalt (catalogusnummers, eigenaars van foto's, vlaggen).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (de enige plek om in te vullen)
-- -----------------------------------------------------------------------------------------------------
create temp table ck_param (edition_id int primary key) on commit drop;

insert into ck_param (edition_id) values
   
  (606), (607), (608), (609), (610), (611), (612), (613), (614), (615), (616), (618),(604),(617) 
;

-- 1b. Edities waar een afwijkende of ontbrekende oplage is toegestaan, omdat Eric heeft bepaald hoe het
--     totaal bewaard blijft. 604: de 26 komt in notes (§7). 617 staat er pas in als Eric akkoord is:
--     S621 (Artist Edition) heeft geen oplage; 412 = 350 + 52 + 10 zonder de Artist Edition.
create temp table ck_oplage_uitzondering (edition_id int primary key) on commit drop;
insert into ck_oplage_uitzondering (edition_id) values
  (604),
  (617)
;

-- 1c. Foto's die op de editie zelf staan: naar welke subeditie (§7: Ready Player One → Deluxe Edition).
create temp table ck_foto_doel (edition_id int primary key, sub_edition_id int not null) on commit drop;
insert into ck_foto_doel values (604, 1483);

-- 1d. Tekst die aan notes van de editie wordt toegevoegd (§7).
create temp table ck_notes (edition_id int primary key, tekst text not null) on commit drop;
insert into ck_notes values
  (604, '26 copies in total: 6 Deluxe and 20 Signed or Unsigned First Edition, split unknown, the majority signed');

-- -----------------------------------------------------------------------------------------------------
-- 2. Het voorstel uit het csv (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table ck_container (groep text, edition_id int primary key, oplage int) on commit drop;
insert into ck_container values
  ('CK-001', 604, 26),
  ('CK-002', 605, 676),
  ('CK-003', 606, 732),
  ('CK-004', 607, 336),
  ('CK-005', 608, 676),
  ('CK-006', 609, 726),
  ('CK-007', 610, 326),
  ('CK-008', 611, 1026),
  ('CK-009', 612, 676),
  ('CK-010', 613, 726),
  ('CK-011', 614, 1026),
  ('CK-012', 615, 726),
  ('CK-013', 616, 326),
  ('CK-014', 617, 412),
  ('CK-015', 618, 1026);

create temp table ck_sub (
  groep text, edition_id int, sub_edition_id int primary key, state text not null, name text not null, count_note text
) on commit drop;
insert into ck_sub values
  ('CK-001', 604, 595, 'Standard', 'Unsigned First Edition', '20 copies together with the Signed First Edition'),
  ('CK-001', 604, 596, 'Standard', 'Signed First Edition', '20 copies together with the Unsigned First Edition'),
  ('CK-001', 604, 1483, 'Deluxe', 'Deluxe Edition', null),
  ('CK-002', 605, 597, 'Standard', 'Standard Edition', null),
  ('CK-002', 605, 598, 'Numbered', 'Numbered Edition', null),
  ('CK-002', 605, 1484, 'Lettered', 'Lettered Edition', null),
  ('CK-003', 606, 599, 'Standard', 'Standard Edition', null),
  ('CK-003', 606, 600, 'Numbered', 'Numbered Edition', null),
  ('CK-003', 606, 601, 'Lettered', 'Lettered Edition', null),
  ('CK-003', 606, 1485, 'Roman Numeral', 'Roman Numeral Edition', null),
  ('CK-004', 607, 602, 'Numbered', 'Numbered Edition', null),
  ('CK-004', 607, 603, 'Lettered', 'Lettered Edition', null),
  ('CK-004', 607, 1486, 'Roman Numeral', 'Roman Numeral Edition', null),
  ('CK-005', 608, 604, 'Standard', 'Standard Edition', null),
  ('CK-005', 608, 605, 'Numbered', 'Numbered Edition', null),
  ('CK-005', 608, 1487, 'Lettered', 'Lettered Edition', null),
  ('CK-006', 609, 606, 'Standard', 'Standard Edition', null),
  ('CK-006', 609, 607, 'Numbered', 'Numbered Edition', null),
  ('CK-006', 609, 1488, 'Lettered', 'Lettered Edition', null),
  ('CK-007', 610, 608, 'Numbered', 'Numbered Edition', null),
  ('CK-007', 610, 1489, 'Lettered', 'Lettered Edition', null),
  ('CK-008', 611, 609, 'Standard', 'Standard Edition (Black)', null),
  ('CK-008', 611, 610, 'Standard', 'Standard Edition (Champagne)', null),
  ('CK-008', 611, 611, 'Numbered', 'Numbered Edition', null),
  ('CK-008', 611, 1490, 'Lettered', 'Lettered Edition', null),
  ('CK-009', 612, 612, 'Standard', 'Standard Edition', null),
  ('CK-009', 612, 613, 'Numbered', 'Numbered Edition', null),
  ('CK-009', 612, 1491, 'Lettered', 'Lettered Edition', null),
  ('CK-010', 613, 614, 'Standard', 'Standard Edition', null),
  ('CK-010', 613, 615, 'Numbered', 'Numbered Edition', null),
  ('CK-010', 613, 1492, 'Lettered', 'Lettered Edition', null),
  ('CK-011', 614, 616, 'Standard', 'Standard Edition', null),
  ('CK-011', 614, 617, 'Numbered', 'Numbered Edition', null),
  ('CK-011', 614, 1493, 'Lettered', 'Lettered Edition', null),
  ('CK-012', 615, 618, 'Standard', 'Standard Edition', null),
  ('CK-012', 615, 619, 'Numbered', 'Numbered Edition', null),
  ('CK-012', 615, 1494, 'Lettered', 'Lettered Edition', null),
  ('CK-013', 616, 620, 'Numbered', 'Numbered Edition', null),
  ('CK-013', 616, 1495, 'Lettered', 'Lettered Edition', null),
  ('CK-014', 617, 621, 'Artist', 'Artist Edition', 'Limited to a 3-week ordering window'),
  ('CK-014', 617, 622, 'Numbered', 'Numbered Edition', null),
  ('CK-014', 617, 623, 'Lettered', 'Lettered Edition', null),
  ('CK-014', 617, 1496, 'Roman Numeral', 'Roman Numeral Edition', null),
  ('CK-015', 618, 624, 'Standard', 'Standard Edition', null),
  ('CK-015', 618, 625, 'Deluxe', 'Deluxe Edition', null),
  ('CK-015', 618, 1497, 'Lettered', 'Lettered Edition', null);

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabellen (blijven bestaan na commit; het herstelscript gebruikt ze) en de rapporttabel.
--    RLS aan zonder policies: niet leesbaar via de publieke API.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_ck_backup_editions as
  select now() as backup_at, e.id as ck_edition_id, e.* from public.editions e with no data;
create table if not exists public.datacorrectie_ck_backup_sub_editions as
  select now() as backup_at, s.edition_id as ck_edition_id, s.* from public.sub_editions s with no data;
create table if not exists public.datacorrectie_ck_backup_photos as
  select now() as backup_at, 0::int as ck_edition_id, p.* from public.photos p with no data;
create table if not exists public.datacorrectie_ck_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_ck_backup_editions enable row level security;
alter table public.datacorrectie_ck_backup_sub_editions enable row level security;
alter table public.datacorrectie_ck_backup_photos enable row level security;
alter table public.datacorrectie_ck_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  ck_publisher int;
begin
  if not exists (select 1 from ck_param) then
    raise exception 'Geen edition-id''s in blok 1.';
  end if;

  select id into ck_publisher from public.publishers where trim(name) = 'Curious King';
  if ck_publisher is null then raise exception 'Uitgever Curious King niet gevonden.'; end if;

  -- elke soort uit het voorstel bestaat precies één keer in limited_states
  for r in select distinct v.state from ck_sub v
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select p.edition_id, c.groep, c.oplage, e.id as bestaat, e.publisher_id,
                  e.is_limited_edition, e.limited_edition_count
           from ck_param p
           left join ck_container c using (edition_id)
           left join public.editions e on e.id = p.edition_id loop
    if r.groep is null then raise exception 'Editie % staat niet in het csv (geen CK-groep).', r.edition_id; end if;
    if r.bestaat is null then raise exception '% (editie %) bestaat niet.', r.groep, r.edition_id; end if;
    if r.publisher_id <> ck_publisher then raise exception '% (editie %) is geen editie van Curious King.', r.groep, r.edition_id; end if;
    if exists (select 1 from public.datacorrectie_ck_backup_editions b where b.ck_edition_id = r.edition_id) then
      raise exception '% (editie %) staat al in de back-up: al verwerkt. Eerst herstellen.', r.groep, r.edition_id;
    end if;
    if r.is_limited_edition is distinct from true then
      raise exception '% (editie %): is_limited_edition is niet true; al verwerkt of gewijzigd sinds het csv.', r.groep, r.edition_id;
    end if;
    if r.limited_edition_count is distinct from r.oplage then
      raise exception '% (editie %): oplage is %, het csv zegt %.', r.groep, r.edition_id, r.limited_edition_count, r.oplage;
    end if;

    -- dezelfde subedities als in het csv
    if exists (
      (select s.id from public.sub_editions s where s.edition_id = r.edition_id
       except select v.sub_edition_id from ck_sub v where v.edition_id = r.edition_id)
      union all
      (select v.sub_edition_id from ck_sub v where v.edition_id = r.edition_id
       except select s.id from public.sub_editions s where s.edition_id = r.edition_id)
    ) then
      raise exception '% (editie %): de subedities in de database verschillen van het csv.', r.groep, r.edition_id;
    end if;

    -- niets overschrijven wat al ingevuld is
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id
               and (s.name is not null or s.count_note is not null)) then
      raise exception '% (editie %): name of count_note is al ingevuld op een subeditie.', r.groep, r.edition_id;
    end if;

    -- de oplage van de container is de som van die van de subedities (§5)
    if not exists (select 1 from ck_oplage_uitzondering u where u.edition_id = r.edition_id) then
      if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.limited_edition_count is null) then
        raise exception '% (editie %): een subeditie heeft geen oplage. Stop: Eric beslist hoe het totaal bewaard blijft (blok 1b).',
          r.groep, r.edition_id;
      end if;
      if r.limited_edition_count <> (select sum(s.limited_edition_count) from public.sub_editions s where s.edition_id = r.edition_id) then
        raise exception '% (editie %): oplage % is niet de som % van de subedities. Stop.', r.groep, r.edition_id,
          r.limited_edition_count, (select sum(s.limited_edition_count) from public.sub_editions s where s.edition_id = r.edition_id);
      end if;
    elsif r.edition_id = 604 and not exists (select 1 from ck_notes n where n.edition_id = 604) then
      raise exception 'CK-001: het totaal van 26 moet eerst in notes (blok 1d).';
    end if;

    -- foto's op de editie zelf hebben een doel nodig
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is null)
       and not exists (select 1 from ck_foto_doel d
                       join public.sub_editions s on s.id = d.sub_edition_id and s.edition_id = d.edition_id
                       where d.edition_id = r.edition_id) then
      raise exception '% (editie %): eigen foto''s zonder doel-subeditie (blok 1c).', r.groep, r.edition_id;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Back-up van de betrokken rijen
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_ck_backup_editions
  select now(), e.id, e.* from public.editions e join ck_param p on p.edition_id = e.id;
insert into public.datacorrectie_ck_backup_sub_editions
  select now(), s.edition_id, s.* from public.sub_editions s join ck_param p on p.edition_id = s.edition_id;
insert into public.datacorrectie_ck_backup_photos
  select now(), p.edition_id, ph.*
  from ck_param p
  join public.photos ph
    on ph.edition_id = p.edition_id
    or ph.sub_edition_id in (select s.id from public.sub_editions s where s.edition_id = p.edition_id);

-- -----------------------------------------------------------------------------------------------------
-- 6. Stand per groep (een view: wordt vóór en na de wijziging gelezen)
-- -----------------------------------------------------------------------------------------------------
create or replace temp view ck_stand as
with g as (select c.groep, c.edition_id from ck_container c join ck_param p using (edition_id))
select g.groep, 1 as nr, 'editie ' || e.id || ': is_limited_edition' as onderdeel, e.is_limited_edition::text as waarde
from g join public.editions e on e.id = g.edition_id
union all
select g.groep, 2, 'editie ' || e.id || ': limited_edition_count', coalesce(e.limited_edition_count::text, 'leeg')
from g join public.editions e on e.id = g.edition_id
union all
select g.groep, 3, 'editie ' || e.id || ': notes (laatste 110 tekens)', coalesce(right(e.notes, 110), 'leeg')
from g join public.editions e on e.id = g.edition_id
union all
select g.groep, 4, 'aantal limited subedities',
       (select count(*) from public.sub_editions s where s.edition_id = g.edition_id and s.is_limited_edition)::text
from g
union all
select g.groep, (10 + row_number() over (partition by g.groep order by s.sequence_number, s.id))::int,
       'S' || s.id || ' (' || coalesce(s.catalogue_number::text, '-') || ')',
       concat_ws('; ',
         'limited ' || s.is_limited_edition,
         'state ' || coalesce(ls.name, 'leeg'),
         'name ' || coalesce(s.name, 'leeg'),
         'count_note ' || coalesce(s.count_note, 'leeg'),
         'oplage ' || coalesce(s.limited_edition_count::text, 'leeg'))
from g
join public.sub_editions s on s.edition_id = g.edition_id
left join public.limited_states ls on ls.id = s.limited_state_id
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)',
       coalesce((
         select string_agg(x.eigenaar || ': ' || x.n || coalesce(' (' || x.hoofd || ')', ''), ', ' order by x.eigenaar)
         from (
           select case when ph.sub_edition_id is null then 'E' || ph.edition_id else 'S' || ph.sub_edition_id end as eigenaar,
                  count(*) as n,
                  string_agg(ph.id::text, ' ' order by ph.id) filter (where ph.is_main) as hoofd
           from public.photos ph
           where ph.edition_id = g.edition_id
              or ph.sub_edition_id in (select s.id from public.sub_editions s where s.edition_id = g.edition_id)
           group by 1
         ) x), 'geen')
from g
union all
select g.groep, 60, 'catalogusnummers',
       (select string_agg(c, ', ' order by c) from (
          select e.catalogue_number::text as c from public.editions e where e.id = g.edition_id
          union all
          select s.catalogue_number::text from public.sub_editions s where s.edition_id = g.edition_id) x)
from g;

create temp table ck_voor on commit drop as select * from ck_stand;

-- -----------------------------------------------------------------------------------------------------
-- 7. De wijzigingen (kolom "wijzigt" van het csv)
-- -----------------------------------------------------------------------------------------------------

-- 7a. CK-001: het totaal eerst in notes, vóór de oplage van de editie verdwijnt
update public.editions e
set notes = case when coalesce(trim(e.notes), '') = '' then n.tekst else e.notes || E'\n\n' || n.tekst end
from ck_notes n
join ck_param p on p.edition_id = n.edition_id
where e.id = n.edition_id;

-- 7b. Subedities: limited, soort, naam, count_note
update public.sub_editions s
set is_limited_edition = true,
    limited_state_id = ls.id,
    name = v.name,
    count_note = v.count_note
from ck_sub v
join ck_param p on p.edition_id = v.edition_id
join public.limited_states ls on ls.name = v.state
where s.id = v.sub_edition_id
  and s.edition_id = v.edition_id;

-- 7c. Foto's op de editie zelf naar de gekozen subeditie; is_main blijft alleen als die er nog geen heeft
update public.photos ph
set sub_edition_id = d.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = d.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from ck_foto_doel d
join ck_param p on p.edition_id = d.edition_id
where ph.edition_id = d.edition_id
  and ph.sub_edition_id is null;

-- 7d. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from ck_param p
where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 8. Rapport (voor en na) en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table ck_na on commit drop as select * from ck_stand;
drop view ck_stand;   -- hangt af van de tijdelijke tabellen; weg vóór commit

insert into public.datacorrectie_ck_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', coalesce(v.groep, n.groep), coalesce(v.nr, n.nr), coalesce(v.onderdeel, n.onderdeel),
       v.waarde, n.waarde,
       -- catalogusnummers mogen nooit veranderen (§5)
       case when coalesce(v.nr, n.nr) = 60 then v.waarde is not distinct from n.waarde else true end
from ck_voor v
full join ck_na n on n.groep = v.groep and n.onderdeel = v.onderdeel;

-- Controles over alles heen (groep "ALLE")
insert into public.datacorrectie_ck_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', 'ALLE', 900, 'verwerkte edities met is_limited_edition = true en subedities', null, x.n::text, x.n = 0
from (select count(*) as n from public.editions e join ck_param p on p.edition_id = e.id
      where e.is_limited_edition and exists (select 1 from public.sub_editions s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 901, 'Curious King, alle edities: is_limited_edition = true met subedities (ter info)', null, x.n::text, true
from (select count(*) as n from public.editions e
      where e.publisher_id = (select id from public.publishers where trim(name) = 'Curious King')
        and e.is_limited_edition and exists (select 1 from public.sub_editions s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 902, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x
union all
select now(), 'correctie', 'ALLE', 903, 'subedities die niet het voorstel volgen', null, x.n::text, x.n = 0
from (select count(*) as n
      from ck_sub v
      join ck_param p on p.edition_id = v.edition_id
      join public.sub_editions s on s.id = v.sub_edition_id
      left join public.limited_states ls on ls.id = s.limited_state_id
      where s.is_limited_edition is distinct from true
         or ls.name is distinct from v.state
         or s.name is distinct from v.name
         or s.count_note is distinct from v.count_note) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n')
  into fouten
  from public.datacorrectie_ck_rapport where run_at = now() and script = 'correctie' and not ok;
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
  select string_agg(groep || ' | ' || onderdeel || E'\n    voor: ' || coalesce(voor, '-') || E'\n    na:   ' || coalesce(na, '-'),
                    E'\n' order by groep, nr, onderdeel)
  into rapport
  from public.datacorrectie_ck_rapport where run_at = now() and script = 'correctie';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. PROEF of REST: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_ck_rapport
-- where script = 'correctie' and run_at = (select max(run_at) from public.datacorrectie_ck_rapport where script = 'correctie')
-- order by groep, nr, onderdeel;
