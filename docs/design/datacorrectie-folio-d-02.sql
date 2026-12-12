-- =====================================================================================================
-- Datacorrectie The Folio Society, ronde D, portie 02 van 02: de heruitgaven van E3267 (2014) en E3348 (2016).
-- Gegenereerd door scripts/genereer-folio-d.mjs uit de momentopname folio-d-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, ronde D.
--
-- Per editie: een nieuwe gewone editie zonder catalogusnummer (velden van de heruitgave, werk en bijdragers van de
-- oude editie); de printing (S7186, S7276) verhuist ernaar en houdt haar nummer; de oude editie wordt een container
-- (vlag false) met de limited (E3267: Numbered 1000 en de 14 foto's van de editie; E3348: Limited 1000 met de fysieke
-- velden van de editie) en een nieuwe Lettered (1637.3, 20; 1718.3, 25).
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3267 en /edition/3348 (Numbered of Limited en Lettered, geen standard-kaart); de nieuwe edities via de titelpagina (één printing).
--   Terugzetten: datacorrectie-folio-d-02-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E3267: E3267 is_limited_edition true → false
--   E3348: E3348 is_limited_edition true → false
--   E3267: S7185 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label 2010 limited edition: 1000 numbered copies for sale to me… → Limited to 1000 numbered copies
--   E3267: S7186 edition_id 3267 → E3267-2014; sequence_number 2 → 1
--   E3348: S7275 limited_state_id leeg → 8; name leeg → Limited Edition; limited_edition_count leeg → 1000; impression_label First printing: 2011, limited, signed by Quentin Blake → Limited to 1000 copies, each signed by Quentin Blake; binding_type leeg → Full leather; slipcase false → true; size_dimensions leeg → 266 × 222 × 27 mm.; typeface leeg → Garamond
--   E3348: S7276 edition_id 3348 → E3348-2016; sequence_number 2 → 1
--   E3267: nieuwe editie E3267-2014 (The Holy Land, Egypt and Nubia, 2014)
--   E3348: nieuwe editie E3348-2016 (Candide or Optimism, 2016)
--   E3267: nieuwe subeditie 1637.3 Lettered Edition (20)
--   E3348: nieuwe subeditie 1718.3 Lettered Edition (25)
--   E3267: 14 foto's E3267 → S7185
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_d_log (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists public.datacorrectie_fs_d_backup_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_d_backup_subs as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_d_backup_photos as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_d_log enable row level security;
alter table public.datacorrectie_fs_d_backup_editions enable row level security;
alter table public.datacorrectie_fs_d_backup_subs enable row level security;
alter table public.datacorrectie_fs_d_backup_photos enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

create temp table fd_nieuw (sleutel text primary key, tabel text not null, id int not null, groep text not null) on commit drop;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  bezet text;
  fk record;
  n int;
begin
  if exists (select 1 from public.datacorrectie_fs_d_log where portie = '02') then
    raise exception 'Portie 02 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3267) then
    fouten := fouten || E'\n' || 'E3267: E3267 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3267) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3267: E3267 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3267), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3267) is distinct from ($nt$1637.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3267: E3267 catalogue_number: verwacht 1637.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3267), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3267) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3267: E3267 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3267), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3267) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3267: E3267 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3267), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3348) then
    fouten := fouten || E'\n' || 'E3348: E3348 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3348) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3348: E3348 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3348), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3348) is distinct from ($nt$1718$nt$)::text then
      fouten := fouten || E'\n' || 'E3348: E3348 catalogue_number: verwacht 1718, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3348), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3348) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: E3348 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3348), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3348) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3348: E3348 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3348), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7185) then
    fouten := fouten || E'\n' || 'E3267: S7185 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7185) is distinct from (3267)::text then
      fouten := fouten || E'\n' || 'E3267: S7185 edition_id: verwacht 3267, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7185) is distinct from ($nt$1637.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3267: S7185 catalogue_number: verwacht 1637.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7185) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3267: S7185 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7185) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3267: S7185 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7185) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3267: S7185 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7185) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3267: S7185 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7185) is distinct from ($nt$2010 limited edition: 1000 numbered copies for sale to members and 20 lettered copies not for sale$nt$)::text then
      fouten := fouten || E'\n' || 'E3267: S7185 impression_label: verwacht 2010 limited edition: 1000 numbered copies for sale to me…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7186) then
    fouten := fouten || E'\n' || 'E3267: S7186 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7186) is distinct from (3267)::text then
      fouten := fouten || E'\n' || 'E3267: S7186 edition_id: verwacht 3267, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7186) is distinct from ($nt$1637.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3267: S7186 catalogue_number: verwacht 1637.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7186) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3267: S7186 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
    if (select x.sequence_number::text from public.sub_editions x where x.id = 7186) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3267: S7186 sequence_number: verwacht 2, nu ' || coalesce(left((select x.sequence_number::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7275) then
    fouten := fouten || E'\n' || 'E3348: S7275 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7275) is distinct from (3348)::text then
      fouten := fouten || E'\n' || 'E3348: S7275 edition_id: verwacht 3348, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$1718.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3348: S7275 catalogue_number: verwacht 1718.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7275) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3348: S7275 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$First printing: 2011, limited, signed by Quentin Blake$nt$)::text then
      fouten := fouten || E'\n' || 'E3348: S7275 impression_label: verwacht First printing: 2011, limited, signed by Quentin Blake, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7275) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3348: S7275 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7275) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3348: S7275 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7276) then
    fouten := fouten || E'\n' || 'E3348: S7276 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7276) is distinct from (3348)::text then
      fouten := fouten || E'\n' || 'E3348: S7276 edition_id: verwacht 3348, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7276) is distinct from ($nt$1718.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3348: S7276 catalogue_number: verwacht 1718.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7276) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3348: S7276 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
    if (select x.sequence_number::text from public.sub_editions x where x.id = 7276) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3348: S7276 sequence_number: verwacht 2, nu ' || coalesce(left((select x.sequence_number::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
  end if;
  if (select count(*) from public.photos where edition_id = 3267 and sub_edition_id is null) <> 14
     or exists (select 1 from public.photos where edition_id = 3267 and sub_edition_id is null and id not in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626)) then
    fouten := fouten || E'\n' || 'E3267: E3267 heeft niet precies de 14 foto''s van de momentopname';
  end if;
  if exists (select 1 from public.photos where edition_id = 3267 and sub_edition_id is not null) then
    fouten := fouten || E'\n' || 'E3267: E3267 heeft foto''s die aan een editie én een subeditie hangen';
  end if;
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = 7185) <> 0 then
    fouten := fouten || E'\n' || 'E3267: S7185 heeft niet 0 hoofdfoto''s zoals in de momentopname';
  end if;

  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1637.3$nt$::text), '\.0$', '')
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1637.3$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3267: nummer 1637.3 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1718.3$nt$::text), '\.0$', '')
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1718.3$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3348: nummer 1718.3 is al in gebruik: ' || bezet;
  end if;
  if (select name from public.limited_states where id = 2) is distinct from 'Numbered' then
    fouten := fouten || E'\n' || 'limited_states 2 is niet "Numbered"';
  end if;
  if (select name from public.limited_states where id = 8) is distinct from 'Limited' then
    fouten := fouten || E'\n' || 'limited_states 8 is niet "Limited"';
  end if;
  if (select name from public.limited_states where id = 1) is distinct from 'Lettered' then
    fouten := fouten || E'\n' || 'limited_states 1 is niet "Lettered"';
  end if;
  select string_agg(column_name, ', ') into bezet from information_schema.columns
  where table_schema = 'public' and table_name = 'editions' and is_nullable = 'NO' and column_name = any (array['series_id', 'catalogue_number', 'sequence_number', 'isbn', 'folio_number', 'limited_edition_count', 'typeface', 'details', 'publisher_url', 'pages_description']::text[]);
  if bezet is not null then
    fouten := fouten || E'\n' || 'editions: deze kolommen mogen niet leeg zijn, maar de nieuwe editie laat ze leeg: ' || bezet;
  end if;



  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_d_backup_editions (backup_at, portie, groep, r)
select now(), '02', 'd', e from public.editions e where e.id in (3267, 3348);
insert into public.datacorrectie_fs_d_backup_subs (backup_at, portie, groep, r)
select now(), '02', 'd', s from public.sub_editions s where s.id in (7185, 7186, 7275, 7276);
insert into public.datacorrectie_fs_d_backup_photos (backup_at, portie, groep, r)
select now(), '02', 'd', ph from public.photos ph where ph.id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626);

insert into public.datacorrectie_fs_d_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '02', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- E3267: nieuwe editie E3267-2014
with x as (
  insert into public.editions (title, publisher_id, series_id, language, publication_year, catalogue_number, sequence_number, isbn, folio_number, is_limited_edition, limited_edition_count, size_dimensions, pages_description, binding_type, typeface, printer, binder, details, publisher_url, slipcase, dustjacket, clamshell, notes)
  values ($nt$The Holy Land, Egypt and Nubia$nt$,
          2,
          null,
          $nt$English$nt$,
          2014,
          null,
          null,
          null,
          null,
          false,
          null,
          $nt$377 × 277 × 34–36 mm$nt$,
          $nt$2 vols: [i–vi], [1] 2–284 [285–290]; [i–vi], [1] 2–258 [259–266]$nt$,
          $nt$Full canvas$nt$,
          null,
          $nt$PiginiGroup$nt$,
          $nt$PiginiGroup$nt$,
          null,
          null,
          true,
          false,
          false,
          $nt$First printing reissued [i.e. second impression]: 2014. Now measuring 377 × 277 × 34–36 mm with pagination [i–vi], [1] 2–284 [285–290] for the first volume and [i–vi], [1] 2–258 [259–266] for the second. Printed and bound by PiginiGroup. Red slip cases. Printed without limitation in a further reduced format (Folio 78, under catalogue number 1637).$nt$)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3267-2014', 'editions', id, 'E3267' from x;
insert into public.work_editions (work_id, edition_id) select 1876, id from fd_nieuw where sleutel = 'E3267-2014';
insert into public.edition_contributors (edition_id, contributor_id, role) select id, 1680, 'Illustrator' from fd_nieuw where sleutel = 'E3267-2014';
insert into public.edition_contributors (edition_id, contributor_id, role) select id, 1681, 'Illustrator' from fd_nieuw where sleutel = 'E3267-2014';

-- E3348: nieuwe editie E3348-2016
with x as (
  insert into public.editions (title, publisher_id, series_id, language, publication_year, catalogue_number, sequence_number, isbn, folio_number, is_limited_edition, limited_edition_count, size_dimensions, pages_description, binding_type, typeface, printer, binder, details, publisher_url, slipcase, dustjacket, clamshell, notes)
  values ($nt$Candide or Optimism$nt$,
          2,
          null,
          $nt$English$nt$,
          2016,
          null,
          null,
          null,
          null,
          false,
          null,
          $nt$253 × 190 × 22 mm$nt$,
          null,
          $nt$Full cloth$nt$,
          null,
          $nt$Memminger MedienCentrum$nt$,
          $nt$Real Lachenmaier$nt$,
          null,
          null,
          true,
          false,
          false,
          $nt$First printing reissued [second impression]: 2016, printed without limitation in a reduced format with a new binding: full grey cloth blocked in silver, blue and black; black endleaves; grey slip case (Folio 78, under catalogue number 1718). u/wcarter dates this reissue to 2015.$nt$)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3348-2016', 'editions', id, 'E3348' from x;
insert into public.work_editions (work_id, edition_id) select 1978, id from fd_nieuw where sleutel = 'E3348-2016';
insert into public.edition_contributors (edition_id, contributor_id, role) select id, 347, 'Illustrator' from fd_nieuw where sleutel = 'E3348-2016';
insert into public.edition_contributors (edition_id, contributor_id, role) select id, 1404, 'Translator' from fd_nieuw where sleutel = 'E3348-2016';
insert into public.edition_contributors (edition_id, contributor_id, role) select id, 1554, 'Introduction' from fd_nieuw where sleutel = 'E3348-2016';

update public.editions set is_limited_edition = false
where id = 3267;   -- E3267

update public.editions set is_limited_edition = false
where id = 3348;   -- E3348

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 numbered copies$nt$
where id = 7185;   -- E3267

update public.sub_editions set edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014'),
    sequence_number = 1
where id = 7186;   -- E3267

update public.sub_editions set limited_state_id = 8,
    name = $nt$Limited Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 copies, each signed by Quentin Blake$nt$,
    binding_type = $nt$Full leather$nt$,
    slipcase = true,
    size_dimensions = $nt$266 × 222 × 27 mm.$nt$,
    typeface = $nt$Garamond$nt$
where id = 7275;   -- E3348

update public.sub_editions set edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016'),
    sequence_number = 1
where id = 7276;   -- E3348

-- E3267: nieuwe subeditie E3267-lettered (1637.3)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3267, true, 1, $nt$Lettered Edition$nt$, 20, $nt$20 lettered copies not for sale$nt$, $nt$1637.3$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3267-lettered', 'sub_editions', id, 'E3267' from x;

-- E3348: nieuwe subeditie E3348-lettered (1718.3)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3348, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1718.3$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3348-lettered', 'sub_editions', id, 'E3348' from x;

-- E3267: de 14 eigen foto's van E3267 naar S7185; is_main blijft alleen als S7185 er nog geen heeft
update public.photos ph
set sub_edition_id = 7185,
    edition_id = null,
    is_main = case when 0 > 0 then false else ph.is_main end
where ph.edition_id = 3267 and sub_edition_id is null and ph.id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626);

insert into public.datacorrectie_fs_d_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '02', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'd', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'd', 'E3267', 101, 'CONTROLE E3267: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3267), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3267) is true
union all
select now(), 'd', 'E3267', 102, 'CONTROLE E3267: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3267), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3267) is true
union all
select now(), 'd', 'E3348', 101, 'CONTROLE E3348: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3348), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3348) is true
union all
select now(), 'd', 'E3348', 102, 'CONTROLE E3348: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3348), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3348) is true
union all
select now(), 'd', 'E3267', 101, 'CONTROLE S7185: limited_state_id, name, limited_edition_count, impression_label zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end), ''), 'ok') from public.sub_editions x where x.id = 7185), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end) = '' from public.sub_editions x where x.id = 7185) is true
union all
select now(), 'd', 'E3267', 102, 'CONTROLE S7185: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7185), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7185) is true
union all
select now(), 'd', 'E3267', 101, 'CONTROLE S7186: edition_id, sequence_number zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (select id from fd_nieuw where sleutel = 'E3267-2014')::text then 'edition_id' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end), ''), 'ok') from public.sub_editions x where x.id = 7186), (select concat_ws(', ', case when x.edition_id::text is distinct from (select id from fd_nieuw where sleutel = 'E3267-2014')::text then 'edition_id' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end) = '' from public.sub_editions x where x.id = 7186) is true
union all
select now(), 'd', 'E3267', 102, 'CONTROLE S7186: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['edition_id', 'sequence_number']::text[]) = (to_jsonb(b.r) - array['edition_id', 'sequence_number']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7186), (select (to_jsonb(x) - array['edition_id', 'sequence_number']::text[]) = (to_jsonb(b.r) - array['edition_id', 'sequence_number']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7186) is true
union all
select now(), 'd', 'E3348', 101, 'CONTROLE S7275: limited_state_id, name, limited_edition_count, impression_label, binding_type, slipcase, size_dimensions, typeface zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 copies, each signed by Quentin Blake$nt$)::text then 'impression_label' end, case when x.binding_type::text is distinct from ($nt$Full leather$nt$)::text then 'binding_type' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from ($nt$266 × 222 × 27 mm.$nt$)::text then 'size_dimensions' end, case when x.typeface::text is distinct from ($nt$Garamond$nt$)::text then 'typeface' end), ''), 'ok') from public.sub_editions x where x.id = 7275), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 copies, each signed by Quentin Blake$nt$)::text then 'impression_label' end, case when x.binding_type::text is distinct from ($nt$Full leather$nt$)::text then 'binding_type' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from ($nt$266 × 222 × 27 mm.$nt$)::text then 'size_dimensions' end, case when x.typeface::text is distinct from ($nt$Garamond$nt$)::text then 'typeface' end) = '' from public.sub_editions x where x.id = 7275) is true
union all
select now(), 'd', 'E3348', 102, 'CONTROLE S7275: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'binding_type', 'slipcase', 'size_dimensions', 'typeface']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'binding_type', 'slipcase', 'size_dimensions', 'typeface']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7275), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'binding_type', 'slipcase', 'size_dimensions', 'typeface']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'binding_type', 'slipcase', 'size_dimensions', 'typeface']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7275) is true
union all
select now(), 'd', 'E3348', 101, 'CONTROLE S7276: edition_id, sequence_number zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (select id from fd_nieuw where sleutel = 'E3348-2016')::text then 'edition_id' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end), ''), 'ok') from public.sub_editions x where x.id = 7276), (select concat_ws(', ', case when x.edition_id::text is distinct from (select id from fd_nieuw where sleutel = 'E3348-2016')::text then 'edition_id' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end) = '' from public.sub_editions x where x.id = 7276) is true
union all
select now(), 'd', 'E3348', 102, 'CONTROLE S7276: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['edition_id', 'sequence_number']::text[]) = (to_jsonb(b.r) - array['edition_id', 'sequence_number']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7276), (select (to_jsonb(x) - array['edition_id', 'sequence_number']::text[]) = (to_jsonb(b.r) - array['edition_id', 'sequence_number']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7276) is true
union all
select now(), 'd', 'E3267', 103, 'CONTROLE nieuwe editie E3267-2014: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.title::text is distinct from ($nt$The Holy Land, Egypt and Nubia$nt$)::text then 'title' end, case when x.publisher_id::text is distinct from (2)::text then 'publisher_id' end, case when x.series_id::text is distinct from null::text then 'series_id' end, case when x.language::text is distinct from ($nt$English$nt$)::text then 'language' end, case when x.publication_year::text is distinct from (2014)::text then 'publication_year' end, case when x.catalogue_number::text is distinct from null::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from null::text then 'sequence_number' end, case when x.isbn::text is distinct from null::text then 'isbn' end, case when x.folio_number::text is distinct from null::text then 'folio_number' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end, case when x.size_dimensions::text is distinct from ($nt$377 × 277 × 34–36 mm$nt$)::text then 'size_dimensions' end, case when x.pages_description::text is distinct from ($nt$2 vols: [i–vi], [1] 2–284 [285–290]; [i–vi], [1] 2–258 [259–266]$nt$)::text then 'pages_description' end, case when x.binding_type::text is distinct from ($nt$Full canvas$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end, case when x.printer::text is distinct from ($nt$PiginiGroup$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$PiginiGroup$nt$)::text then 'binder' end, case when x.details::text is distinct from null::text then 'details' end, case when x.publisher_url::text is distinct from null::text then 'publisher_url' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$First printing reissued [i.e. second impression]: 2014. Now measuring 377 × 277 × 34–36 mm with pagination [i–vi], [1] 2–284 [285–290] for the first volume and [i–vi], [1] 2–258 [259–266] for the second. Printed and bound by PiginiGroup. Red slip cases. Printed without limitation in a further reduced format (Folio 78, under catalogue number 1637).$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = (select id from fd_nieuw where sleutel = 'E3267-2014')), (select concat_ws(', ', case when x.title::text is distinct from ($nt$The Holy Land, Egypt and Nubia$nt$)::text then 'title' end, case when x.publisher_id::text is distinct from (2)::text then 'publisher_id' end, case when x.series_id::text is distinct from null::text then 'series_id' end, case when x.language::text is distinct from ($nt$English$nt$)::text then 'language' end, case when x.publication_year::text is distinct from (2014)::text then 'publication_year' end, case when x.catalogue_number::text is distinct from null::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from null::text then 'sequence_number' end, case when x.isbn::text is distinct from null::text then 'isbn' end, case when x.folio_number::text is distinct from null::text then 'folio_number' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end, case when x.size_dimensions::text is distinct from ($nt$377 × 277 × 34–36 mm$nt$)::text then 'size_dimensions' end, case when x.pages_description::text is distinct from ($nt$2 vols: [i–vi], [1] 2–284 [285–290]; [i–vi], [1] 2–258 [259–266]$nt$)::text then 'pages_description' end, case when x.binding_type::text is distinct from ($nt$Full canvas$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end, case when x.printer::text is distinct from ($nt$PiginiGroup$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$PiginiGroup$nt$)::text then 'binder' end, case when x.details::text is distinct from null::text then 'details' end, case when x.publisher_url::text is distinct from null::text then 'publisher_url' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$First printing reissued [i.e. second impression]: 2014. Now measuring 377 × 277 × 34–36 mm with pagination [i–vi], [1] 2–284 [285–290] for the first volume and [i–vi], [1] 2–258 [259–266] for the second. Printed and bound by PiginiGroup. Red slip cases. Printed without limitation in a further reduced format (Folio 78, under catalogue number 1637).$nt$)::text then 'notes' end) = '' from public.editions x where x.id = (select id from fd_nieuw where sleutel = 'E3267-2014')) is true
union all
select now(), 'd', 'E3348', 103, 'CONTROLE nieuwe editie E3348-2016: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.title::text is distinct from ($nt$Candide or Optimism$nt$)::text then 'title' end, case when x.publisher_id::text is distinct from (2)::text then 'publisher_id' end, case when x.series_id::text is distinct from null::text then 'series_id' end, case when x.language::text is distinct from ($nt$English$nt$)::text then 'language' end, case when x.publication_year::text is distinct from (2016)::text then 'publication_year' end, case when x.catalogue_number::text is distinct from null::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from null::text then 'sequence_number' end, case when x.isbn::text is distinct from null::text then 'isbn' end, case when x.folio_number::text is distinct from null::text then 'folio_number' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end, case when x.size_dimensions::text is distinct from ($nt$253 × 190 × 22 mm$nt$)::text then 'size_dimensions' end, case when x.pages_description::text is distinct from null::text then 'pages_description' end, case when x.binding_type::text is distinct from ($nt$Full cloth$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end, case when x.printer::text is distinct from ($nt$Memminger MedienCentrum$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.details::text is distinct from null::text then 'details' end, case when x.publisher_url::text is distinct from null::text then 'publisher_url' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$First printing reissued [second impression]: 2016, printed without limitation in a reduced format with a new binding: full grey cloth blocked in silver, blue and black; black endleaves; grey slip case (Folio 78, under catalogue number 1718). u/wcarter dates this reissue to 2015.$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = (select id from fd_nieuw where sleutel = 'E3348-2016')), (select concat_ws(', ', case when x.title::text is distinct from ($nt$Candide or Optimism$nt$)::text then 'title' end, case when x.publisher_id::text is distinct from (2)::text then 'publisher_id' end, case when x.series_id::text is distinct from null::text then 'series_id' end, case when x.language::text is distinct from ($nt$English$nt$)::text then 'language' end, case when x.publication_year::text is distinct from (2016)::text then 'publication_year' end, case when x.catalogue_number::text is distinct from null::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from null::text then 'sequence_number' end, case when x.isbn::text is distinct from null::text then 'isbn' end, case when x.folio_number::text is distinct from null::text then 'folio_number' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end, case when x.size_dimensions::text is distinct from ($nt$253 × 190 × 22 mm$nt$)::text then 'size_dimensions' end, case when x.pages_description::text is distinct from null::text then 'pages_description' end, case when x.binding_type::text is distinct from ($nt$Full cloth$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end, case when x.printer::text is distinct from ($nt$Memminger MedienCentrum$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.details::text is distinct from null::text then 'details' end, case when x.publisher_url::text is distinct from null::text then 'publisher_url' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$First printing reissued [second impression]: 2016, printed without limitation in a reduced format with a new binding: full grey cloth blocked in silver, blue and black; black endleaves; grey slip case (Folio 78, under catalogue number 1718). u/wcarter dates this reissue to 2015.$nt$)::text then 'notes' end) = '' from public.editions x where x.id = (select id from fd_nieuw where sleutel = 'E3348-2016')) is true
union all
select now(), 'd', 'E3267', 103, 'CONTROLE nieuwe subeditie E3267-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3267)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1637.3$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3267-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3267)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1637.3$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3267-lettered')) is true
union all
select now(), 'd', 'E3348', 103, 'CONTROLE nieuwe subeditie E3348-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3348)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1718.3$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3348-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3348)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1718.3$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3348-lettered')) is true
union all
select now(), 'd', 'E3267', 104, 'CONTROLE nieuwe editie E3267-2014: werken en bijdragers', '1 / 2', (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014')) || ' / ' || (select count(*) from public.edition_contributors where edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014')), (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014') and work_id in (1876)) = 1
       and (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014')) = 1
       and (select count(*) from public.edition_contributors where edition_id = (select id from fd_nieuw where sleutel = 'E3267-2014')) = 2
union all
select now(), 'd', 'E3348', 104, 'CONTROLE nieuwe editie E3348-2016: werken en bijdragers', '1 / 3', (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016')) || ' / ' || (select count(*) from public.edition_contributors where edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016')), (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016') and work_id in (1978)) = 1
       and (select count(*) from public.work_editions where edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016')) = 1
       and (select count(*) from public.edition_contributors where edition_id = (select id from fd_nieuw where sleutel = 'E3348-2016')) = 3
union all
select now(), 'd', 'E3267', 106, 'CONTROLE foto''s: 14 van E3267 op S7185, geen meer op E3267 (op S7185 / op E3267 / hoofd op S7185)', '14 op E3267', (select count(*) from public.photos where sub_edition_id = 7185 and id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626)) || ' / ' || (select count(*) from public.photos where edition_id = 3267) || ' / ' || (select count(*) from public.photos where sub_edition_id = 7185 and is_main), (select count(*) from public.photos where sub_edition_id = 7185 and edition_id is null and id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626)) = 14
       and (select count(*) from public.photos where edition_id = 3267) = 0
       and (select count(*) from public.photos where sub_edition_id = 7185 and is_main) = 1
union all
select now(), 'd', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 2 - 0 from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', t.edities::text, (select count(*) from public.editions)::text, (select count(*) from public.editions) = t.edities + 2 - 0 from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 902, 'CONTROLE foto''s in de hele database', t.fotos::text, (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 903, 'CONTROLE foto''s zonder eigenaar (hele database)', null, (select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text, not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null);

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd' and not ok;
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
                    || coalesce(E'\n    na: ' || na, ''), E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 02):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'd' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'd')
-- order by groep, nr;
