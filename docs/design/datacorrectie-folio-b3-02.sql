-- =====================================================================================================
-- Datacorrectie The Folio Society, B3 (patroon B, ronde 3), portie 02 van 02: FS-003 The Bible en E3085 Twelfth Night.
-- Gegenereerd door scripts/genereer-folio-b3.mjs uit de momentopname folio-b3-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, B3, en
-- folio-apart-beoordelen.md, FS-003.
-- Vooraf nodig: datacorrectie-schema-folio.sql (edition_redirects) en de code met de doorverwijzing live (al zo sinds ronde 1).
--
-- FS-003: S7242 (1696.0) verhuist van E3077 naar E3326 en wordt "Numbered Edition" 1000 met label en fysieke velden van
-- S7319 en de 15 foto's van S7319; S7319 wordt "Lettered Edition" (20) zonder fysieke velden; S7320 wordt Named
-- Edition "The Jubilee Bible" (2012) met binder, paginering en notes van E3423; E3326 wordt een container en krijgt Editor 1543 (Norton);
-- E3423 verdwijnt, /edition/3423 verwijst door naar E3326.
-- E3085: S6899 (1459.1) verhuist naar E3708 als Numbered 3750 (2008) met paginering, printer, binder en notes van E3085;
-- S6900 (begeleidingsdeel) en S7566 (dubbel van E3708) verdwijnen; nieuwe Lettered 1459.2 (25) en First printing 2077.1;
-- E3708 krijgt reeks 63 (Letterpress Shakespeare); E3085 verdwijnt, /edition/3085 verwijst door naar E3708.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3326 (Lettered, Numbered met 15 foto's, The Jubilee Bible), /edition/3077 (twee printings), /edition/3708 (Standard-kaart, Numbered, Lettered), /series/63; /edition/3423 en /edition/3085 sturen door.
--   Terugzetten: datacorrectie-folio-b3-02-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   FS-003: E3326 is_limited_edition true → false
--   E3085: E3708 series_id leeg → 63
--   FS-003: S7242 edition_id 3077 → 3326; limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label Limited edition, 2011: the same text repackaged as a 1,00… → 2011 limited edition: two volumes in full blue-grey goats…; slipcase false → true; size_dimensions leeg → 280 × 192 × 63–68 mm.; binding_type leeg → Full leather; typeface leeg → Swift
--   FS-003: S7319 name leeg → Lettered Edition; limited_edition_count leeg → 20; impression_label 2011 limited edition: two volumes in full blue-grey goats… → 20 lettered copies, not for sale; slipcase true → false; size_dimensions 280 × 192 × 63–68 mm. → leeg; binding_type Full leather → leeg; typeface Swift → leeg
--   FS-003: S7320 limited_state_id 8 → 10; name leeg → The Jubilee Bible; publication_year leeg → 2012; binder leeg → Shepherds Sangorski & Sutcliffe; pages_description leeg → 2 vols, continuous pagination (see notes); notes leeg → 1793 The Bible, with the Apocrypha, King James version. […
--   E3085: S6899 edition_id 3085 → 3708; limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; publication_year leeg → 2008; pages_description leeg → Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp.…; printer leeg → Offizin Haag-Drugulin; binder leeg → Real Lachenmaier; notes leeg → Dark green two-volume clamshell box, leather spine-label …
--   E3085: nieuwe subeditie 1459.2 Lettered Edition (25)
--   E3085: nieuwe subeditie 2077.1 leeg (-)
--   E3085: S6900 (1459.2) weg
--   E3085: S7566 (2077.0) weg
--   FS-003: 15 foto's S7319 → S7242
--   FS-003: bijdrager 1543 (Editor) erbij op E3326
--   FS-003: E3423 (1793) weg, doorverwijzing naar E3326
--   E3085: E3085 (1459.0) weg, doorverwijzing naar E3708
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
  if exists (select 1 from public.datacorrectie_fs_b3_log where portie = '02') then
    raise exception 'Portie 02 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3326) then
    fouten := fouten || E'\n' || 'FS-003: E3326 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3326) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'FS-003: E3326 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3326), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3326) is distinct from ($nt$1696$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: E3326 catalogue_number: verwacht 1696, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3326), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3326) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: E3326 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3326), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3326) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: E3326 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3326), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3708) then
    fouten := fouten || E'\n' || 'E3085: E3708 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3708) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3085: E3708 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3708), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3708) is distinct from ($nt$2077.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: E3708 catalogue_number: verwacht 2077.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3708), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3708) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3085: E3708 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3708), 60), 'leeg');
    end if;
    if (select x.series_id::text from public.editions x where x.id = 3708) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: E3708 series_id: verwacht leeg, nu ' || coalesce(left((select x.series_id::text from public.editions x where x.id = 3708), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7242) then
    fouten := fouten || E'\n' || 'FS-003: S7242 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7242) is distinct from (3077)::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 edition_id: verwacht 3077, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$1696.0$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 catalogue_number: verwacht 1696.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7242) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$Limited edition, 2011: the same text repackaged as a 1,000-copy numbered two-volume boxed leather edition, not a further printing of this single-volume edition.$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 impression_label: verwacht Limited edition, 2011: the same text repackaged as a 1,00…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7242) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7242) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7242 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7319) then
    fouten := fouten || E'\n' || 'FS-003: S7319 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7319) is distinct from (3326)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 edition_id: verwacht 3326, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$1696.1$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 catalogue_number: verwacht 1696.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7319) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7319) is distinct from (1)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 limited_state_id: verwacht 1, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7319) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7319) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$2011 limited edition: two volumes in full blue-grey goatskin leather blocked in gold with a design by Stephen Raw, gilded edges, in a two-volume wooden slip case covered in dark blue-grey buckram; limited to 1000 copies (+20 lettered copies not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 impression_label: verwacht 2011 limited edition: two volumes in full blue-grey goats…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7319) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$280 × 192 × 63–68 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 size_dimensions: verwacht 280 × 192 × 63–68 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$Full leather$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 binding_type: verwacht Full leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$Swift$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7319 typeface: verwacht Swift, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7320) then
    fouten := fouten || E'\n' || 'FS-003: S7320 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7320) is distinct from (3326)::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 edition_id: verwacht 3326, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7320) is distinct from ($nt$1793.0$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 catalogue_number: verwacht 1793.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7320) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7320) is distinct from (60)::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 limited_edition_count: verwacht 60, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7320) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7320) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 7320) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 publication_year: verwacht leeg, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 7320) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 binder: verwacht leeg, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 7320) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 pages_description: verwacht leeg, nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7320) is distinct from null::text then
      fouten := fouten || E'\n' || 'FS-003: S7320 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6899) then
    fouten := fouten || E'\n' || 'E3085: S6899 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6899) is distinct from (3085)::text then
      fouten := fouten || E'\n' || 'E3085: S6899 edition_id: verwacht 3085, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$1459.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: S6899 catalogue_number: verwacht 1459.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6899) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3085: S6899 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6899) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3085: S6899 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: S6899 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 publication_year: verwacht leeg, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 pages_description: verwacht leeg, nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 printer: verwacht leeg, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 binder: verwacht leeg, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6899) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3085: S6899 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6900) then
    fouten := fouten || E'\n' || 'E3085: S6900 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6900) is distinct from (3085)::text then
      fouten := fouten || E'\n' || 'E3085: S6900 (gaat weg) edition_id: verwacht 3085, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6900), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6900) is distinct from ($nt$1459.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: S6900 (gaat weg) catalogue_number: verwacht 1459.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6900), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6900) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3085: S6900 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6900), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7566) then
    fouten := fouten || E'\n' || 'E3085: S7566 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7566) is distinct from (3085)::text then
      fouten := fouten || E'\n' || 'E3085: S7566 (gaat weg) edition_id: verwacht 3085, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7566), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7566) is distinct from ($nt$2077.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: S7566 (gaat weg) catalogue_number: verwacht 2077.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7566), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7566) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3085: S7566 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7566), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3423) then
    fouten := fouten || E'\n' || 'FS-003: E3423 (gaat weg) bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3423) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'FS-003: E3423 (gaat weg) publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3423), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3423) is distinct from ($nt$1793$nt$)::text then
      fouten := fouten || E'\n' || 'FS-003: E3423 (gaat weg) catalogue_number: verwacht 1793, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3423), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3423) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'FS-003: E3423 (gaat weg) is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3423), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.editions x where x.id = 3423) is distinct from (2012)::text then
      fouten := fouten || E'\n' || 'FS-003: E3423 (gaat weg) publication_year: verwacht 2012, nu ' || coalesce(left((select x.publication_year::text from public.editions x where x.id = 3423), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3085) then
    fouten := fouten || E'\n' || 'E3085: E3085 (gaat weg) bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3085) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3085: E3085 (gaat weg) publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3085), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3085) is distinct from ($nt$1459.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3085: E3085 (gaat weg) catalogue_number: verwacht 1459.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3085), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3085) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3085: E3085 (gaat weg) is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3085), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.editions x where x.id = 3085) is distinct from (2008)::text then
      fouten := fouten || E'\n' || 'E3085: E3085 (gaat weg) publication_year: verwacht 2008, nu ' || coalesce(left((select x.publication_year::text from public.editions x where x.id = 3085), 60), 'leeg');
    end if;
  end if;
  if (select count(*) from public.photos where sub_edition_id = 7319) <> 15
     or exists (select 1 from public.photos where sub_edition_id = 7319 and id not in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554)) then
    fouten := fouten || E'\n' || 'FS-003: S7319 heeft niet precies de 15 foto''s van de momentopname';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7319 and edition_id is not null) then
    fouten := fouten || E'\n' || 'FS-003: S7319 heeft foto''s die aan een editie én een subeditie hangen';
  end if;
  select string_agg(id::text, ', ' order by id) into bezet from public.photos
  where id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554) and (coalesce(source, '') ilike '%lettered%' or coalesce(caption, '') ilike '%lettered%');
  if bezet is not null then
    fouten := fouten || E'\n' || 'FS-003: bron of bijschrift noemt "lettered" bij foto ' || bezet || ' (eerst beslissen of die foto meegaat)';
  end if;
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = 7242) <> 0 then
    fouten := fouten || E'\n' || 'FS-003: S7242 heeft niet 0 hoofdfoto''s zoals in de momentopname';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6900) then
    fouten := fouten || E'\n' || 'E3085: S6900 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7566) then
    fouten := fouten || E'\n' || 'E3085: S7566 (gaat weg) heeft foto''s';
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1459.2$nt$::text), '\.0$', '') and s.id not in (6900, 7566)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1459.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3085: nummer 1459.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$2077.1$nt$::text), '\.0$', '') and s.id not in (6900, 7566)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$2077.1$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3085: nummer 2077.1 is al in gebruik: ' || bezet;
  end if;
  if (select name from public.limited_states where id = 2) is distinct from 'Numbered' then
    fouten := fouten || E'\n' || 'limited_states 2 is niet "Numbered"';
  end if;
  if (select name from public.limited_states where id = 10) is distinct from 'Named Edition' then
    fouten := fouten || E'\n' || 'limited_states 10 is niet "Named Edition"';
  end if;
  if (select name from public.limited_states where id = 1) is distinct from 'Lettered' then
    fouten := fouten || E'\n' || 'limited_states 1 is niet "Lettered"';
  end if;

  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[6900, 7566];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een subeditie die weggaat'; end if;
  end loop;
  if to_regclass('public.edition_redirects') is null then
    fouten := fouten || E'\n' || 'tabel edition_redirects bestaat niet (eerst datacorrectie-schema-folio.sql)';
  else
    if exists (select 1 from public.edition_redirects where old_edition_id = 3423 or new_edition_id = 3423) then
      fouten := fouten || E'\n' || 'FS-003: er is al een doorverwijzing van of naar E3423';
    end if;
    if not exists (select 1 from public.editions where id = 3326) then
      fouten := fouten || E'\n' || 'FS-003: doel E3326 bestaat niet';
    end if;
    if exists (select 1 from public.sub_editions where edition_id = 3423 and id not in (0)) then
      fouten := fouten || E'\n' || 'FS-003: E3423 heeft een subeditie die deze portie niet verhuist of weghaalt';
    end if;
    if exists (select 1 from public.photos where edition_id = 3423 and id not in (0)) then
      fouten := fouten || E'\n' || 'FS-003: E3423 heeft een foto die deze portie niet verhuist';
    end if;
    if (select count(*) from public.work_editions where edition_id = 3423) <> 1
       or (select count(*) from public.work_editions where edition_id = 3423 and work_id in (12, 0)) <> 1 then
      fouten := fouten || E'\n' || 'FS-003: de werken van E3423 zijn niet meer 12';
    end if;
    if (select count(*) from public.edition_contributors where edition_id = 3423) <> 0 then
      fouten := fouten || E'\n' || 'FS-003: de bijdragers van E3423 zijn niet meer die van de momentopname';
    end if;
    if exists (select 1 from public.edition_redirects where old_edition_id = 3085 or new_edition_id = 3085) then
      fouten := fouten || E'\n' || 'E3085: er is al een doorverwijzing van of naar E3085';
    end if;
    if not exists (select 1 from public.editions where id = 3708) then
      fouten := fouten || E'\n' || 'E3085: doel E3708 bestaat niet';
    end if;
    if exists (select 1 from public.sub_editions where edition_id = 3085 and id not in (6899, 6900, 7566, 0)) then
      fouten := fouten || E'\n' || 'E3085: E3085 heeft een subeditie die deze portie niet verhuist of weghaalt';
    end if;
    if exists (select 1 from public.photos where edition_id = 3085 and id not in (0)) then
      fouten := fouten || E'\n' || 'E3085: E3085 heeft een foto die deze portie niet verhuist';
    end if;
    if (select count(*) from public.work_editions where edition_id = 3085) <> 1
       or (select count(*) from public.work_editions where edition_id = 3085 and work_id in (2285, 0)) <> 1 then
      fouten := fouten || E'\n' || 'E3085: de werken van E3085 zijn niet meer 2285';
    end if;
    if (select count(*) from public.edition_contributors where edition_id = 3085) <> 2
       or not exists (select 1 from public.edition_contributors where edition_id = 3085 and contributor_id = 888 and role::text = 'Editor')
       or not exists (select 1 from public.edition_contributors where edition_id = 3085 and contributor_id = 1553 and role::text = 'Editor') then
      fouten := fouten || E'\n' || 'E3085: de bijdragers van E3085 zijn niet meer die van de momentopname';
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
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[3423, 3085];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een editie die weggaat'; end if;
  end loop;
  if not exists (select 1 from public.editions where id = 3326) then
    fouten := fouten || E'\n' || 'FS-003: E3326 bestaat niet';
  end if;
  if exists (select 1 from public.edition_contributors where edition_id = 3326 and contributor_id = 1543) then
    fouten := fouten || E'\n' || 'FS-003: bijdrager 1543 staat al op E3326';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_b3_backup_editions (backup_at, portie, groep, r)
select now(), '02', 'b3', e from public.editions e where e.id in (3326, 3708, 3423, 3085);
insert into public.datacorrectie_fs_b3_backup_subs (backup_at, portie, groep, r)
select now(), '02', 'b3', s from public.sub_editions s where s.id in (7242, 7319, 7320, 6899, 6900, 7566);
insert into public.datacorrectie_fs_b3_backup_photos (backup_at, portie, groep, r)
select now(), '02', 'b3', ph from public.photos ph where ph.id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554);
insert into public.datacorrectie_fs_b3_backup_work_editions (backup_at, portie, groep, r)
select now(), '02', 'b3', w from public.work_editions w where w.edition_id in (3423, 3085);
insert into public.datacorrectie_fs_b3_backup_edition_contributors (backup_at, portie, groep, r)
select now(), '02', 'b3', ec from public.edition_contributors ec where ec.edition_id in (3423, 3085);
insert into public.datacorrectie_fs_b3_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '02', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (6900, 7566);

update public.editions set is_limited_edition = false
where id = 3326;   -- FS-003

update public.editions set series_id = 63
where id = 3708;   -- E3085

update public.sub_editions set edition_id = 3326,
    limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$2011 limited edition: two volumes in full blue-grey goatskin leather blocked in gold with a design by Stephen Raw, gilded edges, in a two-volume wooden slip case covered in dark blue-grey buckram; limited to 1000 copies (+20 lettered copies not for sale)$nt$,
    slipcase = true,
    size_dimensions = $nt$280 × 192 × 63–68 mm.$nt$,
    binding_type = $nt$Full leather$nt$,
    typeface = $nt$Swift$nt$
where id = 7242;   -- FS-003

update public.sub_editions set name = $nt$Lettered Edition$nt$,
    limited_edition_count = 20,
    impression_label = $nt$20 lettered copies, not for sale$nt$,
    slipcase = false,
    size_dimensions = null,
    binding_type = null,
    typeface = null
where id = 7319;   -- FS-003

update public.sub_editions set limited_state_id = 10,
    name = $nt$The Jubilee Bible$nt$,
    publication_year = 2012,
    binder = $nt$Shepherds Sangorski & Sutcliffe$nt$,
    pages_description = $nt$2 vols, continuous pagination (see notes)$nt$,
    notes = $nt$1793 The Bible, with the Apocrypha, King James version. [The Jubilee Bible]. 280 × 190 × 65–70 mm. As catalogue number 1696 but with a special binding based on the one used at Elizabeth II’s coronation in 1953. Bound in full red and cream Nigerian goatskin leather blocked in gold leaf. White silk endleaves. Red, white and blue ribbon markers. Individual slip cases in dark red canvas with dark red leather; crushed red velvet lining. Leaf preceding the title-pages reads in part ‘This Bible has been bound by Shepherds Sangorski & Sutcliffe to commemorate the Diamond Jubilee of Her Majesty Queen Elizabeth II in an edition limited to sixty copies.’ Some of the tools used for the original binding had survived at the firm and were used here again. The two volumes are now as follows: [1] . . . From Genesis to Solomon. Pp. [1–6], [i–v] vi–xxxv [xxxvi], [1–2] 3–884, [1–10]. [2] . . . From Isaiah to Revelation. Pp. [1–6], [i–v] vi, 885–1868 [1869–1872]. The text is that of catalogue number 1696 (2011). The LibraryThing wiki: 1904pp, 28x19x7cm, price on issue £5000.$nt$
where id = 7320;   -- FS-003

update public.sub_editions set edition_id = 3708,
    limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    publication_year = 2008,
    pages_description = $nt$Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp. [i–iv] v–viii, 1–247 [248].$nt$,
    printer = $nt$Offizin Haag-Drugulin$nt$,
    binder = $nt$Real Lachenmaier$nt$,
    notes = $nt$Dark green two-volume clamshell box, leather spine-label titled (as above) in gold. The two volumes are as follows: [1] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 354 × 255 × 19 mm. Pp. [i–ii], [1–11] 12–87 [88–90]. Type: Baskerville with Caslon for display. Typeset by Typostudio SchumacherGebler. Printed by Offizin Haag-Drugulin on Zerkall mould-made paper. Bound by hand at Real Lachenmaier in quarter dark green Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark green endleaves. Leaf following the title-page reads in part ‘The edition is limited to 3750 numbered copies for sale to members of the Folio Society, and 25 lettered copies which are not for sale’. The text is based on the edition originally published by the Clarendon Press in 1994. [2] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 222 × 143 × 27 mm. Pp. [i–iv] v–viii, 1–247 [248]. Published ‘By arrangement with Oxford University Press this edition in a special binding has been produced by The Folio Society in 2008 to accompany the Letterpress Shakespeare’, p. [iv]. Printed by the Saint Edmundsbury Press. Bound in full dark green buckram with paper label on front board; dark green endleaves. This volume is inserted in a recess in the box, beneath the first volume and a loose board papered in dark green. Available to purchase separately in 2016. 3750 copies; Oxford University Press commentary volume (22.2x14.3cm); solander box with leather label (38.8x28x7.3cm). Folio 78 catalogue number 2077: the unsold sheets of volume [1] were issued in 2016 without limitation, with the addition of an illustration and a new binding.$nt$
where id = 6899;   -- E3085

-- E3085: nieuwe subeditie E3708-lettered (1459.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, publication_year, slipcase, dustjacket, clamshell)
  values (3708, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1459.2$nt$, 2, 2008, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3708-lettered', 'sub_editions', id, 'E3085' from x;

-- E3085: nieuwe subeditie E3708-first-printing (2077.1)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, impression_label, catalogue_number, sequence_number, publication_year, binding_type, slipcase, dustjacket, clamshell, size_dimensions, typeface)
  values (3708, false, $nt$First printing: 2016$nt$, $nt$2077.1$nt$, 1, null, $nt$Full buckram$nt$, true, false, false, $nt$345 × 236 × 17 mm.$nt$, $nt$Baskerville$nt$)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3708-first-printing', 'sub_editions', id, 'E3085' from x;

-- FS-003: de 15 eigen foto's van S7319 naar S7242; is_main blijft alleen als S7242 er nog geen heeft
update public.photos ph
set sub_edition_id = 7242,
    edition_id = null,
    is_main = case when 0 > 0 then false else ph.is_main end
where ph.sub_edition_id = 7319 and ph.id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554);

-- FS-003: bijdrager 1543 (Editor) erbij op E3326
insert into public.edition_contributors (edition_id, contributor_id, role) values (3326, 1543, 'Editor');

-- edities die weggaan (als laatste: hun subedities en foto's zijn verhuisd)
-- FS-003: E3423 verdwijnt (patroon B), /edition/3423 verwijst door naar E3326
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
values (3423, 3326, '1793', 'Folio patroon B ronde 3: FS-003');
delete from public.edition_contributors where edition_id = 3423;
delete from public.work_editions where edition_id = 3423;
delete from public.editions where id = 3423;

-- E3085: E3085 verdwijnt (patroon B), /edition/3085 verwijst door naar E3708
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
values (3085, 3708, '1459.0', 'Folio patroon B ronde 3: E3085');
delete from public.edition_contributors where edition_id = 3085;
delete from public.work_editions where edition_id = 3085;
delete from public.editions where id = 3085;

insert into public.datacorrectie_fs_b3_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '02', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'b3', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'b3', 'FS-003', 101, 'CONTROLE E3326: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3326), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3326) is true
union all
select now(), 'b3', 'FS-003', 102, 'CONTROLE E3326: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3326), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3326) is true
union all
select now(), 'b3', 'E3085', 101, 'CONTROLE E3708: series_id zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.series_id::text is distinct from (63)::text then 'series_id' end), ''), 'ok') from public.editions x where x.id = 3708), (select concat_ws(', ', case when x.series_id::text is distinct from (63)::text then 'series_id' end) = '' from public.editions x where x.id = 3708) is true
union all
select now(), 'b3', 'E3085', 102, 'CONTROLE E3708: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['series_id']::text[]) = (to_jsonb(b.r) - array['series_id']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3708), (select (to_jsonb(x) - array['series_id']::text[]) = (to_jsonb(b.r) - array['series_id']::text[])
        from public.editions x join public.datacorrectie_fs_b3_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3708) is true
union all
select now(), 'b3', 'FS-003', 101, 'CONTROLE S7242: edition_id, limited_state_id, name, limited_edition_count, impression_label, slipcase, size_dimensions, binding_type, typeface zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3326)::text then 'edition_id' end, case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$2011 limited edition: two volumes in full blue-grey goatskin leather blocked in gold with a design by Stephen Raw, gilded edges, in a two-volume wooden slip case covered in dark blue-grey buckram; limited to 1000 copies (+20 lettered copies not for sale)$nt$)::text then 'impression_label' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from ($nt$280 × 192 × 63–68 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Full leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Swift$nt$)::text then 'typeface' end), ''), 'ok') from public.sub_editions x where x.id = 7242), (select concat_ws(', ', case when x.edition_id::text is distinct from (3326)::text then 'edition_id' end, case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$2011 limited edition: two volumes in full blue-grey goatskin leather blocked in gold with a design by Stephen Raw, gilded edges, in a two-volume wooden slip case covered in dark blue-grey buckram; limited to 1000 copies (+20 lettered copies not for sale)$nt$)::text then 'impression_label' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from ($nt$280 × 192 × 63–68 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Full leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Swift$nt$)::text then 'typeface' end) = '' from public.sub_editions x where x.id = 7242) is true
union all
select now(), 'b3', 'FS-003', 102, 'CONTROLE S7242: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['edition_id', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) = (to_jsonb(b.r) - array['edition_id', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7242), (select (to_jsonb(x) - array['edition_id', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) = (to_jsonb(b.r) - array['edition_id', 'limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7242) is true
union all
select now(), 'b3', 'FS-003', 101, 'CONTROLE S7319: name, limited_edition_count, impression_label, slipcase, size_dimensions, binding_type, typeface zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies, not for sale$nt$)::text then 'impression_label' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from null::text then 'size_dimensions' end, case when x.binding_type::text is distinct from null::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end), ''), 'ok') from public.sub_editions x where x.id = 7319), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies, not for sale$nt$)::text then 'impression_label' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.size_dimensions::text is distinct from null::text then 'size_dimensions' end, case when x.binding_type::text is distinct from null::text then 'binding_type' end, case when x.typeface::text is distinct from null::text then 'typeface' end) = '' from public.sub_editions x where x.id = 7319) is true
union all
select now(), 'b3', 'FS-003', 102, 'CONTROLE S7319: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) = (to_jsonb(b.r) - array['name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7319), (select (to_jsonb(x) - array['name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[]) = (to_jsonb(b.r) - array['name', 'limited_edition_count', 'impression_label', 'slipcase', 'size_dimensions', 'binding_type', 'typeface']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7319) is true
union all
select now(), 'b3', 'FS-003', 101, 'CONTROLE S7320: limited_state_id, name, publication_year, binder, pages_description, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (10)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$The Jubilee Bible$nt$)::text then 'name' end, case when x.publication_year::text is distinct from (2012)::text then 'publication_year' end, case when x.binder::text is distinct from ($nt$Shepherds Sangorski & Sutcliffe$nt$)::text then 'binder' end, case when x.pages_description::text is distinct from ($nt$2 vols, continuous pagination (see notes)$nt$)::text then 'pages_description' end, case when x.notes::text is distinct from ($nt$1793 The Bible, with the Apocrypha, King James version. [The Jubilee Bible]. 280 × 190 × 65–70 mm. As catalogue number 1696 but with a special binding based on the one used at Elizabeth II’s coronation in 1953. Bound in full red and cream Nigerian goatskin leather blocked in gold leaf. White silk endleaves. Red, white and blue ribbon markers. Individual slip cases in dark red canvas with dark red leather; crushed red velvet lining. Leaf preceding the title-pages reads in part ‘This Bible has been bound by Shepherds Sangorski & Sutcliffe to commemorate the Diamond Jubilee of Her Majesty Queen Elizabeth II in an edition limited to sixty copies.’ Some of the tools used for the original binding had survived at the firm and were used here again. The two volumes are now as follows: [1] . . . From Genesis to Solomon. Pp. [1–6], [i–v] vi–xxxv [xxxvi], [1–2] 3–884, [1–10]. [2] . . . From Isaiah to Revelation. Pp. [1–6], [i–v] vi, 885–1868 [1869–1872]. The text is that of catalogue number 1696 (2011). The LibraryThing wiki: 1904pp, 28x19x7cm, price on issue £5000.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7320), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (10)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$The Jubilee Bible$nt$)::text then 'name' end, case when x.publication_year::text is distinct from (2012)::text then 'publication_year' end, case when x.binder::text is distinct from ($nt$Shepherds Sangorski & Sutcliffe$nt$)::text then 'binder' end, case when x.pages_description::text is distinct from ($nt$2 vols, continuous pagination (see notes)$nt$)::text then 'pages_description' end, case when x.notes::text is distinct from ($nt$1793 The Bible, with the Apocrypha, King James version. [The Jubilee Bible]. 280 × 190 × 65–70 mm. As catalogue number 1696 but with a special binding based on the one used at Elizabeth II’s coronation in 1953. Bound in full red and cream Nigerian goatskin leather blocked in gold leaf. White silk endleaves. Red, white and blue ribbon markers. Individual slip cases in dark red canvas with dark red leather; crushed red velvet lining. Leaf preceding the title-pages reads in part ‘This Bible has been bound by Shepherds Sangorski & Sutcliffe to commemorate the Diamond Jubilee of Her Majesty Queen Elizabeth II in an edition limited to sixty copies.’ Some of the tools used for the original binding had survived at the firm and were used here again. The two volumes are now as follows: [1] . . . From Genesis to Solomon. Pp. [1–6], [i–v] vi–xxxv [xxxvi], [1–2] 3–884, [1–10]. [2] . . . From Isaiah to Revelation. Pp. [1–6], [i–v] vi, 885–1868 [1869–1872]. The text is that of catalogue number 1696 (2011). The LibraryThing wiki: 1904pp, 28x19x7cm, price on issue £5000.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7320) is true
union all
select now(), 'b3', 'FS-003', 102, 'CONTROLE S7320: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'publication_year', 'binder', 'pages_description', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'publication_year', 'binder', 'pages_description', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7320), (select (to_jsonb(x) - array['limited_state_id', 'name', 'publication_year', 'binder', 'pages_description', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'publication_year', 'binder', 'pages_description', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 7320) is true
union all
select now(), 'b3', 'E3085', 101, 'CONTROLE S6899: edition_id, limited_state_id, name, impression_label, publication_year, pages_description, printer, binder, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.publication_year::text is distinct from (2008)::text then 'publication_year' end, case when x.pages_description::text is distinct from ($nt$Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp. [i–iv] v–viii, 1–247 [248].$nt$)::text then 'pages_description' end, case when x.printer::text is distinct from ($nt$Offizin Haag-Drugulin$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$Dark green two-volume clamshell box, leather spine-label titled (as above) in gold. The two volumes are as follows: [1] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 354 × 255 × 19 mm. Pp. [i–ii], [1–11] 12–87 [88–90]. Type: Baskerville with Caslon for display. Typeset by Typostudio SchumacherGebler. Printed by Offizin Haag-Drugulin on Zerkall mould-made paper. Bound by hand at Real Lachenmaier in quarter dark green Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark green endleaves. Leaf following the title-page reads in part ‘The edition is limited to 3750 numbered copies for sale to members of the Folio Society, and 25 lettered copies which are not for sale’. The text is based on the edition originally published by the Clarendon Press in 1994. [2] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 222 × 143 × 27 mm. Pp. [i–iv] v–viii, 1–247 [248]. Published ‘By arrangement with Oxford University Press this edition in a special binding has been produced by The Folio Society in 2008 to accompany the Letterpress Shakespeare’, p. [iv]. Printed by the Saint Edmundsbury Press. Bound in full dark green buckram with paper label on front board; dark green endleaves. This volume is inserted in a recess in the box, beneath the first volume and a loose board papered in dark green. Available to purchase separately in 2016. 3750 copies; Oxford University Press commentary volume (22.2x14.3cm); solander box with leather label (38.8x28x7.3cm). Folio 78 catalogue number 2077: the unsold sheets of volume [1] were issued in 2016 without limitation, with the addition of an illustration and a new binding.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6899), (select concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.publication_year::text is distinct from (2008)::text then 'publication_year' end, case when x.pages_description::text is distinct from ($nt$Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp. [i–iv] v–viii, 1–247 [248].$nt$)::text then 'pages_description' end, case when x.printer::text is distinct from ($nt$Offizin Haag-Drugulin$nt$)::text then 'printer' end, case when x.binder::text is distinct from ($nt$Real Lachenmaier$nt$)::text then 'binder' end, case when x.notes::text is distinct from ($nt$Dark green two-volume clamshell box, leather spine-label titled (as above) in gold. The two volumes are as follows: [1] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 354 × 255 × 19 mm. Pp. [i–ii], [1–11] 12–87 [88–90]. Type: Baskerville with Caslon for display. Typeset by Typostudio SchumacherGebler. Printed by Offizin Haag-Drugulin on Zerkall mould-made paper. Bound by hand at Real Lachenmaier in quarter dark green Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark green endleaves. Leaf following the title-page reads in part ‘The edition is limited to 3750 numbered copies for sale to members of the Folio Society, and 25 lettered copies which are not for sale’. The text is based on the edition originally published by the Clarendon Press in 1994. [2] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 222 × 143 × 27 mm. Pp. [i–iv] v–viii, 1–247 [248]. Published ‘By arrangement with Oxford University Press this edition in a special binding has been produced by The Folio Society in 2008 to accompany the Letterpress Shakespeare’, p. [iv]. Printed by the Saint Edmundsbury Press. Bound in full dark green buckram with paper label on front board; dark green endleaves. This volume is inserted in a recess in the box, beneath the first volume and a loose board papered in dark green. Available to purchase separately in 2016. 3750 copies; Oxford University Press commentary volume (22.2x14.3cm); solander box with leather label (38.8x28x7.3cm). Folio 78 catalogue number 2077: the unsold sheets of volume [1] were issued in 2016 without limitation, with the addition of an illustration and a new binding.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6899) is true
union all
select now(), 'b3', 'E3085', 102, 'CONTROLE S6899: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['edition_id', 'limited_state_id', 'name', 'impression_label', 'publication_year', 'pages_description', 'printer', 'binder', 'notes']::text[]) = (to_jsonb(b.r) - array['edition_id', 'limited_state_id', 'name', 'impression_label', 'publication_year', 'pages_description', 'printer', 'binder', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6899), (select (to_jsonb(x) - array['edition_id', 'limited_state_id', 'name', 'impression_label', 'publication_year', 'pages_description', 'printer', 'binder', 'notes']::text[]) = (to_jsonb(b.r) - array['edition_id', 'limited_state_id', 'name', 'impression_label', 'publication_year', 'pages_description', 'printer', 'binder', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_b3_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6899) is true
union all
select now(), 'b3', 'E3085', 103, 'CONTROLE nieuwe subeditie E3708-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1459.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.publication_year::text is distinct from (2008)::text then 'publication_year' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3708-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1459.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.publication_year::text is distinct from (2008)::text then 'publication_year' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3708-lettered')) is true
union all
select now(), 'b3', 'E3085', 103, 'CONTROLE nieuwe subeditie E3708-first-printing: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.impression_label::text is distinct from ($nt$First printing: 2016$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$2077.1$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end, case when x.publication_year::text is distinct from null::text then 'publication_year' end, case when x.binding_type::text is distinct from ($nt$Full buckram$nt$)::text then 'binding_type' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.size_dimensions::text is distinct from ($nt$345 × 236 × 17 mm.$nt$)::text then 'size_dimensions' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3708-first-printing')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.impression_label::text is distinct from ($nt$First printing: 2016$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$2077.1$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (1)::text then 'sequence_number' end, case when x.publication_year::text is distinct from null::text then 'publication_year' end, case when x.binding_type::text is distinct from ($nt$Full buckram$nt$)::text then 'binding_type' end, case when x.slipcase::text is distinct from (true)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end, case when x.size_dimensions::text is distinct from ($nt$345 × 236 × 17 mm.$nt$)::text then 'size_dimensions' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3708-first-printing')) is true
union all
select now(), 'b3', 'E3085', 105, 'CONTROLE S6900 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6900) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6900)
union all
select now(), 'b3', 'E3085', 105, 'CONTROLE S7566 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7566) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7566)
union all
select now(), 'b3', 'FS-003', 106, 'CONTROLE foto''s: 15 van S7319 op S7242, geen meer op S7319 (op S7242 / op S7319 / hoofd op S7242)', '15 op S7319', (select count(*) from public.photos where sub_edition_id = 7242 and id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554)) || ' / ' || (select count(*) from public.photos where sub_edition_id = 7319) || ' / ' || (select count(*) from public.photos where sub_edition_id = 7242 and is_main), (select count(*) from public.photos where sub_edition_id = 7242 and edition_id is null and id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554)) = 15
       and (select count(*) from public.photos where sub_edition_id = 7319) = 0
       and (select count(*) from public.photos where sub_edition_id = 7242 and is_main) = 1
union all
select now(), 'b3', 'FS-003', 107, 'CONTROLE E3423 weg met werken en bijdragers; doorverwijzing naar E3326, oud nummer 1793', 'bestond', case when exists (select 1 from public.editions where id = 3423) then 'BESTAAT NOG' else 'weg' end || ' / werken ' ||
       (select count(*) from public.work_editions where edition_id = 3423) || ' / bijdragers ' ||
       (select count(*) from public.edition_contributors where edition_id = 3423) || ' / doorverwijzing ' ||
       (select count(*) from public.edition_redirects where old_edition_id = 3423 and new_edition_id = 3326
          and old_catalogue_number = '1793' and reason = 'Folio patroon B ronde 3: FS-003'), not exists (select 1 from public.editions where id = 3423)
       and not exists (select 1 from public.work_editions where edition_id = 3423)
       and not exists (select 1 from public.edition_contributors where edition_id = 3423)
       and (select count(*) from public.edition_redirects where old_edition_id = 3423 and new_edition_id = 3326
              and old_catalogue_number = '1793' and reason = 'Folio patroon B ronde 3: FS-003') = 1
union all
select now(), 'b3', 'E3085', 107, 'CONTROLE E3085 weg met werken en bijdragers; doorverwijzing naar E3708, oud nummer 1459.0', 'bestond', case when exists (select 1 from public.editions where id = 3085) then 'BESTAAT NOG' else 'weg' end || ' / werken ' ||
       (select count(*) from public.work_editions where edition_id = 3085) || ' / bijdragers ' ||
       (select count(*) from public.edition_contributors where edition_id = 3085) || ' / doorverwijzing ' ||
       (select count(*) from public.edition_redirects where old_edition_id = 3085 and new_edition_id = 3708
          and old_catalogue_number = '1459.0' and reason = 'Folio patroon B ronde 3: E3085'), not exists (select 1 from public.editions where id = 3085)
       and not exists (select 1 from public.work_editions where edition_id = 3085)
       and not exists (select 1 from public.edition_contributors where edition_id = 3085)
       and (select count(*) from public.edition_redirects where old_edition_id = 3085 and new_edition_id = 3708
              and old_catalogue_number = '1459.0' and reason = 'Folio patroon B ronde 3: E3085') = 1
union all
select now(), 'b3', 'FS-003', 108, 'CONTROLE bijdrager 1543 (Editor) op E3326', '0', (select count(*) from public.edition_contributors where edition_id = 3326 and contributor_id = 1543 and role::text = 'Editor')::text, (select count(*) from public.edition_contributors where edition_id = 3326 and contributor_id = 1543) = 1
       and exists (select 1 from public.edition_contributors where edition_id = 3326 and contributor_id = 1543 and role::text = 'Editor')
union all
select now(), 'b3', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 2 - 2 from fd_totaal_voor t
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
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 02):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'b3' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'b3')
-- order by groep, nr;
