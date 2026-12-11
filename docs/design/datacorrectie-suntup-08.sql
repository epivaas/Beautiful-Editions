-- =====================================================================================================
-- Datacorrectie Suntup Editions, patroon A (voorstel-datacorrectie-edities.md §4, §5, §6)
-- Gegenereerd door scripts/genereer-patroon-a.mjs uit datacorrectie-edities-voorstel.csv. Niet met de hand aanpassen behalve
-- blok 1; pas anders het csv aan en genereer opnieuw. Er verhuist niets en er verdwijnen geen rijen:
-- alleen vlaggen, soort, naam en count_note veranderen (en, als het csv dat zegt, notes en foto's).
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   Dit is portie 8 van 10 (12 groepen). Blok 1 en blok 2 bevatten alleen
--   deze groepen; de volgende portie is datacorrectie-suntup-09.sql.
--   1. Blok 1 is ingevuld; niets aanpassen (wil je minder groepen, schrap dan regels in blok 1).
--   2. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   3. Proef: zelfde edition-id's, zet blok A in commentaar en haal blok B uit commentaar.
--      Daarna de site nakijken (editiepagina, titelpagina, fotopagina). De cache van de
--      overzichten en de zoekindex loopt tot een uur achter.
--   4. Rest: de volgende porties, elk eerst weer als droogloop.
--   Terugzetten: datacorrectie-suntup-herstel.sql.
--
-- De SQL-editor toont alleen het resultaat van de laatste opdracht. Daarom komt het rapport bij de
-- droogloop als foutmelding, en bij commit als query ná de commit (het staat dan in een tabel).
--
-- Het script stopt (alles teruggedraaid) als:
--   - een edition-id geen editie van Suntup Editions is, niet in het csv staat of al verwerkt is;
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
--    Groepen in dit script (groep editie):
--      SU-063 487, SU-064 488, SU-065 489, SU-066 490, SU-067 491, SU-068 492, SU-069 493, SU-070 494,
--      SU-071 495, SU-072 496, SU-073 497, SU-074 498
-- -----------------------------------------------------------------------------------------------------
create temp table su_param (edition_id int primary key) on commit drop;

insert into su_param (edition_id) values
  (487),   -- SU-063
  (488),   -- SU-064
  (489),   -- SU-065
  (490),   -- SU-066
  (491),   -- SU-067
  (492),   -- SU-068
  (493),   -- SU-069
  (494),   -- SU-070
  (495),   -- SU-071
  (496),   -- SU-072
  (497),   -- SU-073
  (498)    -- SU-074
;

-- 1b. Edities waar een afwijkende of ontbrekende oplage is toegestaan, omdat Eric heeft bepaald hoe het
--     totaal bewaard blijft (uit het csv: elke subeditie zonder oplage heeft een count_note, en wijkt
--     het totaal af, dan komt het in notes van de editie).
create temp table su_oplage_uitzondering (edition_id int primary key) on commit drop;
-- (geen)

-- 1c. Foto's die op de editie zelf staan: naar welke subeditie.
create temp table su_foto_doel (edition_id int primary key, sub_edition_id int not null) on commit drop;
-- (geen)

-- 1d. Tekst die aan notes van de editie wordt toegevoegd.
create temp table su_notes (edition_id int primary key, tekst text not null) on commit drop;
-- (geen)

-- -----------------------------------------------------------------------------------------------------
-- 2. Het voorstel uit het csv (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table su_container (groep text, edition_id int primary key, oplage int) on commit drop;
insert into su_container values
  ('SU-063', 487, 366),
  ('SU-064', 488, 776),
  ('SU-065', 489, 776),
  ('SU-066', 490, 1026),
  ('SU-067', 491, 276),
  ('SU-068', 492, 776),
  ('SU-069', 493, 276),
  ('SU-070', 494, 776),
  ('SU-071', 495, 281),
  ('SU-072', 496, 776),
  ('SU-073', 497, 1636),
  ('SU-074', 498, 1326);

create temp table su_sub (
  groep text, edition_id int, sub_edition_id int primary key, state text not null, name text not null, count_note text
) on commit drop;
insert into su_sub values
  ('SU-063', 487, 358, 'Numbered', 'Numbered Edition', null),
  ('SU-063', 487, 359, 'Lettered', 'Lettered Edition', null),
  ('SU-064', 488, 360, 'Numbered', 'Numbered Edition', null),
  ('SU-064', 488, 361, 'Artist', 'Artist Edition', null),
  ('SU-064', 488, 362, 'Lettered', 'Lettered Edition', null),
  ('SU-065', 489, 363, 'Numbered', 'Numbered Edition', null),
  ('SU-065', 489, 364, 'Artist', 'Artist Edition', null),
  ('SU-065', 489, 365, 'Lettered', 'Lettered Edition', null),
  ('SU-066', 490, 366, 'Numbered', 'Numbered Edition', null),
  ('SU-066', 490, 367, 'Artist', 'Artist Edition', null),
  ('SU-066', 490, 368, 'Lettered', 'Lettered Edition', null),
  ('SU-067', 491, 369, 'Numbered', 'Numbered Edition', null),
  ('SU-067', 491, 370, 'Lettered', 'Lettered Edition', null),
  ('SU-068', 492, 371, 'Numbered', 'Numbered Edition', null),
  ('SU-068', 492, 372, 'Artist', 'Artist Edition', null),
  ('SU-068', 492, 373, 'Lettered', 'Lettered Edition', null),
  ('SU-069', 493, 374, 'Numbered', 'Numbered Edition', null),
  ('SU-069', 493, 375, 'Lettered', 'Lettered Edition', null),
  ('SU-070', 494, 376, 'Numbered', 'Numbered Edition', null),
  ('SU-070', 494, 377, 'Artist', 'Artist Edition', null),
  ('SU-070', 494, 378, 'Lettered', 'Lettered Edition', null),
  ('SU-071', 495, 379, 'Numbered', 'Numbered Edition', null),
  ('SU-071', 495, 380, 'Lettered', 'Lettered Edition', null),
  ('SU-071', 495, 381, 'Roman Numeral', 'Roman Numeral Edition', null),
  ('SU-072', 496, 382, 'Numbered', 'Numbered Edition', null),
  ('SU-072', 496, 383, 'Artist', 'Artist Edition', null),
  ('SU-072', 496, 384, 'Lettered', 'Lettered Edition', null),
  ('SU-073', 497, 385, 'Numbered', 'Numbered Edition', null),
  ('SU-073', 497, 386, 'Artist', 'Artist Edition', null),
  ('SU-073', 497, 387, 'Lettered', 'Lettered Edition', null),
  ('SU-073', 497, 388, 'Roman Numeral', 'Roman Numeral Edition', null),
  ('SU-074', 498, 389, 'Numbered', 'Numbered Edition', null),
  ('SU-074', 498, 390, 'Artist', 'Artist Edition', null),
  ('SU-074', 498, 391, 'Lettered', 'Lettered Edition', null);

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabellen (blijven bestaan na commit; het herstelscript gebruikt ze) en de rapporttabel.
--    RLS aan zonder policies: niet leesbaar via de publieke API.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_su_backup_editions as
  select now() as backup_at, e.id as su_edition_id, e.* from public.editions e with no data;
create table if not exists public.datacorrectie_su_backup_sub_editions as
  select now() as backup_at, s.edition_id as su_edition_id, s.* from public.sub_editions s with no data;
create table if not exists public.datacorrectie_su_backup_photos as
  select now() as backup_at, 0::int as su_edition_id, p.* from public.photos p with no data;
create table if not exists public.datacorrectie_su_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_su_backup_editions enable row level security;
alter table public.datacorrectie_su_backup_sub_editions enable row level security;
alter table public.datacorrectie_su_backup_photos enable row level security;
alter table public.datacorrectie_su_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  uitgever_id int;
  som int;
  zonder int;
begin
  if not exists (select 1 from su_param) then
    raise exception 'Geen edition-id''s in blok 1.';
  end if;
  if (select count(*) from su_param) > 12 then
    raise exception 'Meer dan 12 edities in blok 1: de SQL-editor breekt na een minuut af. Verdeel in porties.';
  end if;

  select id into uitgever_id from public.publishers where trim(name) = 'Suntup Editions';
  if uitgever_id is null then raise exception 'Uitgever Suntup Editions niet gevonden.'; end if;

  -- elke soort uit het voorstel bestaat precies één keer in limited_states
  for r in select distinct v.state from su_sub v
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select p.edition_id, c.groep, c.oplage, e.id as bestaat, e.publisher_id,
                  e.is_limited_edition, e.limited_edition_count
           from su_param p
           left join su_container c using (edition_id)
           left join public.editions e on e.id = p.edition_id loop
    if r.groep is null then raise exception 'Editie % staat niet in het csv (geen groep van Suntup Editions).', r.edition_id; end if;
    if r.bestaat is null then raise exception '% (editie %) bestaat niet.', r.groep, r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception '% (editie %) is geen editie van Suntup Editions.', r.groep, r.edition_id; end if;
    if exists (select 1 from public.datacorrectie_su_backup_editions b where b.su_edition_id = r.edition_id) then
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
       except select v.sub_edition_id from su_sub v where v.edition_id = r.edition_id)
      union all
      (select v.sub_edition_id from su_sub v where v.edition_id = r.edition_id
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
    select sum(s.limited_edition_count), count(*) filter (where s.limited_edition_count is null)
    into som, zonder
    from public.sub_editions s where s.edition_id = r.edition_id;
    if not exists (select 1 from su_oplage_uitzondering u where u.edition_id = r.edition_id) then
      if zonder > 0 then
        raise exception '% (editie %): een subeditie heeft geen oplage. Stop: Eric beslist hoe het totaal bewaard blijft (blok 1b).',
          r.groep, r.edition_id;
      end if;
      if r.limited_edition_count <> som then
        raise exception '% (editie %): oplage % is niet de som % van de subedities. Stop.', r.groep, r.edition_id,
          r.limited_edition_count, som;
      end if;
    elsif r.limited_edition_count is distinct from som
          and not exists (select 1 from su_notes n where n.edition_id = r.edition_id) then
      raise exception '% (editie %): oplage % wijkt af van de som %: het totaal moet eerst in notes (blok 1d).',
        r.groep, r.edition_id, r.limited_edition_count, som;
    end if;

    -- foto's op de editie zelf hebben een doel nodig
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is null)
       and not exists (select 1 from su_foto_doel d
                       join public.sub_editions s on s.id = d.sub_edition_id and s.edition_id = d.edition_id
                       where d.edition_id = r.edition_id) then
      raise exception '% (editie %): eigen foto''s zonder doel-subeditie (blok 1c).', r.groep, r.edition_id;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. De betrokken rijen, eenmaal bepaald (sneller dan per groep opnieuw zoeken), en de back-up.
--    Foto's: twee gewone joins met union all in plaats van "edition_id = x or sub_edition_id in (...)".
-- -----------------------------------------------------------------------------------------------------
create temp table su_g on commit drop as
select c.groep, c.edition_id from su_container c join su_param p using (edition_id);

create temp table su_s on commit drop as
select g.groep, s.edition_id, s.id as sub_edition_id
from su_g g join public.sub_editions s on s.edition_id = g.edition_id;

create temp table su_ph on commit drop as
select distinct x.photo_id, x.groep, x.edition_id
from (
  select ph.id as photo_id, g.groep, g.edition_id from su_g g join public.photos ph on ph.edition_id = g.edition_id
  union all
  select ph.id, s.groep, s.edition_id from su_s s join public.photos ph on ph.sub_edition_id = s.sub_edition_id
) x;

insert into public.datacorrectie_su_backup_editions
  select now(), e.id, e.* from public.editions e join su_g g on g.edition_id = e.id;
insert into public.datacorrectie_su_backup_sub_editions
  select now(), s.edition_id, s.* from public.sub_editions s join su_s x on x.sub_edition_id = s.id;
insert into public.datacorrectie_su_backup_photos
  select now(), x.edition_id, ph.* from public.photos ph join su_ph x on x.photo_id = ph.id;

-- -----------------------------------------------------------------------------------------------------
-- 6. Stand per groep vóór de wijziging (dezelfde query komt na de wijziging nog één keer)
-- -----------------------------------------------------------------------------------------------------
create temp table su_voor on commit drop as
with ed as (
  select g.groep, e.* from su_g g join public.editions e on e.id = g.edition_id
), sub as (
  select x.groep, s.*, ls.name as state_name
  from su_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.*
  from su_ph x join public.photos ph on ph.id = x.photo_id
)
select groep, 1 as nr, 'editie ' || id || ': is_limited_edition' as onderdeel, is_limited_edition::text as waarde from ed
union all
select groep, 2, 'editie ' || id || ': limited_edition_count', coalesce(limited_edition_count::text, 'leeg') from ed
union all
select groep, 3, 'editie ' || id || ': notes (laatste 110 tekens)', coalesce(right(notes, 110), 'leeg') from ed
union all
select g.groep, 4, 'aantal limited subedities', (select count(*) from sub where sub.groep = g.groep and sub.is_limited_edition)::text
from su_g g
union all
select groep, (10 + row_number() over (partition by groep order by sequence_number, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ')',
       concat_ws('; ',
         'limited ' || is_limited_edition,
         'state ' || coalesce(state_name, 'leeg'),
         'name ' || coalesce(name, 'leeg'),
         'count_note ' || coalesce(count_note, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from su_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep
union all
select g.groep, 60, 'catalogusnummers', c.tekst
from su_g g
left join (
  select groep, string_agg(nr, ', ' order by nr) as tekst
  from (select groep, catalogue_number::text as nr from ed
        union all
        select groep, catalogue_number::text from sub) z
  group by groep
) c on c.groep = g.groep;

-- -----------------------------------------------------------------------------------------------------
-- 7. De wijzigingen (kolom "wijzigt" van het csv)
-- -----------------------------------------------------------------------------------------------------

-- 7a. Een totaal dat in notes moet, eerst, vóór de oplage van de editie verdwijnt
update public.editions e
set notes = case when coalesce(trim(e.notes), '') = '' then n.tekst else e.notes || E'\n\n' || n.tekst end
from su_notes n
join su_param p on p.edition_id = n.edition_id
where e.id = n.edition_id;

-- 7b. Subedities: limited, soort, naam, count_note
update public.sub_editions s
set is_limited_edition = true,
    limited_state_id = ls.id,
    name = v.name,
    count_note = v.count_note
from su_sub v
join su_param p on p.edition_id = v.edition_id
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
from su_foto_doel d
join su_param p on p.edition_id = d.edition_id
where ph.edition_id = d.edition_id
  and ph.sub_edition_id is null;

-- 7d. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from su_param p
where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 8. Stand na de wijziging, rapport (voor en na) en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table su_na on commit drop as
with ed as (
  select g.groep, e.* from su_g g join public.editions e on e.id = g.edition_id
), sub as (
  select x.groep, s.*, ls.name as state_name
  from su_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.*
  from su_ph x join public.photos ph on ph.id = x.photo_id
)
select groep, 1 as nr, 'editie ' || id || ': is_limited_edition' as onderdeel, is_limited_edition::text as waarde from ed
union all
select groep, 2, 'editie ' || id || ': limited_edition_count', coalesce(limited_edition_count::text, 'leeg') from ed
union all
select groep, 3, 'editie ' || id || ': notes (laatste 110 tekens)', coalesce(right(notes, 110), 'leeg') from ed
union all
select g.groep, 4, 'aantal limited subedities', (select count(*) from sub where sub.groep = g.groep and sub.is_limited_edition)::text
from su_g g
union all
select groep, (10 + row_number() over (partition by groep order by sequence_number, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ')',
       concat_ws('; ',
         'limited ' || is_limited_edition,
         'state ' || coalesce(state_name, 'leeg'),
         'name ' || coalesce(name, 'leeg'),
         'count_note ' || coalesce(count_note, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from su_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep
union all
select g.groep, 60, 'catalogusnummers', c.tekst
from su_g g
left join (
  select groep, string_agg(nr, ', ' order by nr) as tekst
  from (select groep, catalogue_number::text as nr from ed
        union all
        select groep, catalogue_number::text from sub) z
  group by groep
) c on c.groep = g.groep;

insert into public.datacorrectie_su_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', coalesce(v.groep, n.groep), coalesce(v.nr, n.nr), coalesce(v.onderdeel, n.onderdeel),
       v.waarde, n.waarde,
       -- catalogusnummers mogen nooit veranderen (§5)
       case when coalesce(v.nr, n.nr) = 60 then v.waarde is not distinct from n.waarde else true end
from su_voor v
full join su_na n on n.groep = v.groep and n.onderdeel = v.onderdeel;

-- Controles over alles heen (groep "ALLE")
insert into public.datacorrectie_su_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', 'ALLE', 900, 'verwerkte edities met is_limited_edition = true en subedities', null, x.n::text, x.n = 0
from (select count(*) as n from public.editions e join su_g g on g.edition_id = e.id
      where e.is_limited_edition and exists (select 1 from su_s s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 901, 'Suntup Editions, alle edities: is_limited_edition = true met subedities (ter info)', null, x.n::text, true
from (select count(*) as n from public.editions e
      where e.publisher_id = (select id from public.publishers where trim(name) = 'Suntup Editions')
        and e.is_limited_edition and exists (select 1 from public.sub_editions s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 902, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x
union all
select now(), 'correctie', 'ALLE', 903, 'subedities die niet het voorstel volgen', null, x.n::text, x.n = 0
from (select count(*) as n
      from su_sub v
      join su_param p on p.edition_id = v.edition_id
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
  from public.datacorrectie_su_rapport where run_at = now() and script = 'correctie' and not ok;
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
  from public.datacorrectie_su_rapport where run_at = now() and script = 'correctie';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. PROEF of REST: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_su_rapport
-- where script = 'correctie' and run_at = (select max(run_at) from public.datacorrectie_su_rapport where script = 'correctie')
-- order by groep, nr, onderdeel;
