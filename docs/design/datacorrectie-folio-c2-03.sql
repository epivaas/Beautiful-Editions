-- =====================================================================================================
-- Datacorrectie The Folio Society, ronde C2, portie 03 van 05: 10 limited edities zonder subeditie, 20 nieuwe subedities.
-- Gegenereerd door scripts/genereer-folio-c2.mjs uit folio-ronde-47-66.csv (ronde = C2). Niet met de hand aanpassen
-- behalve blok 1; pas anders het csv aan en genereer opnieuw. Onderzoek en besluiten: folio-ronde-47-66.md.
--
-- Per editie twee nieuwe limited subedities (E3666: één, met het hele nummer 2036):
--   - C.1 Numbered of Limited, sequence_number 1, met de fysieke velden van de editie (binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface)
--     en alle eigen foto's van de editie (is_main blijft);
--   - C.2 Lettered of Roman Numeral, sequence_number 2, zonder fysieke velden en zonder foto's.
-- Soort, naam, oplage (of count_note), label en notes uit het csv; jaar en de rest leeg. Nummers: het hele nummer van
-- de editie plus .1 en .2. De editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/2867 (twee limited edition-kaarten met de foto's op de eerste, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-c2-herstel.sql (één herstelscript voor alle porties).
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - niet limited gemarkeerd is, al een subeditie heeft, of een ander nummer, jaar of andere oplage heeft dan hieronder;
--   - foto's heeft die ook aan een subeditie hangen;
--   - als een nieuw nummer (.1 of .2, of 2036) al gebruikt wordt door een subeditie (waar dan ook) of door een andere
--     editie: de foutmelding zegt welke rij het is;
--   - of als een controle achteraf faalt (de nieuwe subedities, velden, foto's, catalogusnummers, de editie zelf).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table c2_param (edition_id int primary key) on commit drop;
insert into c2_param (edition_id) values
  (2867),    -- The Queen Mary Atlas. 2 vols
  (2902),    -- Night Thoughts
  (3149),    -- The Wind in the Willows
  (3150),    -- Metamorphoses
  (3165),    -- King Henry's Prayer Book
  (3178),    -- The Royal Choirbook
  (3223),    -- The Fitzwilliam Book of Hours
  (3224),    -- Rubaiyat of Omar Khayyam, the Astronomer-Poet of Persia
  (3236),    -- The Canterbury Tales
  (3268);    -- Mappa Mundi, the Hereford World Map

-- -----------------------------------------------------------------------------------------------------
-- 2. Wat het script verwacht en maakt (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table c2_editie (
  edition_id int primary key, cat text not null, jaar int not null, oplage_editie int, n_subs int not null
) on commit drop;
insert into c2_editie values
  (2867, '1245.5', 2005, 1000, 2),
  (2902, '1262.0', 2005, 1000, 2),
  (3149, '1522.0', 2008, 1000, 2),
  (3150, '1523.0', 2008, 2750, 2),
  (3165, '1537', 2009, null, 2),
  (3178, '1550', 2009, null, 2),
  (3223, '1595', 2009, null, 2),
  (3224, '1596', 2009, null, 2),
  (3236, '1607.0', 2010, null, 2),
  (3268, '1638.0', 2010, null, 2);

create temp table c2_sub (
  edition_id int not null, seq int not null, state text not null, name text not null, oplage int, count_note text,
  nieuw_nr text not null unique, label text not null, notes text,
  primary key (edition_id, seq)
) on commit drop;
insert into c2_sub values
  (2867, 1, 'Numbered', 'Numbered Edition', 1000, null, '1245.5.1',
   'Limited to 1000 numbered copies',
   null),
  (2867, 2, 'Lettered', 'Lettered Edition', 20, null, '1245.5.2',
   '20 lettered copies not for sale',
   null),
  (2902, 1, 'Numbered', 'Numbered Edition', 1000, null, '1262.1',
   'Limited to 1000 numbered copies',
   null),
  (2902, 2, 'Lettered', 'Lettered Edition', 20, null, '1262.2',
   '20 lettered copies not for sale',
   null),
  (3149, 1, 'Numbered', 'Numbered Edition', 1000, null, '1522.1',
   'Limited to 1000 copies, signed and numbered by the artist on the etching',
   null),
  (3149, 2, 'Roman Numeral', 'Roman Numeral Edition', 30, null, '1522.2',
   '30 copies numbered in Roman numerals',
   null),
  (3150, 1, 'Numbered', 'Numbered Edition', 2750, null, '1523.1',
   'Limited to 2750 numbered copies',
   null),
  (3150, 2, 'Lettered', 'Lettered Edition', 20, null, '1523.2',
   '20 lettered copies not for sale',
   'The edition statement describes these as ‘20 lettered copies hors commerce’.'),
  (3165, 1, 'Numbered', 'Numbered Edition', 980, null, '1537.1',
   'Limited to 980 numbered copies',
   null),
  (3165, 2, 'Lettered', 'Lettered Edition', 20, null, '1537.2',
   '20 lettered copies not for sale',
   null),
  (3178, 1, 'Numbered', 'Numbered Edition', 500, null, '1550.1',
   'Limited to 500 numbered copies',
   null),
  (3178, 2, 'Lettered', 'Lettered Edition', 20, null, '1550.2',
   '20 lettered copies not for sale',
   null),
  (3223, 1, 'Numbered', 'Numbered Edition', 1180, null, '1595.1',
   'Limited to 1180 numbered copies',
   null),
  (3223, 2, 'Lettered', 'Lettered Edition', 20, null, '1595.2',
   '20 lettered copies not for sale',
   null),
  (3224, 1, 'Numbered', 'Numbered Edition', 1000, null, '1596.1',
   'Limited to 1000 copies, signed and numbered by the artist on the etching',
   null),
  (3224, 2, 'Roman Numeral', 'Roman Numeral Edition', 30, null, '1596.2',
   '30 copies numbered in Roman numerals',
   null),
  (3236, 1, 'Numbered', 'Numbered Edition', 1980, null, '1607.1',
   'Limited to 1980 numbered copies',
   null),
  (3236, 2, 'Lettered', 'Lettered Edition', 25, null, '1607.2',
   '25 lettered copies not for sale',
   null),
  (3268, 1, 'Numbered', 'Numbered Edition', 1000, null, '1638.1',
   'Limited to 1000 numbered copies',
   null),
  (3268, 2, 'Lettered', 'Lettered Edition', 20, null, '1638.2',
   '20 lettered copies not for sale',
   'The certificate accompanying the edition describes these as ‘20 lettered copies hors de commerce’.');

-- -----------------------------------------------------------------------------------------------------
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_c2 (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, seq int not null,
  catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_photos as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_c2 enable row level security;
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
begin
  if not exists (select 1 from c2_param) then raise exception 'Geen edities in blok 1.'; end if;
  if (select count(*) from c2_param) > 10 then raise exception 'Meer dan 10 edities in blok 1: verdeel in porties.'; end if;
  if exists (select 1 from c2_param p where not exists (select 1 from c2_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  if exists (select 1 from c2_editie v where v.n_subs <> (select count(*) from c2_sub s where s.edition_id = v.edition_id)) then
    raise exception 'Blok 2 is niet volledig (aantal subedities per editie).';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct s.state from c2_sub s join c2_param p using (edition_id)
           where (select count(*) from public.limited_states ls where ls.name = s.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db, e.publication_year as jaar_db
           from c2_editie v join c2_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_c2 x where x.edition_id = r.edition_id) then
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
    -- de nieuwe nummers mogen nergens in gebruik zijn (de editie zelf draagt het hele nummer, dat is het patroon)
    select string_agg(x.wat, '; ') into bezet from (
      select v.nieuw_nr || ': subeditie S' || s.id || ' van E' || s.edition_id || ' ' || coalesce(e.title, '?') || ' ("'
             || coalesce(s.impression_label, s.name, '') || '")' as wat
      from c2_sub v join public.sub_editions s on regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim(v.nieuw_nr::text), '\.0$', '')
      left join public.editions e on e.id = s.edition_id
      where v.edition_id = r.edition_id
      union all
      select v.nieuw_nr || ': editie E' || e.id || ' ' || e.title
      from c2_sub v join public.editions e on regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim(v.nieuw_nr::text), '\.0$', '')
      where v.edition_id = r.edition_id and e.id <> r.edition_id
    ) x;
    if bezet is not null then
      raise exception 'E%: een nieuw nummer is al in gebruik: %.', r.edition_id, bezet;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'c2', e from public.editions e join c2_param p on p.edition_id = e.id;

insert into public.datacorrectie_fs_backup_photos (backup_at, groep, r)
select now(), 'C2-E' || ph.edition_id, ph from public.photos ph join c2_param p on p.edition_id = ph.edition_id;

create temp table c2_voor on commit drop as
select p.edition_id,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id) as fotos,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id and ph.is_main) as hoofd
from c2_param p;

create temp table c2_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 6. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- 6a. De nieuwe limited subedities (C.1 met de fysieke velden van de editie, C.2 zonder)
create temp table c2_nieuw (edition_id int, seq int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, count_note,
     catalogue_number, impression_label, notes, sequence_number, binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface)
  select e.id, true, ls.id, v.name, v.oplage, v.count_note, v.nieuw_nr, v.label, v.notes, v.seq,
         case when v.seq = 1 then e.binding_type end, case when v.seq = 1 then e.slipcase else false end, case when v.seq = 1 then e.dustjacket else false end, case when v.seq = 1 then e.clamshell else false end, case when v.seq = 1 then e.size_dimensions end, case when v.seq = 1 then e.typeface end
  from c2_sub v join c2_param p using (edition_id)
  join public.editions e on e.id = v.edition_id
  join public.limited_states ls on ls.name = v.state
  returning id, edition_id, catalogue_number
)
insert into c2_nieuw (edition_id, seq, sub_edition_id)
select n.edition_id, v.seq, n.id from nieuw n join c2_sub v on v.edition_id = n.edition_id and v.nieuw_nr = n.catalogue_number::text;

insert into public.datacorrectie_fs_c2 (run_at, edition_id, sub_edition_id, seq, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, n.seq, v.nieuw_nr
from c2_nieuw n join c2_sub v on v.edition_id = n.edition_id and v.seq = n.seq;

-- 6b. De eigen foto's van de editie naar C.1; is_main blijft alleen als C.1 er nog geen heeft
update public.photos ph
set sub_edition_id = n.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = n.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from c2_nieuw n
where n.seq = 1
  and ph.edition_id = n.edition_id
  and ph.sub_edition_id is null;

-- 6c. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from c2_param p
where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 7. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c2', 'E' || v.edition_id, 1, 'nieuwe subedities', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || ls.name || ' "' || s.name || '" '
                                   || coalesce(s.limited_edition_count::text, '-') || coalesce(' (' || s.count_note || ')', '')
                                   || ', "' || s.impression_label || '", ' || coalesce(s.binding_type, '-') || ', '
                                   || coalesce(s.size_dimensions, '-') || coalesce(', notes: ' || s.notes, ''), '; ' order by n.seq)
                 from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                 left join public.limited_states ls on ls.id = s.limited_state_id
                 where n.edition_id = v.edition_id), 'geen'),
       true
from c2_editie v join c2_param p using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 2, 'editie (limited / oplage)',
       'true / ' || coalesce(v.oplage_editie::text, 'leeg'),
       (select e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg') from public.editions e where e.id = v.edition_id),
       true
from c2_editie v join c2_param p using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 3, 'foto''s (hoofdfoto''s): editie → C.1',
       f.fotos || ' (' || f.hoofd || ') op de editie',
       (select count(*) || ' (' || count(*) filter (where ph.is_main) || ') op C.1'
        from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq = 1),
       true
from c2_editie v join c2_voor f using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 101, 'CONTROLE subedities van de editie: precies de nieuwe', v.n_subs::text, x.n || ' / ' || x.nieuw,
       x.n = v.n_subs and x.nieuw = v.n_subs
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where s.edition_id = v.edition_id) as n,
         (select count(*) from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
          where n.edition_id = v.edition_id and s.edition_id = v.edition_id) as nieuw
) x
union all
select now(), 'c2', 'E' || v.edition_id, 102, 'CONTROLE soort, naam, oplage, count_note, label, notes, nummer, volgorde; jaar en rest leeg', v.n_subs::text,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = v.n_subs
from c2_editie v join c2_param p using (edition_id)
left join lateral (
  select count(*) as n from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join c2_sub w on w.edition_id = n.edition_id and w.seq = n.seq
  join public.limited_states ls on ls.id = s.limited_state_id
  where n.edition_id = v.edition_id and s.is_limited_edition = true and ls.name = w.state and s.name = w.name
    and s.limited_edition_count is not distinct from w.oplage and s.count_note is not distinct from w.count_note
    and s.impression_label = w.label and s.sequence_number = w.seq and s.catalogue_number::text = w.nieuw_nr
    and s.publication_year is null and s.impression_number is null and s.limitation_number is null and s.isbn is null
    and s.details is null and s.publisher_url is null and s.pages_description is null and s.printer is null
    and s.binder is null and s.notes is not distinct from w.notes
) x on true
union all
select now(), 'c2', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden: C.1 gelijk aan de editie, C.2 leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from c2_editie v join c2_param p using (edition_id)
left join lateral (
  select count(*) as n from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id
    and ((n.seq = 1 and (s.binding_type is distinct from e.binding_type or s.slipcase is distinct from e.slipcase or s.dustjacket is distinct from e.dustjacket or s.clamshell is distinct from e.clamshell or s.size_dimensions is distinct from e.size_dimensions or s.typeface is distinct from e.typeface)) or (n.seq > 1 and (s.binding_type is not null or s.slipcase is true or s.dustjacket is true or s.clamshell is true or s.size_dimensions is not null or s.typeface is not null)))
) x on true
union all
select now(), 'c2', 'E' || v.edition_id, 104, 'CONTROLE alle foto''s op C.1, geen op C.2 of op de editie (C.1 / C.2 / editie / hoofd)', null,
       x.op_c1 || ' / ' || x.op_c2 || ' / ' || x.op_editie || ' / ' || x.hoofd,
       x.op_c1 = f.fotos and x.op_c2 = 0 and x.op_editie = 0 and x.hoofd = f.hoofd
from c2_editie v join c2_voor f using (edition_id)
cross join lateral (
  select (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq = 1) as op_c1,
         (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq > 1) as op_c2,
         (select count(*) from public.photos ph where ph.edition_id = v.edition_id) as op_editie,
         (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id
          where n.edition_id = v.edition_id and n.seq = 1 and ph.is_main) as hoofd
) x
union all
select now(), 'c2', 'E' || v.edition_id, 105, 'CONTROLE catalogusnummers: editie ongewijzigd, elk nieuw nummer precies één keer', null,
       x.cat_e || ' / ' || x.nrs,
       x.cat_e = v.cat and x.goed = v.n_subs
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (select trim(e.catalogue_number::text) from public.editions e where e.id = v.edition_id) as cat_e,
         (select string_agg(w.nieuw_nr || '×' || (select count(*) from public.sub_editions s
                                                   where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim(w.nieuw_nr::text), '\.0$', '')), ' ' order by w.seq)
          from c2_sub w where w.edition_id = v.edition_id) as nrs,
         (select count(*) from c2_sub w
          where w.edition_id = v.edition_id
            and (select count(*) from public.sub_editions s where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim(w.nieuw_nr::text), '\.0$', '')) = 1
            and not exists (select 1 from public.editions e where e.id <> v.edition_id
                            and regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim(w.nieuw_nr::text), '\.0$', ''))) as goed
) x
union all
select now(), 'c2', 'E' || v.edition_id, 106, 'CONTROLE editie: alleen vlag en oplage gewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk and x.vlag
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (to_jsonb(b.r) - 'is_limited_edition' - 'limited_edition_count') = (to_jsonb(e) - 'is_limited_edition' - 'limited_edition_count') as gelijk,
         e.is_limited_edition = false and e.limited_edition_count is null as vlag
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'c2'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c2', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from c2_sub s join c2_param p using (edition_id))
from c2_totaal_voor t
union all
select now(), 'c2', 'ALLE', 901, 'CONTROLE foto''s in de hele database', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from c2_totaal_voor t
union all
select now(), 'c2', 'ALLE', 902, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c2' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c2')
-- order by groep, nr;
