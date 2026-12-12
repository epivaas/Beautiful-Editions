-- =====================================================================================================
-- Datacorrectie The Folio Society, B3 (patroon B, ronde 3), portie 01 van 02: E2889 Don Quixote en FS-004 Moby-Dick.
-- Gegenereerd door scripts/genereer-folio-b3.mjs uit de momentopname folio-b3-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, B3.
-- Vooraf nodig: datacorrectie-schema-folio.sql (edition_redirects) en de code met de doorverwijzing live (al zo sinds ronde 1).
--
-- E2889: S5593 (1259.0, de vierde printing van E2506) wordt de Limited Edition 1250 met de velden en de 26 foto's van
-- E2889; E2889 verdwijnt, /edition/2889 verwijst door naar E2506. FS-004: E3179 wordt een container (vlag false, oplage
-- leeg); S7051 krijgt de naam "Numbered Edition" en notes; S7052 krijgt jaar 2017, printer, binder, notes en
-- publisher_url van E3763 en haar 14 foto's; E3763 verdwijnt, /edition/3763 verwijst door naar E3179.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/2506 (drie printings en de Limited Edition 1250 met 26 foto's), /edition/3179 (Numbered 1750 en de printing van 2017 met 14 foto's); /edition/2889 en /edition/3763 sturen door.
--   Terugzetten: datacorrectie-folio-b3-01-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   FS-004: E3179 is_limited_edition true → false; limited_edition_count 1750 → leeg
--   E2889: S5593 is_limited_edition false → true; limited_state_id leeg → 8; name leeg → Limited Edition; limited_edition_count leeg → 1250; impression_label Fourth printing: 2005, issued with a commentary, item 1259. → Limited to 1250 copies; publication_year leeg → 2005; clamshell false → true; size_dimensions leeg → 263 × 167 × 55 mm.; binding_type leeg → Full morocco; typeface leeg → Ehrhardt with Caslon for display (pamphlet); pages_description leeg → [1] As item 817. [2] Pp. [1–4] 5–15 [16].; printer leeg → Memminger MedienCentrum; binder leeg → Real Lachenmaier; notes leeg → [1] The History and Adventures of the Renowned Don Quixot…
--   FS-004: S7051 name leeg → Numbered Edition; notes leeg → Two volumes in a black clamshell box: [1] the text, 240 ×…
--   FS-004: S7052 publication_year leeg → 2017; printer leeg → C & C Offset; binder leeg → C & C Offset; notes leeg → Moby-Dick, or the whale, Herman Melville, illustrations b…; publisher_url leeg → https://www.foliosociety.com/usa/moby-dick
--   E2889: 26 foto's E2889 → S5593
--   FS-004: 14 foto's E3763 → S7052
--   E2889: E2889 (1259.0) weg, doorverwijzing naar E2506
--   FS-004: E3763 (2132) weg, doorverwijzing naar E3179
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_b3_log (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists public.datacorrectie_fs_b3_backup_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_b3_backup_subs as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_b3_backup_photos as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
create table if not exists public.datacorrectie_fs_b3_backup_work_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, w as r from public.work_editions w with no data;
create table if not exists public.datacorrectie_fs_b3_backup_edition_contributors as
  select now() as backup_at, ''::text as portie, ''::text as groep, ec as r from public.edition_contributors ec with no data;
alter table public.datacorrectie_fs_b3_backup_work_editions enable row level security;
alter table public.datacorrectie_fs_b3_backup_edition_contributors enable row level security;
alter table public.datacorrectie_fs_b3_log enable row level security;
alter table public.datacorrectie_fs_b3_backup_editions enable row level security;
alter table public.datacorrectie_fs_b3_backup_subs enable row level security;
alter table public.datacorrectie_fs_b3_backup_photos enable row level security;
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
  if exists (select 1 from public.datacorrectie_fs_b3_log where portie = '01') then
    raise exception 'Portie 01 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3179) then
    fouten := fouten || E'\n' || 'FS-004: E3179 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3179) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'FS-004: E3179 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3179) is distinct from ($nt$1551$nt$)::text then
      fouten := fouten || E'\n' || 'FS-004: E3179 catalogue_number: verwacht 1551, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3179) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-004: E3179 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3179) is distinct from (1750)::text then
      fouten := fouten || E'\n' || 'FS-004: E3179 limited_edition_count: verwacht 1750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 5593) then
    fouten := fouten || E'\n' || 'E2889: S5593 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 5593) is distinct from (2506)::text then
      fouten := fouten || E'\n' || 'E2889: S5593 edition_id: verwacht 2506, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$1259.0$nt$)::text then
      fouten := fouten || E'\n' || 'E2889: S5593 catalogue_number: verwacht 1259.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 5593) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2889: S5593 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Fourth printing: 2005, issued with a commentary, item 1259.$nt$)::text then
      fouten := fouten || E'\n' || 'E2889: S5593 impression_label: verwacht Fourth printing: 2005, issued with a commentary, item 1259., nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 publication_year: verwacht leeg, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 5593) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2889: S5593 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 pages_description: verwacht leeg, nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 printer: verwacht leeg, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 binder: verwacht leeg, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 5593) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2889: S5593 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7051) then
    fouten := fouten || E'\n' || 'FS-004: S7051 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7051) is distinct from (3179)::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 edition_id: verwacht 3179, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7051) is distinct from ($nt$1551.1$nt$)::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 catalogue_number: verwacht 1551.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7051) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7051) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7051) is distinct from (1750)::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 limited_edition_count: verwacht 1750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7051) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7051) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7051 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7052) then
    fouten := fouten || E'\n' || 'FS-004: S7052 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7052) is distinct from (3179)::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 edition_id: verwacht 3179, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7052) is distinct from ($nt$2132.0$nt$)::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 catalogue_number: verwacht 2132.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7052) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 7052) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 publication_year: verwacht leeg, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 7052) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 printer: verwacht leeg, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 7052) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 binder: verwacht leeg, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7052) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.publisher_url::text from public.sub_editions x where x.id = 7052) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-004: S7052 publisher_url: verwacht leeg, nu ' || coalesce(left((select x.publisher_url::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 2889) then
    fouten := fouten || E'\n' || 'E2889: E2889 (gaat weg) bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 2889) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E2889: E2889 (gaat weg) publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 2889), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 2889) is distinct from ($nt$1259.0$nt$)::text then
      fouten := fouten || E'\n' || 'E2889: E2889 (gaat weg) catalogue_number: verwacht 1259.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 2889), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 2889) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2889: E2889 (gaat weg) is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 2889), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.editions x where x.id = 2889) is distinct from (2005)::text then
      fouten := fouten || E'\n' || 'E2889: E2889 (gaat weg) publication_year: verwacht 2005, nu ' || coalesce(left((select x.publication_year::text from public.editions x where x.id = 2889), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3763) then
    fouten := fouten || E'\n' || 'FS-004: E3763 (gaat weg) bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3763) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'FS-004: E3763 (gaat weg) publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3763), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3763) is distinct from ($nt$2132$nt$)::text then
      fouten := fouten || E'\n' || 'FS-004: E3763 (gaat weg) catalogue_number: verwacht 2132, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3763), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3763) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'FS-004: E3763 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3763), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.editions x where x.id = 3763) is distinct from (2017)::text then
      fouten := fouten || E'\n' || 'FS-004: E3763 (gaat weg) publication_year: verwacht 2017, nu ' || coalesce(left((select x.publication_year::text from public.editions x where x.id = 3763), 60), 'leeg');
    end if;
  end if;
  if (select count(*) from public.photos where edition_id = 2889 and sub_edition_id is null) <> 26
     or exists (select 1 from public.photos where edition_id = 2889 and sub_edition_id is null and id not in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412)) then
    fouten := fouten || E'\n' || 'E2889: E2889 heeft niet precies de 26 foto''s van de momentopname';
  end if;
  if exists (select 1 from public.photos where edition_id = 2889 and sub_edition_id is not null) then
    fouten := fouten || E'\n' || 'E2889: E2889 heeft foto''s die aan een editie én een subeditie hangen';
  end if;
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = 5593) <> 0 then
    fouten := fouten || E'\n' || 'E2889: S5593 heeft niet 0 hoofdfoto''s zoals in de momentopname';
  end if;
  if (select count(*) from public.photos where edition_id = 3763 and sub_edition_id is null) <> 14
     or exists (select 1 from public.photos where edition_id = 3763 and sub_edition_id is null and id not in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649)) then
    fouten := fouten || E'\n' || 'FS-004: E3763 heeft niet precies de 14 foto''s van de momentopname';
  end if;
  if exists (select 1 from public.photos where edition_id = 3763 and sub_edition_id is not null) then
    fouten := fouten || E'\n' || 'FS-004: E3763 heeft foto''s die aan een editie én een subeditie hangen';
  end if;
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = 7052) <> 0 then
    fouten := fouten || E'\n' || 'FS-004: S7052 heeft niet 0 hoofdfoto''s zoals in de momentopname';
  end if;


  if (select name from public.limited_states where id = 8) is distinct from 'Limited' then
    fouten := fouten || E'\n' || 'limited_states 8 is niet "Limited"';
  end if;


  if to_regclass('public.edition_redirects') is null then
    fouten := fouten || E'\n' || 'tabel edition_redirects bestaat niet (eerst datacorrectie-schema-folio.sql)';
  else
    if exists (select 1 from public.edition_redirects where old_edition_id = 2889 or new_edition_id = 2889) then
      fouten := fouten || E'\n' || 'E2889: er is al een doorverwijzing van of naar E2889';
    end if;
    if not exists (select 1 from public.editions where id = 2506) then
      fouten := fouten || E'\n' || 'E2889: doel E2506 bestaat niet';
    end if;
    if exists (select 1 from public.sub_editions where edition_id = 2889 and id not in (0)) then
      fouten := fouten || E'\n' || 'E2889: E2889 heeft een subeditie die deze portie niet verhuist of weghaalt';
    end if;
    if exists (select 1 from public.photos where edition_id = 2889 and id not in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412, 0)) then
      fouten := fouten || E'\n' || 'E2889: E2889 heeft een foto die deze portie niet verhuist';
    end if;
    if (select count(*) from public.work_editions where edition_id = 2889) <> 1
       or (select count(*) from public.work_editions where edition_id = 2889 and work_id in (1, 0)) <> 1 then
      fouten := fouten || E'\n' || 'E2889: de werken van E2889 zijn niet meer 1';
    end if;
    if (select count(*) from public.edition_contributors where edition_id = 2889) <> 2
       or not exists (select 1 from public.edition_contributors where edition_id = 2889 and contributor_id = 1069 and role::text = 'Introduction')
       or not exists (select 1 from public.edition_contributors where edition_id = 2889 and contributor_id = 1404 and role::text = 'Translator') then
      fouten := fouten || E'\n' || 'E2889: de bijdragers van E2889 zijn niet meer die van de momentopname';
    end if;
    if exists (select 1 from public.edition_redirects where old_edition_id = 3763 or new_edition_id = 3763) then
      fouten := fouten || E'\n' || 'FS-004: er is al een doorverwijzing van of naar E3763';
    end if;
    if not exists (select 1 from public.editions where id = 3179) then
      fouten := fouten || E'\n' || 'FS-004: doel E3179 bestaat niet';
    end if;
    if exists (select 1 from public.sub_editions where edition_id = 3763 and id not in (0)) then
      fouten := fouten || E'\n' || 'FS-004: E3763 heeft een subeditie die deze portie niet verhuist of weghaalt';
    end if;
    if exists (select 1 from public.photos where edition_id = 3763 and id not in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649, 0)) then
      fouten := fouten || E'\n' || 'FS-004: E3763 heeft een foto die deze portie niet verhuist';
    end if;
    if (select count(*) from public.work_editions where edition_id = 3763) <> 1
       or (select count(*) from public.work_editions where edition_id = 3763 and work_id in (517, 0)) <> 1 then
      fouten := fouten || E'\n' || 'FS-004: de werken van E3763 zijn niet meer 517';
    end if;
    if (select count(*) from public.edition_contributors where edition_id = 3763) <> 1
       or not exists (select 1 from public.edition_contributors where edition_id = 3763 and contributor_id = 1617 and role::text = 'Illustrator') then
      fouten := fouten || E'\n' || 'FS-004: de bijdragers van E3763 zijn niet meer die van de momentopname';
    end if;
  end if;
  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.editions'::regclass and ns.nspname = 'public'
      and cl.relname not in ('sub_editions', 'photos', 'work_editions', 'edition_contributors', 'edition_redirects')
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[2889, 3763];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een editie die weggaat'; end if;
  end loop;

  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_b3_backup_editions (backup_at, portie, groep, r)
select now(), '01', 'b3', e from public.editions e where e.id in (3179, 2889, 3763);
insert into public.datacorrectie_fs_b3_backup_subs (backup_at, portie, groep, r)
select now(), '01', 'b3', s from public.sub_editions s where s.id in (5593, 7051, 7052);
insert into public.datacorrectie_fs_b3_backup_photos (backup_at, portie, groep, r)
select now(), '01', 'b3', ph from public.photos ph where ph.id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412, 20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649);
insert into public.datacorrectie_fs_b3_backup_work_editions (backup_at, portie, groep, r)
select now(), '01', 'b3', w from public.work_editions w where w.edition_id in (2889, 3763);
insert into public.datacorrectie_fs_b3_backup_edition_contributors (backup_at, portie, groep, r)
select now(), '01', 'b3', ec from public.edition_contributors ec where ec.edition_id in (2889, 3763);
insert into public.datacorrectie_fs_b3_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '01', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3179;   -- FS-004

update public.sub_editions set is_limited_edition = true,
    limited_state_id = 8,
    name = $nt$Limited Edition$nt$,
    limited_edition_count = 1250,
    impression_label = $nt$Limited to 1250 copies$nt$,
    publication_year = 2005,
    clamshell = true,
    size_dimensions = $nt$263 × 167 × 55 mm.$nt$,
    binding_type = $nt$Full morocco$nt$,
    typeface = $nt$Ehrhardt with Caslon for display (pamphlet)$nt$,
    pages_description = $nt$[1] As item 817. [2] Pp. [1–4] 5–15 [16].$nt$,
    printer = $nt$Memminger MedienCentrum$nt$,
    binder = $nt$Real Lachenmaier$nt$,
    notes = $nt$[1] The History and Adventures of the Renowned Don Quixote... Fourth printing. As catalogue number 817, but measuring 263 × 167 × 55 mm. Printed by Memminger MedienCentrum. Bound by Real Lachenmaier in full orange-brown morocco with a design in black, red and gold by Quentin Blake; dark red endleaves. An additional leaf bearing a colophon has been tipped in before the frontispiece. It reads in part 'This edition... has been published... to mark the 400th anniversary of Cervantes's masterpiece. It is limited to 1250 copies...' [2] Reading Don Quixote, comprising 'the windmills of his mind' – an essay by Miranda France, and a selection of comments by other writers... Sewn into red card wrappers, cover-label.$nt$ || chr(10) || $nt$u/wcarter: there is a six-page introduction by Robin Chapman and a 16-page 'Life of Cervantes' (by Tobias Smollett) preceding the text. The set is housed in a deep red Solander box (28 x 19.1 x 7.7 cm); the book's page tops are gilt, with dark red endleaves and a black ribbon page marker.$nt$
where id = 5593;   -- E2889

update public.sub_editions set name = $nt$Numbered Edition$nt$,
    notes = $nt$Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; [2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310].$nt$
where id = 7051;   -- FS-004

update public.sub_editions set publication_year = 2017,
    printer = $nt$C & C Offset$nt$,
    binder = $nt$C & C Offset$nt$,
    notes = $nt$Moby-Dick, or the whale, Herman Melville, illustrations by Rockwell Kent. As catalogue number 1551 but with a new binding and without limitation. Printed and bound by C & C Offset in full dark gold buckram blocked in black and white with a new design; black endleaves decorated with gold strands. Black cloth slip case blocked in dark gold. u/wcarter: the 2009 limited edition was reproduced as a fine edition in 2017. The LibraryThing wiki describes it as grey metallic buckram blocked in white and black, black cloth slip case blocked in silver, 768 pp., 9½" × 6¾" (Folio 78: dark gold buckram, slip case blocked in dark gold).$nt$,
    publisher_url = $nt$https://www.foliosociety.com/usa/moby-dick$nt$
where id = 7052;   -- FS-004

-- E2889: de 26 eigen foto's van E2889 naar S5593; is_main blijft alleen als S5593 er nog geen heeft
update public.photos ph
set sub_edition_id = 5593,
    edition_id = null,
    is_main = case when 0 > 0 then false else ph.is_main end
where ph.edition_id = 2889 and sub_edition_id is null and ph.id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412);

-- FS-004: de 14 eigen foto's van E3763 naar S7052; is_main blijft alleen als S7052 er nog geen heeft
update public.photos ph
set sub_edition_id = 7052,
    edition_id = null,
    is_main = case when 0 > 0 then false else ph.is_main end
where ph.edition_id = 3763 and sub_edition_id is null and ph.id in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649);

-- edities die weggaan (als laatste: hun subedities en foto's zijn verhuisd)
-- E2889: E2889 verdwijnt (patroon B), /edition/2889 verwijst door naar E2506
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
values (2889, 2506, '1259.0', 'Folio patroon B ronde 3: E2889');
delete from public.edition_contributors where edition_id = 2889;
delete from public.work_editions where edition_id = 2889;
delete from public.editions where id = 2889;

-- FS-004: E3763 verdwijnt (patroon B), /edition/3763 verwijst door naar E3179
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
values (3763, 3179, '2132', 'Folio patroon B ronde 3: FS-004');
delete from public.edition_contributors where edition_id = 3763;
delete from public.work_editions where edition_id = 3763;
delete from public.editions where id = 3763;

insert into public.datacorrectie_fs_b3_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '01', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'b3', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'b3', 'FS-004', 101, 'CONTROLE E3179: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3179), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3179) is true
union all
select now(), 'b3', 'FS-004', 102, 'CONTROLE E3179: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3179), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3179) is true
union all
select now(), 'b3', 'E2889', 101, 'CONTROLE S5593: is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, publication_year, clamshell, size_dimensions, binding_type, typeface, pages_description, printer, binder, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1250)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1250 copies$nt$)::text then 'impression_label' end, case when x.publication_year::text is distinct from (2005)::text then 'publication_year' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.size_dimensions::text is distinct from ($nt$263 × 167 × 55 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Full morocco$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Ehrhardt with Caslon for display (pamphlet)$nt$)::text then 'typeface' end, case when x.pages_description::text is distinct from ($nt$[1] As item 817. [2] Pp. [1–4] 5–15 [16].$nt$)::text then 'pages_description' end, case when x.printer::text is distinct from ($nt$Memminger MedienCentrum$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$[1] The History and Adventures of the Renowned Don Quixote... Fourth printing. As catalogue number 817, but measuring 263 × 167 × 55 mm. Printed by Memminger MedienCentrum. Bound by Real Lachenmaier in full orange-brown morocco with a design in black, red and gold by Quentin Blake; dark red endleaves. An additional leaf bearing a colophon has been tipped in before the frontispiece. It reads in part 'This edition... has been published... to mark the 400th anniversary of Cervantes's masterpiece. It is limited to 1250 copies...' [2] Reading Don Quixote, comprising 'the windmills of his mind' – an essay by Miranda France, and a selection of comments by other writers... Sewn into red card wrappers, cover-label.$nt$ || chr(10) || $nt$u/wcarter: there is a six-page introduction by Robin Chapman and a 16-page 'Life of Cervantes' (by Tobias Smollett) preceding the text. The set is housed in a deep red Solander box (28 x 19.1 x 7.7 cm); the book's page tops are gilt, with dark red endleaves and a black ribbon page marker.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 5593), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1250)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1250 copies$nt$)::text then 'impression_label' end, case when x.publication_year::text is distinct from (2005)::text then 'publication_year' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.size_dimensions::text is distinct from ($nt$263 × 167 × 55 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Full morocco$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Ehrhardt with Caslon for display (pamphlet)$nt$)::text then 'typeface' end, case when x.pages_description::text is distinct from ($nt$[1] As item 817. [2] Pp. [1–4] 5–15 [16].$nt$)::text then 'pages_description' end, case when x.printer::text is distinct from ($nt$Memminger MedienCentrum$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$[1] The History and Adventures of the Renowned Don Quixote... Fourth printing. As catalogue number 817, but measuring 263 × 167 × 55 mm. Printed by Memminger MedienCentrum. Bound by Real Lachenmaier in full orange-brown morocco with a design in black, red and gold by Quentin Blake; dark red endleaves. An additional leaf bearing a colophon has been tipped in before the frontispiece. It reads in part 'This edition... has been published... to mark the 400th anniversary of Cervantes's masterpiece. It is limited to 1250 copies...' [2] Reading Don Quixote, comprising 'the windmills of his mind' – an essay by Miranda France, and a selection of comments by other writers... Sewn into red card wrappers, cover-label.$nt$ || chr(10) || $nt$u/wcarter: there is a six-page introduction by Robin Chapman and a 16-page 'Life of Cervantes' (by Tobias Smollett) preceding the text. The set is housed in a deep red Solander box (28 x 19.1 x 7.7 cm); the book's page tops are gilt, with dark red endleaves and a black ribbon page marker.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 5593) is true
union all
select now(), 'b3', 'E2889', 102, 'CONTROLE S5593: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'publication_year', 'clamshell', 'size_dimensions', 'binding_type', 'typeface', 'pages_description', 'printer', 'binder', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'publication_year', 'clamshell', 'size_dimensions', 'binding_type', 'typeface', 'pages_description', 'printer', 'binder', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 5593), (select (to_jsonb(x) - array['is_limited_edition', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'publication_year', 'clamshell', 'size_dimensions', 'binding_type', 'typeface', 'pages_description', 'printer', 'binder', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'publication_year', 'clamshell', 'size_dimensions', 'binding_type', 'typeface', 'pages_description', 'printer', 'binder', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 5593) is true
union all
select now(), 'b3', 'FS-004', 101, 'CONTROLE S7051: name, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.notes::text is distinct from ($nt$Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; [2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310].$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7051), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.notes::text is distinct from ($nt$Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; [2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310].$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7051) is true
union all
select now(), 'b3', 'FS-004', 102, 'CONTROLE S7051: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7051), (select (to_jsonb(x) - array['name', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7051) is true
union all
select now(), 'b3', 'FS-004', 101, 'CONTROLE S7052: publication_year, printer, binder, notes, publisher_url zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.publication_year::text is distinct from (2017)::text then 'publication_year' end, case when x.printer::text is distinct from ($nt$C & C Offset$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$C & C Offset$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$Moby-Dick, or the whale, Herman Melville, illustrations by Rockwell Kent. As catalogue number 1551 but with a new binding and without limitation. Printed and bound by C & C Offset in full dark gold buckram blocked in black and white with a new design; black endleaves decorated with gold strands. Black cloth slip case blocked in dark gold. u/wcarter: the 2009 limited edition was reproduced as a fine edition in 2017. The LibraryThing wiki describes it as grey metallic buckram blocked in white and black, black cloth slip case blocked in silver, 768 pp., 9½" × 6¾" (Folio 78: dark gold buckram, slip case blocked in dark gold).$nt$)::text then 'notes' end, case when x.publisher_url::text is distinct from ($nt$https://www.foliosociety.com/usa/moby-dick$nt$)::text then 'publisher_url' end), ''), 'ok') from public.sub_editions x where x.id = 7052), (select concat_ws(', ', case when x.publication_year::text is distinct from (2017)::text then 'publication_year' end, case when x.printer::text is distinct from ($nt$C & C Offset$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$C & C Offset$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$Moby-Dick, or the whale, Herman Melville, illustrations by Rockwell Kent. As catalogue number 1551 but with a new binding and without limitation. Printed and bound by C & C Offset in full dark gold buckram blocked in black and white with a new design; black endleaves decorated with gold strands. Black cloth slip case blocked in dark gold. u/wcarter: the 2009 limited edition was reproduced as a fine edition in 2017. The LibraryThing wiki describes it as grey metallic buckram blocked in white and black, black cloth slip case blocked in silver, 768 pp., 9½" × 6¾" (Folio 78: dark gold buckram, slip case blocked in dark gold).$nt$)::text then 'notes' end, case when x.publisher_url::text is distinct from ($nt$https://www.foliosociety.com/usa/moby-dick$nt$)::text then 'publisher_url' end) = '' from public.sub_editions x where x.id = 7052) is true
union all
select now(), 'b3', 'FS-004', 102, 'CONTROLE S7052: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['publication_year', 'printer', 'binder', 'notes', 'publisher_url']::text[]) = (to_jsonb(b.r) - array['publication_year', 'printer', 'binder', 'notes', 'publisher_url']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7052), (select (to_jsonb(x) - array['publication_year', 'printer', 'binder', 'notes', 'publisher_url']::text[]) = (to_jsonb(b.r) - array['publication_year', 'printer', 'binder', 'notes', 'publisher_url']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7052) is true
union all
select now(), 'b3', 'E2889', 106, 'CONTROLE foto''s: 26 van E2889 op S5593, geen meer op E2889 (op S5593 / op E2889 / hoofd op S5593)', '26 op E2889', (select count(*) from public.photos where sub_edition_id = 5593 and id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412)) || ' / ' || (select count(*) from public.photos where edition_id = 2889) || ' / ' || (select count(*) from public.photos where sub_edition_id = 5593 and is_main), (select count(*) from public.photos where sub_edition_id = 5593 and edition_id is null and id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412)) = 26
       and (select count(*) from public.photos where edition_id = 2889) = 0
       and (select count(*) from public.photos where sub_edition_id = 5593 and is_main) = 1
union all
select now(), 'b3', 'FS-004', 106, 'CONTROLE foto''s: 14 van E3763 op S7052, geen meer op E3763 (op S7052 / op E3763 / hoofd op S7052)', '14 op E3763', (select count(*) from public.photos where sub_edition_id = 7052 and id in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649)) || ' / ' || (select count(*) from public.photos where edition_id = 3763) || ' / ' || (select count(*) from public.photos where sub_edition_id = 7052 and is_main), (select count(*) from public.photos where sub_edition_id = 7052 and edition_id is null and id in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649)) = 14
       and (select count(*) from public.photos where edition_id = 3763) = 0
       and (select count(*) from public.photos where sub_edition_id = 7052 and is_main) = 1
union all
select now(), 'b3', 'E2889', 107, 'CONTROLE E2889 weg met werken en bijdragers; doorverwijzing naar E2506, oud nummer 1259.0', 'bestond', case when exists (select 1 from public.editions where id = 2889) then 'BESTAAT NOG' else 'weg' end || ' / werken ' ||
       (select count(*) from public.work_editions where edition_id = 2889) || ' / bijdragers ' ||
       (select count(*) from public.edition_contributors where edition_id = 2889) || ' / doorverwijzing ' ||
       (select count(*) from public.edition_redirects where old_edition_id = 2889 and new_edition_id = 2506
          and old_catalogue_number = '1259.0' and reason = 'Folio patroon B ronde 3: E2889'), not exists (select 1 from public.editions where id = 2889)
       and not exists (select 1 from public.work_editions where edition_id = 2889)
       and not exists (select 1 from public.edition_contributors where edition_id = 2889)
       and (select count(*) from public.edition_redirects where old_edition_id = 2889 and new_edition_id = 2506
              and old_catalogue_number = '1259.0' and reason = 'Folio patroon B ronde 3: E2889') = 1
union all
select now(), 'b3', 'FS-004', 107, 'CONTROLE E3763 weg met werken en bijdragers; doorverwijzing naar E3179, oud nummer 2132', 'bestond', case when exists (select 1 from public.editions where id = 3763) then 'BESTAAT NOG' else 'weg' end || ' / werken ' ||
       (select count(*) from public.work_editions where edition_id = 3763) || ' / bijdragers ' ||
       (select count(*) from public.edition_contributors where edition_id = 3763) || ' / doorverwijzing ' ||
       (select count(*) from public.edition_redirects where old_edition_id = 3763 and new_edition_id = 3179
          and old_catalogue_number = '2132' and reason = 'Folio patroon B ronde 3: FS-004'), not exists (select 1 from public.editions where id = 3763)
       and not exists (select 1 from public.work_editions where edition_id = 3763)
       and not exists (select 1 from public.edition_contributors where edition_id = 3763)
       and (select count(*) from public.edition_redirects where old_edition_id = 3763 and new_edition_id = 3179
              and old_catalogue_number = '2132' and reason = 'Folio patroon B ronde 3: FS-004') = 1
union all
select now(), 'b3', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 0 - 0 from fd_totaal_voor t
union all
select now(), 'b3', 'ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', t.edities::text, (select count(*) from public.editions)::text, (select count(*) from public.editions) = t.edities + 0 - 2 from fd_totaal_voor t
union all
select now(), 'b3', 'ALLE', 902, 'CONTROLE foto''s in de hele database', t.fotos::text, (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos from fd_totaal_voor t
union all
select now(), 'b3', 'ALLE', 903, 'CONTROLE foto''s zonder eigenaar (hele database)', null, (select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text, not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null);

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'b3' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'b3';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 01):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'b3' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'b3')
-- order by groep, nr;
