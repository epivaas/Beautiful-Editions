-- =====================================================================================================
-- Datacorrectie The Folio Society, patroon B (folio-patroon-b-ontwerp.md §5): portie 02 van 3
-- (10 groepen: FS-001, FS-002, FS-005, FS-007, FS-008, FS-009, FS-010, FS-011, FS-012, FS-014); de volgende portie is datacorrectie-folio-03.sql.
-- Gegenereerd door scripts/genereer-patroon-b.mjs uit datacorrectie-edities-voorstel.csv. Niet met de hand aanpassen behalve
-- blok 1; pas anders het csv aan en genereer opnieuw.
--
-- Per groep: de limited subedities van L verhuizen naar C, krijgen de velden van L (alleen lege velden;
-- notes alleen op de Numbered, zonder Numbered de Artist), L's eigen foto's gaan naar de Numbered (geen
-- hoofdfoto), /edition/<L> krijgt een doorverwijzing naar /edition/<C>, en L verdwijnt met zijn werk- en
-- bijdragerkoppelingen. Alles staat eerst in de back-uptabellen datacorrectie_fs_backup_*.
--
-- Vooraf nodig: datacorrectie-schema-folio.sql (edition_redirects) en de code met de doorverwijzing live.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: de editiepagina van C, /edition/<L> (moet doorsturen), de titelpagina en de pagina van een
--      limited. De cache van de overzichten en de zoekindex loopt tot een uur achter.
--   Terugzetten: datacorrectie-folio-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als:
--   - een groep al in de back-up staat (al verwerkt), of L al een doorverwijzing heeft;
--   - C of L niet bestaat, niet van The Folio Society is, of de vlag, het catalogusnummer of het jaar van L niet
--     meer klopt met het csv;
--   - de subedities van L niet precies die uit het csv zijn, of er een niet-limited bij is;
--   - name of soort van een subeditie al anders ingevuld is dan het voorstel;
--   - L en C niet dezelfde werken hebben;
--   - L eigen foto's heeft die niet in het csv staan, of een fotodoel geen subeditie van L is;
--   - een andere tabel nog naar L verwijst;
--   - een controle na de wijziging faalt.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen (de enige plek om in te vullen; schrap een regel om een groep over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table fs_param (groep text primary key) on commit drop;
insert into fs_param (groep) values
  ('FS-001'),   -- C 1755, L 3751
  ('FS-002'),   -- C 1971, L 3940
  ('FS-005'),   -- C 3717, L 3989
  ('FS-007'),   -- C 3978, L 3875
  ('FS-008'),   -- C 4073, L 4019
  ('FS-009'),   -- C 4092, L 4060
  ('FS-010'),   -- C 4130, L 4067
  ('FS-011'),   -- C 4140, L 4097
  ('FS-012'),   -- C 4164, L 4109
  ('FS-014')    -- C 4138, L 4112
;

-- -----------------------------------------------------------------------------------------------------
-- 2. Het voorstel uit het csv (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
-- c = container, l = limited editierij, notes_doel = subeditie die de notes van L krijgt
create temp table fs_groep (
  groep text primary key, c int not null, l int not null, l_cat text, l_jaar int, notes_doel int not null, taal text
) on commit drop;
insert into fs_groep values
  ('FS-001', 1755, 3751, '2120', 2017, 7670, 'English'),
  ('FS-002', 1971, 3940, '2306', 2021, 7823, null),
  ('FS-005', 3717, 3989, '2355', 2022, 7886, null),
  ('FS-007', 3978, 3875, '2241', 2019, 7760, null),
  ('FS-008', 4073, 4019, '2385', 2022, 7914, null),
  ('FS-009', 4092, 4060, '2426', 2023, 7952, null),
  ('FS-010', 4130, 4067, '2433', 2023, 7958, null),
  ('FS-011', 4140, 4097, '2463.0', 2024, 7985, null),
  ('FS-012', 4164, 4109, '2475.0', 2024, 7996, null),
  ('FS-014', 4138, 4112, '2478.0', 2024, 8003, null);

create temp table fs_sub (groep text, sub_edition_id int primary key, state text not null, name text not null) on commit drop;
insert into fs_sub values
  ('FS-001', 7670, 'Numbered', 'Numbered Edition'),
  ('FS-001', 7671, 'Lettered', 'Lettered Edition'),
  ('FS-002', 7823, 'Numbered', 'Numbered Edition'),
  ('FS-002', 7824, 'Lettered', 'Lettered Edition'),
  ('FS-005', 7886, 'Numbered', 'Numbered Edition'),
  ('FS-005', 7887, 'Lettered', 'Lettered Edition'),
  ('FS-007', 7760, 'Artist', 'Artist Edition'),
  ('FS-007', 7761, 'Lettered', 'Lettered Edition'),
  ('FS-008', 7914, 'Artist', 'Artist Edition'),
  ('FS-008', 7915, 'Lettered', 'Lettered Edition'),
  ('FS-009', 7952, 'Numbered', 'Numbered Edition'),
  ('FS-009', 7953, 'Lettered', 'Lettered Edition'),
  ('FS-010', 7958, 'Numbered', 'Numbered Edition'),
  ('FS-010', 7959, 'Lettered', 'Lettered Edition'),
  ('FS-011', 7985, 'Numbered', 'Numbered Edition'),
  ('FS-011', 7986, 'Lettered', 'Lettered Edition'),
  ('FS-012', 7996, 'Numbered', 'Numbered Edition'),
  ('FS-012', 7997, 'Lettered', 'Lettered Edition'),
  ('FS-014', 8003, 'Numbered', 'Numbered Edition'),
  ('FS-014', 8004, 'Lettered', 'Lettered Edition');

-- Foto's die op L zelf staan, en hun doel-subeditie
create temp table fs_foto (groep text, photo_id int primary key, doel int not null) on commit drop;
insert into fs_foto values
  ('FS-009', 26966, 7952),
  ('FS-009', 26967, 7952),
  ('FS-009', 26968, 7952),
  ('FS-009', 26969, 7952),
  ('FS-009', 26970, 7952),
  ('FS-009', 26971, 7952),
  ('FS-009', 26972, 7952),
  ('FS-010', 27028, 7958),
  ('FS-010', 27029, 7958),
  ('FS-010', 27030, 7958),
  ('FS-010', 27031, 7958),
  ('FS-010', 27032, 7958),
  ('FS-010', 27033, 7958),
  ('FS-010', 27034, 7958),
  ('FS-010', 27035, 7958),
  ('FS-010', 27036, 7958),
  ('FS-010', 27037, 7958),
  ('FS-010', 27038, 7958),
  ('FS-010', 27039, 7958),
  ('FS-010', 27040, 7958),
  ('FS-010', 27041, 7958);

-- Bijdragers van L die ook op C komen (Eric: alleen wie aan beide uitgaven meewerkte)
create temp table fs_bijdrager (groep text, contributor_id int, role text, primary key (groep, contributor_id, role)) on commit drop;
-- (geen)

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabellen (blijven bestaan tot Eric ze verwijdert; het herstelscript gebruikt ze) en het rapport.
--    Elke back-uprij bewaart de hele oorspronkelijke rij in kolom r. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_sub_editions as
  select now() as backup_at, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_backup_photos as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_backup_work_editions as
  select now() as backup_at, ''::text as groep, w as r from public.work_editions w with no data;
create table if not exists public.datacorrectie_fs_backup_edition_contributors as
  select now() as backup_at, ''::text as groep, ec as r from public.edition_contributors ec with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_backup_sub_editions enable row level security;
alter table public.datacorrectie_fs_backup_photos enable row level security;
alter table public.datacorrectie_fs_backup_work_editions enable row level security;
alter table public.datacorrectie_fs_backup_edition_contributors enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  fk record;
  uitgever_id int;
  n int;
begin
  if not exists (select 1 from fs_param) then raise exception 'Geen groepen in blok 1.'; end if;
  if (select count(*) from fs_param) > 10 then
    raise exception 'Meer dan 10 groepen in blok 1: de SQL-editor breekt na een minuut af.';
  end if;
  if exists (select 1 from fs_param p where not exists (select 1 from fs_groep g where g.groep = p.groep)) then
    raise exception 'Een groep in blok 1 staat niet in blok 2.';
  end if;
  if to_regclass('public.edition_redirects') is null then
    raise exception 'Tabel edition_redirects bestaat niet: eerst datacorrectie-schema-folio.sql draaien.';
  end if;
  if not exists (select 1 from information_schema.columns where table_schema = 'public'
                 and table_name = 'sub_editions' and column_name = 'publication_year') then
    raise exception 'Kolom sub_editions.publication_year bestaat niet.';
  end if;

  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;

  for r in select distinct v.state from fs_sub v
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select g.*, c.id as c_id, c.publisher_id as c_pub, c.is_limited_edition as c_lim,
                  l.id as l_id, l.publisher_id as l_pub, l.is_limited_edition as l_lim,
                  l.catalogue_number::text as l_cat_db, l.publication_year as l_jaar_db
           from fs_groep g join fs_param p using (groep)
           left join public.editions c on c.id = g.c
           left join public.editions l on l.id = g.l loop
    if exists (select 1 from public.datacorrectie_fs_backup_editions b where b.groep = r.groep) then
      raise exception '% staat al in de back-up: al verwerkt. Eerst herstellen.', r.groep;
    end if;
    if exists (select 1 from public.edition_redirects x where x.old_edition_id = r.l) then
      raise exception '%: editie % heeft al een doorverwijzing.', r.groep, r.l;
    end if;
    if r.c_id is null then raise exception '%: container % bestaat niet.', r.groep, r.c; end if;
    if r.l_id is null then raise exception '%: limited editierij % bestaat niet.', r.groep, r.l; end if;
    if r.c_pub <> uitgever_id or r.l_pub <> uitgever_id then
      raise exception '%: editie % of % is niet van The Folio Society.', r.groep, r.c, r.l;
    end if;
    if r.c_lim is distinct from false then raise exception '%: container % is limited.', r.groep, r.c; end if;
    if r.l_lim is distinct from true then raise exception '%: editie % is niet (meer) limited.', r.groep, r.l; end if;
    if r.l_cat_db is distinct from r.l_cat or r.l_jaar_db is distinct from r.l_jaar then
      raise exception '%: editie % heeft catalogusnummer % en jaar %, het csv zegt % en %.',
        r.groep, r.l, r.l_cat_db, r.l_jaar_db, r.l_cat, r.l_jaar;
    end if;

    -- dezelfde subedities als in het csv, allemaal limited
    if exists (
      (select s.id from public.sub_editions s where s.edition_id = r.l
       except select v.sub_edition_id from fs_sub v where v.groep = r.groep)
      union all
      (select v.sub_edition_id from fs_sub v where v.groep = r.groep
       except select s.id from public.sub_editions s where s.edition_id = r.l)
    ) then
      raise exception '%: de subedities van editie % verschillen van het csv.', r.groep, r.l;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.l and s.is_limited_edition is distinct from true) then
      raise exception '%: editie % heeft een niet-limited subeditie.', r.groep, r.l;
    end if;
    if not exists (select 1 from fs_sub v where v.groep = r.groep and v.sub_edition_id = r.notes_doel) then
      raise exception '%: notes-doel S% is geen subeditie van de groep.', r.groep, r.notes_doel;
    end if;

    -- een naam die al ingevuld is, niet overschrijven (de soort komt uit het csv: Eric heeft ze beslist)
    if exists (select 1 from fs_sub v join public.sub_editions s on s.id = v.sub_edition_id
               where v.groep = r.groep and nullif(trim(s.name), '') is not null and s.name <> v.name) then
      raise exception '%: de naam van een subeditie is al anders ingevuld dan het voorstel.', r.groep;
    end if;

    -- zelfde werken op L en C
    if exists (
      (select w.work_id from public.work_editions w where w.edition_id = r.l
       except select w.work_id from public.work_editions w where w.edition_id = r.c)
      union all
      (select w.work_id from public.work_editions w where w.edition_id = r.c
       except select w.work_id from public.work_editions w where w.edition_id = r.l)
    ) then
      raise exception '%: editie % en % hebben niet dezelfde werken.', r.groep, r.c, r.l;
    end if;

    -- de eigen foto's van L zijn precies die uit het csv, en elk doel is een subeditie van L
    if exists (
      (select ph.id from public.photos ph where ph.edition_id = r.l
       except select f.photo_id from fs_foto f where f.groep = r.groep)
      union all
      (select f.photo_id from fs_foto f where f.groep = r.groep
       except select ph.id from public.photos ph where ph.edition_id = r.l and ph.sub_edition_id is null)
    ) then
      raise exception '%: de eigen foto''s van editie % verschillen van het csv.', r.groep, r.l;
    end if;
    if exists (select 1 from fs_foto f where f.groep = r.groep
               and not exists (select 1 from public.sub_editions s where s.id = f.doel and s.edition_id = r.l)) then
      raise exception '%: een fotodoel is geen subeditie van editie %.', r.groep, r.l;
    end if;

    -- de bijdragers voor C staan op L
    if exists (select 1 from fs_bijdrager b where b.groep = r.groep
               and not exists (select 1 from public.edition_contributors ec
                               where ec.edition_id = r.l and ec.contributor_id = b.contributor_id and ec.role::text = b.role)) then
      raise exception '%: een bijdrager uit het csv staat niet op editie %.', r.groep, r.l;
    end if;
  end loop;

  -- Geen andere tabel verwijst naar L (behalve de tabellen die dit script zelf afhandelt)
  for fk in
    select kcu.table_schema, kcu.table_name, kcu.column_name
    from information_schema.referential_constraints rc
    join information_schema.key_column_usage kcu
      on kcu.constraint_schema = rc.constraint_schema and kcu.constraint_name = rc.constraint_name
    join information_schema.constraint_column_usage ccu
      on ccu.constraint_schema = rc.unique_constraint_schema and ccu.constraint_name = rc.unique_constraint_name
    where ccu.table_schema = 'public' and ccu.table_name = 'editions' and ccu.column_name = 'id'
      and (kcu.table_schema, kcu.table_name, kcu.column_name) not in (
        ('public', 'sub_editions', 'edition_id'), ('public', 'photos', 'edition_id'),
        ('public', 'work_editions', 'edition_id'), ('public', 'edition_contributors', 'edition_id'),
        ('public', 'edition_redirects', 'new_edition_id'))
  loop
    execute format('select count(*) from %I.%I x join fs_groep g on g.l = x.%I join fs_param p using (groep)',
                   fk.table_schema, fk.table_name, fk.column_name) into n;
    if n > 0 then
      raise exception '%.% verwijst nog naar % limited editierij(en) in deze portie.', fk.table_name, fk.column_name, n;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. De betrokken rijen, eenmaal bepaald, en de back-up
-- -----------------------------------------------------------------------------------------------------
create temp table fs_g on commit drop as
select g.groep, g.c, g.l from fs_groep g join fs_param p using (groep);

-- subedities van C en van L (van = waar ze vandaan komen)
create temp table fs_s on commit drop as
select g.groep, s.id as sub_edition_id, 'C' as van from fs_g g join public.sub_editions s on s.edition_id = g.c
union all
select g.groep, s.id, 'L' from fs_g g join public.sub_editions s on s.edition_id = g.l;

-- foto's van C, L en al hun subedities (gewone joins met union all, geen "or")
create temp table fs_ph on commit drop as
select distinct x.photo_id, x.groep
from (
  select ph.id as photo_id, g.groep from fs_g g join public.photos ph on ph.edition_id = g.c
  union all
  select ph.id, g.groep from fs_g g join public.photos ph on ph.edition_id = g.l
  union all
  select ph.id, s.groep from fs_s s join public.photos ph on ph.sub_edition_id = s.sub_edition_id
) x;

insert into public.datacorrectie_fs_backup_editions
  select now(), g.groep, 'C', e from public.editions e join fs_g g on g.c = e.id
  union all
  select now(), g.groep, 'L', e from public.editions e join fs_g g on g.l = e.id;
insert into public.datacorrectie_fs_backup_sub_editions
  select now(), x.groep, s from public.sub_editions s join fs_s x on x.sub_edition_id = s.id;
insert into public.datacorrectie_fs_backup_photos
  select now(), x.groep, ph from public.photos ph join fs_ph x on x.photo_id = ph.id;
insert into public.datacorrectie_fs_backup_work_editions
  select now(), g.groep, w from public.work_editions w join fs_g g on g.c = w.edition_id
  union all
  select now(), g.groep, w from public.work_editions w join fs_g g on g.l = w.edition_id;
insert into public.datacorrectie_fs_backup_edition_contributors
  select now(), g.groep, ec from public.edition_contributors ec join fs_g g on g.c = ec.edition_id
  union all
  select now(), g.groep, ec from public.edition_contributors ec join fs_g g on g.l = ec.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 6. Stand vóór de wijziging, en wat er na de wijziging moet staan
-- -----------------------------------------------------------------------------------------------------
create temp table fs_voor on commit drop as
with sub as (
  select x.groep, x.van, s.*, ls.name as state_name
  from fs_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.* from fs_ph x join public.photos ph on ph.id = x.photo_id
)
select g.groep, 1 as nr, 'C: editie ' || g.c || ' (' || coalesce(c.catalogue_number::text, '-') || ', ' || coalesce(c.publication_year::text, '-') || ')' as onderdeel,
       concat_ws('; ', 'limited ' || c.is_limited_edition, 'taal ' || coalesce(c.language, 'leeg')) as waarde
from fs_g g join public.editions c on c.id = g.c
union all
select g.groep, 2, 'L: editie ' || g.l,
       coalesce((select concat_ws('; ', 'bestaat', 'catalogusnummer ' || coalesce(e.catalogue_number::text, '-'), 'jaar ' || coalesce(e.publication_year::text, '-'))
                 from public.editions e where e.id = g.l), 'opgeheven')
from fs_g g
union all
select g.groep, 3, 'doorverwijzing /edition/' || g.l,
       coalesce((select '→ /edition/' || r.new_edition_id || ' (oud nummer ' || coalesce(r.old_catalogue_number, '-') || ')'
                 from public.edition_redirects r where r.old_edition_id = g.l), 'geen')
from fs_g g
union all
select g.groep, 4, 'bijdragers C',
       coalesce((select string_agg(w.contributor_id || ' ' || w.role, ', ' order by w.contributor_id, w.role::text)
                 from public.edition_contributors w where w.edition_id = g.c), 'geen')
from fs_g g
union all
select g.groep, 5, 'werken C / L',
       (select count(*) from public.work_editions w where w.edition_id = g.c) || ' / ' ||
       (select count(*) from public.work_editions w where w.edition_id = g.l)
from fs_g g
union all
select groep, (10 + row_number() over (partition by groep order by van, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ', van ' || van || ')',
       concat_ws('; ',
         'editie ' || edition_id,
         'soort ' || coalesce(state_name, 'leeg'),
         'naam ' || coalesce(name, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'),
         'jaar ' || coalesce(publication_year::text, 'leeg'),
         'notes ' || coalesce(length(notes) || ' tekens', 'leeg'),
         'pagina''s ' || coalesce(left(pages_description, 40), 'leeg'),
         'printer ' || coalesce(printer, 'leeg'),
         'binder ' || coalesce(binder, 'leeg'),
         'url ' || coalesce(publisher_url, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from fs_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep;

create temp table fs_tel_voor on commit drop as
select g.groep,
  exists (select 1 from public.editions e where e.id = g.l) as l_bestaat,
  (select count(*) from public.sub_editions s where s.edition_id = g.c) as subs_c,
  (select count(*) from public.sub_editions s where s.edition_id = g.l) as subs_l,
  (select count(*) from public.photos ph where ph.edition_id = g.l) as fotos_l,
  (select count(*) from fs_ph x join public.photos ph on ph.id = x.photo_id where x.groep = g.groep) as fotos,
  (select count(*) from public.work_editions w where w.edition_id = g.c) as we_c,
  (select count(*) from public.work_editions w where w.edition_id = g.l) as we_l,
  (select count(*) from public.edition_contributors w where w.edition_id = g.c) as ec_c,
  (select count(*) from public.edition_contributors w where w.edition_id = g.l) as ec_l,
  (select count(*) from public.edition_redirects r where r.old_edition_id = g.l and r.new_edition_id = g.c) as doorverwijzing,
  (select e.catalogue_number::text from public.editions e where e.id = g.l) as cat_l,
  (select string_agg(nr, ', ' order by nr) from (
     select e.catalogue_number::text as nr from public.editions e where e.id = g.c
     union all
     select s.catalogue_number::text from fs_s x join public.sub_editions s on s.id = x.sub_edition_id where x.groep = g.groep
   ) z) as cats_zonder_l
from fs_g g;

-- eigenaars met een hoofdfoto vooraf (L niet: die verdwijnt)
create temp table fs_hoofd_voor on commit drop as
select distinct x.groep, ph.edition_id, ph.sub_edition_id
from fs_ph x join public.photos ph on ph.id = x.photo_id
join fs_g g on g.groep = x.groep
where ph.is_main and ph.edition_id is distinct from g.l;

-- Subedities van L: alles wat na de wijziging moet staan. Lege velden ("" telt als leeg) worden aangevuld uit L.
create temp table fs_doel_sub on commit drop as
select v.groep, s.id, g.c as edition_id, ls.id as limited_state_id, v.name,
  coalesce(nullif(trim(s.pages_description), ''), nullif(trim(l.pages_description), ''), s.pages_description) as pages_description,
  coalesce(nullif(trim(s.printer), ''), nullif(trim(l.printer), ''), s.printer) as printer,
  coalesce(nullif(trim(s.binder), ''), nullif(trim(l.binder), ''), s.binder) as binder,
  coalesce(nullif(trim(s.publisher_url), ''), nullif(trim(l.publisher_url), ''), s.publisher_url) as publisher_url,
  case when s.id = g.notes_doel then coalesce(nullif(trim(s.notes), ''), nullif(trim(l.notes), ''), s.notes)
       else s.notes end as notes,
  case when l.publication_year is distinct from c.publication_year then coalesce(s.publication_year, l.publication_year)
       else s.publication_year end as publication_year
from fs_sub v
join fs_groep g on g.groep = v.groep
join fs_param p on p.groep = v.groep
join public.sub_editions s on s.id = v.sub_edition_id
join public.editions l on l.id = g.l
join public.editions c on c.id = g.c
join public.limited_states ls on ls.name = v.state;

create temp table fs_doel_foto on commit drop as
select f.groep, f.photo_id as id, null::int as edition_id, f.doel as sub_edition_id, false as is_main
from fs_foto f join fs_param p using (groep);

-- -----------------------------------------------------------------------------------------------------
-- 7. De wijzigingen
-- -----------------------------------------------------------------------------------------------------

-- 7a. Subedities: naar C, soort en naam, velden van L
update public.sub_editions s
set edition_id = d.edition_id,
    is_limited_edition = true,
    limited_state_id = d.limited_state_id,
    name = d.name,
    pages_description = d.pages_description,
    printer = d.printer,
    binder = d.binder,
    publisher_url = d.publisher_url,
    notes = d.notes,
    publication_year = d.publication_year
from fs_doel_sub d
where s.id = d.id;

-- 7b. Foto's op L zelf naar de Numbered; nooit als hoofdfoto
update public.photos ph
set edition_id = d.edition_id,
    sub_edition_id = d.sub_edition_id,
    is_main = d.is_main
from fs_doel_foto d
where ph.id = d.id;

-- 7c. C aanvullen: taal (alleen als leeg)
update public.editions c
set language = g.taal
from fs_groep g
join fs_param p using (groep)
where c.id = g.c and g.taal is not null and nullif(trim(c.language), '') is null;

-- 7d. Bijdragers die aan beide uitgaven meewerkten: van L naar C (rol zoals op L)
insert into public.edition_contributors (edition_id, contributor_id, role)
select g.c, ec.contributor_id, ec.role
from fs_bijdrager b
join fs_groep g on g.groep = b.groep
join fs_param p on p.groep = b.groep
join public.edition_contributors ec on ec.edition_id = g.l and ec.contributor_id = b.contributor_id and ec.role::text = b.role
where not exists (select 1 from public.edition_contributors x
                  where x.edition_id = g.c and x.contributor_id = ec.contributor_id and x.role = ec.role);

-- 7e. Doorverwijzing L → C
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
select g.l, g.c, l.catalogue_number::text, 'Folio patroon B: ' || g.groep
from fs_g g join public.editions l on l.id = g.l;

-- 7f. L opheffen: koppelingen, dan de rij zelf
delete from public.work_editions w using fs_g g where w.edition_id = g.l;
delete from public.edition_contributors ec using fs_g g where ec.edition_id = g.l;
delete from public.editions e using fs_g g where e.id = g.l;

-- -----------------------------------------------------------------------------------------------------
-- 8. Stand na de wijziging, rapport (voor en na) en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table fs_na on commit drop as
with sub as (
  select x.groep, x.van, s.*, ls.name as state_name
  from fs_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.* from fs_ph x join public.photos ph on ph.id = x.photo_id
)
select g.groep, 1 as nr, 'C: editie ' || g.c || ' (' || coalesce(c.catalogue_number::text, '-') || ', ' || coalesce(c.publication_year::text, '-') || ')' as onderdeel,
       concat_ws('; ', 'limited ' || c.is_limited_edition, 'taal ' || coalesce(c.language, 'leeg')) as waarde
from fs_g g join public.editions c on c.id = g.c
union all
select g.groep, 2, 'L: editie ' || g.l,
       coalesce((select concat_ws('; ', 'bestaat', 'catalogusnummer ' || coalesce(e.catalogue_number::text, '-'), 'jaar ' || coalesce(e.publication_year::text, '-'))
                 from public.editions e where e.id = g.l), 'opgeheven')
from fs_g g
union all
select g.groep, 3, 'doorverwijzing /edition/' || g.l,
       coalesce((select '→ /edition/' || r.new_edition_id || ' (oud nummer ' || coalesce(r.old_catalogue_number, '-') || ')'
                 from public.edition_redirects r where r.old_edition_id = g.l), 'geen')
from fs_g g
union all
select g.groep, 4, 'bijdragers C',
       coalesce((select string_agg(w.contributor_id || ' ' || w.role, ', ' order by w.contributor_id, w.role::text)
                 from public.edition_contributors w where w.edition_id = g.c), 'geen')
from fs_g g
union all
select g.groep, 5, 'werken C / L',
       (select count(*) from public.work_editions w where w.edition_id = g.c) || ' / ' ||
       (select count(*) from public.work_editions w where w.edition_id = g.l)
from fs_g g
union all
select groep, (10 + row_number() over (partition by groep order by van, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ', van ' || van || ')',
       concat_ws('; ',
         'editie ' || edition_id,
         'soort ' || coalesce(state_name, 'leeg'),
         'naam ' || coalesce(name, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'),
         'jaar ' || coalesce(publication_year::text, 'leeg'),
         'notes ' || coalesce(length(notes) || ' tekens', 'leeg'),
         'pagina''s ' || coalesce(left(pages_description, 40), 'leeg'),
         'printer ' || coalesce(printer, 'leeg'),
         'binder ' || coalesce(binder, 'leeg'),
         'url ' || coalesce(publisher_url, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from fs_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep;

create temp table fs_tel_na on commit drop as
select g.groep,
  exists (select 1 from public.editions e where e.id = g.l) as l_bestaat,
  (select count(*) from public.sub_editions s where s.edition_id = g.c) as subs_c,
  (select count(*) from public.sub_editions s where s.edition_id = g.l) as subs_l,
  (select count(*) from public.photos ph where ph.edition_id = g.l) as fotos_l,
  (select count(*) from fs_ph x join public.photos ph on ph.id = x.photo_id where x.groep = g.groep) as fotos,
  (select count(*) from public.work_editions w where w.edition_id = g.c) as we_c,
  (select count(*) from public.work_editions w where w.edition_id = g.l) as we_l,
  (select count(*) from public.edition_contributors w where w.edition_id = g.c) as ec_c,
  (select count(*) from public.edition_contributors w where w.edition_id = g.l) as ec_l,
  (select count(*) from public.edition_redirects r where r.old_edition_id = g.l and r.new_edition_id = g.c) as doorverwijzing,
  (select e.catalogue_number::text from public.editions e where e.id = g.l) as cat_l,
  (select string_agg(nr, ', ' order by nr) from (
     select e.catalogue_number::text as nr from public.editions e where e.id = g.c
     union all
     select s.catalogue_number::text from fs_s x join public.sub_editions s on s.id = x.sub_edition_id where x.groep = g.groep
   ) z) as cats_zonder_l
from fs_g g;

-- 8a. De stand voor en na (ter info)
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', coalesce(v.groep, n.groep), coalesce(v.nr, n.nr), coalesce(v.onderdeel, n.onderdeel),
       v.waarde, n.waarde, true
from fs_voor v
full join fs_na n on n.groep = v.groep and n.onderdeel = v.onderdeel;

-- 8b. Controles per groep (ok = false houdt de commit tegen)
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', v.groep, c.nr, c.onderdeel, c.voor, c.na, c.ok
from fs_tel_voor v
join fs_tel_na n using (groep)
cross join lateral (
  select 100 as nr, 'CONTROLE limited editierij opgeheven' as onderdeel,
         v.l_bestaat::text as voor, n.l_bestaat::text as na, v.l_bestaat and not n.l_bestaat as ok
  union all
  select 101, 'CONTROLE doorverwijzing L → C', v.doorverwijzing::text, n.doorverwijzing::text, n.doorverwijzing = 1
  union all
  select 102, 'CONTROLE subedities op C = vooraf C + L', v.subs_c || ' + ' || v.subs_l, n.subs_c || ' + ' || n.subs_l,
         n.subs_c = v.subs_c + v.subs_l and n.subs_l = 0
  union all
  select 103, 'CONTROLE foto''s: geen verloren, geen meer op L', v.fotos || ' (op L ' || v.fotos_l || ')', n.fotos || ' (op L ' || n.fotos_l || ')',
         n.fotos = v.fotos and n.fotos_l = 0
  union all
  select 104, 'CONTROLE werken: C gelijk, L leeg', v.we_c || ' / ' || v.we_l, n.we_c || ' / ' || n.we_l,
         n.we_c = v.we_c and n.we_l = 0
  union all
  select 105, 'CONTROLE bijdragers: C + toegevoegd, L leeg', v.ec_c || ' / ' || v.ec_l, n.ec_c || ' / ' || n.ec_l,
         n.ec_l = 0 and n.ec_c = v.ec_c + (select count(*) from fs_bijdrager b
                                           where b.groep = v.groep
                                             and not exists (select 1 from public.datacorrectie_fs_backup_edition_contributors x
                                                             join fs_g g on g.groep = x.groep
                                                             where x.groep = v.groep and (x.r).edition_id = g.c
                                                               and (x.r).contributor_id = b.contributor_id and (x.r).role::text = b.role))
  union all
  select 106, 'CONTROLE catalogusnummers gelijk (op dat van L na, dat staat in edition_redirects)',
         v.cats_zonder_l || ' | L ' || coalesce(v.cat_l, '-'), n.cats_zonder_l || ' | L ' || coalesce(n.cat_l, '-'),
         n.cats_zonder_l is not distinct from v.cats_zonder_l and n.cat_l is null
) c;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', g.groep, 107, 'CONTROLE subedities volgen het voorstel (velden, soort, naam, jaar, notes)', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fs_g g
left join (
  select d.groep, count(*) as n
  from fs_doel_sub d join public.sub_editions s on s.id = d.id
  where (s.edition_id, s.is_limited_edition, s.limited_state_id, s.name, s.pages_description, s.printer, s.binder,
         s.publisher_url, s.notes, s.publication_year)
        is distinct from
        (d.edition_id, true, d.limited_state_id, d.name, d.pages_description, d.printer, d.binder,
         d.publisher_url, d.notes, d.publication_year)
  group by d.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 108, 'CONTROLE notes-doel heeft notes', null,
       'S' || gr.notes_doel || ': ' || coalesce(length(s.notes) || ' tekens', 'leeg'), s.notes is not null
from fs_g g join fs_groep gr using (groep) join public.sub_editions s on s.id = gr.notes_doel
union all
select now(), 'correctie', g.groep, 109, 'CONTROLE foto''s van L staan op hun doel, geen hoofdfoto', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fs_g g
left join (
  select d.groep, count(*) as n from fs_doel_foto d join public.photos ph on ph.id = d.id
  where (ph.edition_id, ph.sub_edition_id, ph.is_main) is distinct from (d.edition_id, d.sub_edition_id, d.is_main)
  group by d.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 110, 'CONTROLE hoogstens één hoofdfoto per eigenaar', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fs_g g
left join (
  select groep, count(*) as n from (
    select x.groep, ph.edition_id, ph.sub_edition_id from fs_ph x join public.photos ph on ph.id = x.photo_id
    where ph.is_main group by 1, 2, 3 having count(*) > 1) y
  group by groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 111, 'CONTROLE wie vooraf een hoofdfoto had, heeft er nog een', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fs_g g
left join (
  select h.groep, count(*) as n from fs_hoofd_voor h
  where not exists (select 1 from fs_ph x join public.photos ph on ph.id = x.photo_id
                    where x.groep = h.groep and ph.is_main
                      and ph.edition_id is not distinct from h.edition_id and ph.sub_edition_id is not distinct from h.sub_edition_id)
  group by h.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 112, 'CONTROLE taal van C', null, coalesce(c.language, 'leeg'),
       gr.taal is null or c.language is not distinct from gr.taal or nullif(trim(b_taal.taal), '') is not null
from fs_g g join fs_groep gr using (groep) join public.editions c on c.id = g.c
left join lateral (select (b.r).language as taal from public.datacorrectie_fs_backup_editions b
                   where b.groep = g.groep and b.rol = 'C') b_taal on true
union all
-- ter info: foto's van L met dezelfde bron als een foto die al op het doel stond (mogelijk dubbel; niets weggegooid)
select now(), 'correctie', g.groep, 120, 'ter info: mogelijk dubbele foto''s (zelfde bron als op het doel)', null,
       coalesce(x.tekst, 'geen'), true
from fs_g g
left join (
  select d.groep, string_agg(d.id || ' ~ ' || o.id, ', ' order by d.id, o.id) as tekst
  from fs_doel_foto d
  join public.photos ph on ph.id = d.id
  join public.photos o on o.sub_edition_id = d.sub_edition_id and o.id <> d.id and o.source = ph.source
  where not exists (select 1 from fs_doel_foto d2 where d2.id = o.id)
  group by d.groep
) x on x.groep = g.groep;

-- 8c. Over alles heen
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', 'ALLE', 900, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x
union all
select now(), 'correctie', 'ALLE', 901, 'CONTROLE doorverwijzingen naar een editie die niet bestaat', null, x.n::text, x.n = 0
from (select count(*) as n from public.edition_redirects r
      where not exists (select 1 from public.editions e where e.id = r.new_edition_id)) x
union all
select now(), 'correctie', 'ALLE', 902, 'CONTROLE doorverwijzingen vanaf een editie die nog bestaat', null, x.n::text, x.n = 0
from (select count(*) as n from public.edition_redirects r
      join public.editions e on e.id = r.old_edition_id) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'correctie' and not ok;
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
                    E'\n' order by groep, nr, onderdeel)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'correctie';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'correctie' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'correctie')
-- order by groep, nr, onderdeel;
