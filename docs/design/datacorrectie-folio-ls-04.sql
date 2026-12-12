-- =====================================================================================================
-- Datacorrectie The Folio Society, Letterpress Shakespeare, portie 04 van 05: 9 edities, 0 nieuwe Lettered.
-- Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.
--
-- Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase
-- false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",
-- lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het
-- begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.
--
--   E3309 Troilus and Cressida
--   E3310 the Winter's Tale
--   E3331 All's Well That Ends Well
--   E3332 Measure for Measure
--   E3405 King Henry VIII
--   E3406 King John
--   E3407 Timon of Athens
--   E3409 Richard II
--   E3477 Love's Labour's Lost
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3309 (alleen de Numbered Edition, geen standard-kaart, geen printings).
--   Terugzetten: datacorrectie-folio-ls-04-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E3309: E3309 is_limited_edition true → false
--   E3310: E3310 is_limited_edition true → false
--   E3331: E3331 is_limited_edition true → false
--   E3332: E3332 is_limited_edition true → false
--   E3405: E3405 is_limited_edition true → false
--   E3406: E3406 is_limited_edition true → false
--   E3407: E3407 is_limited_edition true → false
--   E3409: E3409 is_limited_edition true → false
--   E3477: E3477 is_limited_edition true → false
--   E3309: S7246 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label Vol. [1]: limited letterpress edition, 1000 numbered copi… → Limited to 1000 numbered copies; notes leeg → Only 1000 copies printed, numbered in harmony with earlie…; size_dimensions leeg → 355 × 257 × 22 mm.; binding_type leeg → Quarter leather; typeface leeg → Baskerville; clamshell false → true
--   E3310: S7248 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label Vol. [1]: limited letterpress edition, 1000 numbered copi… → Limited to 1000 numbered copies; notes leeg → Only 1000 copies printed, numbered in harmony with earlie…; size_dimensions leeg → 355 × 257 × 20 mm.; binding_type leeg → Quarter leather; typeface leeg → Baskerville; clamshell false → true
--   E3331: S7263 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label Vol. [1]: limited letterpress edition, 1000 numbered copi… → Limited to 1000 numbered copies; notes leeg → Only 1000 copies printed, numbered in harmony with earlie…; size_dimensions leeg → 355 × 256 × 20 mm.; binding_type leeg → Quarter leather; typeface leeg → Baskerville; clamshell false → true
--   E3332: S7265 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1000; impression_label Vol. [1]: limited letterpress edition, 1000 numbered copi… → Limited to 1000 numbered copies; notes leeg → Only 1000 copies printed, numbered in harmony with earlie…; size_dimensions leeg → 355 × 256 × 20 mm.; binding_type leeg → Quarter leather; typeface leeg → Baskerville; clamshell false → true
--   E3405: S7330 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark blue Nigerian goatskin … → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3406: S7332 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark blue Nigerian goatskin … → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3407: S7334 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark red Nigerian goatskin l… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3409: S7336 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark blue Nigerian goatskin … → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3477: S7385 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark green Nigerian goatskin… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3309: S7247 (1679.2) weg
--   E3310: S7249 (1680.2) weg
--   E3331: S7264 (1701.2) weg
--   E3332: S7266 (1702.2) weg
--   E3405: S7331 (1775.2) weg
--   E3406: S7333 (1776.2) weg
--   E3407: S7335 (1777.2) weg
--   E3409: S7337 (1779.2) weg
--   E3477: S7386 (1847.2) weg
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_ls_log (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists public.datacorrectie_fs_ls_backup_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_ls_backup_subs as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_ls_backup_photos as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_ls_log enable row level security;
alter table public.datacorrectie_fs_ls_backup_editions enable row level security;
alter table public.datacorrectie_fs_ls_backup_subs enable row level security;
alter table public.datacorrectie_fs_ls_backup_photos enable row level security;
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
  if exists (select 1 from public.datacorrectie_fs_ls_log where portie = '04') then
    raise exception 'Portie 04 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3309) then
    fouten := fouten || E'\n' || 'E3309: E3309 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3309) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3309: E3309 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3309), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3309) is distinct from ($nt$1679$nt$)::text then
      fouten := fouten || E'\n' || 'E3309: E3309 catalogue_number: verwacht 1679, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3309), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3309) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3309: E3309 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3309), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3310) then
    fouten := fouten || E'\n' || 'E3310: E3310 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3310) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3310: E3310 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3310), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3310) is distinct from ($nt$1680$nt$)::text then
      fouten := fouten || E'\n' || 'E3310: E3310 catalogue_number: verwacht 1680, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3310), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3310) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3310: E3310 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3310), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3331) then
    fouten := fouten || E'\n' || 'E3331: E3331 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3331) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3331: E3331 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3331), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3331) is distinct from ($nt$1701$nt$)::text then
      fouten := fouten || E'\n' || 'E3331: E3331 catalogue_number: verwacht 1701, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3331), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3331) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3331: E3331 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3331), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3332) then
    fouten := fouten || E'\n' || 'E3332: E3332 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3332) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3332: E3332 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3332), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3332) is distinct from ($nt$1702$nt$)::text then
      fouten := fouten || E'\n' || 'E3332: E3332 catalogue_number: verwacht 1702, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3332), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3332) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3332: E3332 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3332), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3405) then
    fouten := fouten || E'\n' || 'E3405: E3405 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3405) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3405: E3405 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3405), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3405) is distinct from ($nt$1775$nt$)::text then
      fouten := fouten || E'\n' || 'E3405: E3405 catalogue_number: verwacht 1775, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3405), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3405) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3405: E3405 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3405), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3406) then
    fouten := fouten || E'\n' || 'E3406: E3406 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3406) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3406: E3406 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3406), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3406) is distinct from ($nt$1776$nt$)::text then
      fouten := fouten || E'\n' || 'E3406: E3406 catalogue_number: verwacht 1776, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3406), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3406) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3406: E3406 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3406), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3407) then
    fouten := fouten || E'\n' || 'E3407: E3407 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3407) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3407: E3407 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3407), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3407) is distinct from ($nt$1777$nt$)::text then
      fouten := fouten || E'\n' || 'E3407: E3407 catalogue_number: verwacht 1777, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3407), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3407) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3407: E3407 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3407), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3409) then
    fouten := fouten || E'\n' || 'E3409: E3409 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3409) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3409: E3409 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3409), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3409) is distinct from ($nt$1779$nt$)::text then
      fouten := fouten || E'\n' || 'E3409: E3409 catalogue_number: verwacht 1779, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3409), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3409) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3409: E3409 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3409), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3477) then
    fouten := fouten || E'\n' || 'E3477: E3477 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3477) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3477: E3477 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3477), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3477) is distinct from ($nt$1847$nt$)::text then
      fouten := fouten || E'\n' || 'E3477: E3477 catalogue_number: verwacht 1847, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3477), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3477) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3477: E3477 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3477), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7246) then
    fouten := fouten || E'\n' || 'E3309: S7246 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7246) is distinct from (3309)::text then
      fouten := fouten || E'\n' || 'E3309: S7246 edition_id: verwacht 3309, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$1679.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3309: S7246 catalogue_number: verwacht 1679.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7246) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3309: S7246 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Vol. [1]: limited letterpress edition, 1000 numbered copies (+25 lettered, not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'E3309: S7246 impression_label: verwacht Vol. [1]: limited letterpress edition, 1000 numbered copi…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7246) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3309: S7246 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7246) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3309: S7246 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7248) then
    fouten := fouten || E'\n' || 'E3310: S7248 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7248) is distinct from (3310)::text then
      fouten := fouten || E'\n' || 'E3310: S7248 edition_id: verwacht 3310, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$1680.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3310: S7248 catalogue_number: verwacht 1680.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7248) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3310: S7248 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Vol. [1]: limited letterpress edition, 1000 numbered copies (+25 lettered, not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'E3310: S7248 impression_label: verwacht Vol. [1]: limited letterpress edition, 1000 numbered copi…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7248) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3310: S7248 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7248) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3310: S7248 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7263) then
    fouten := fouten || E'\n' || 'E3331: S7263 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7263) is distinct from (3331)::text then
      fouten := fouten || E'\n' || 'E3331: S7263 edition_id: verwacht 3331, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$1701.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3331: S7263 catalogue_number: verwacht 1701.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7263) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3331: S7263 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Vol. [1]: limited letterpress edition, 1000 numbered copies (+25 lettered, not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'E3331: S7263 impression_label: verwacht Vol. [1]: limited letterpress edition, 1000 numbered copi…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7263) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3331: S7263 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7263) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3331: S7263 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7265) then
    fouten := fouten || E'\n' || 'E3332: S7265 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7265) is distinct from (3332)::text then
      fouten := fouten || E'\n' || 'E3332: S7265 edition_id: verwacht 3332, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$1702.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3332: S7265 catalogue_number: verwacht 1702.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7265) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3332: S7265 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Vol. [1]: limited letterpress edition, 1000 numbered copies (+25 lettered, not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'E3332: S7265 impression_label: verwacht Vol. [1]: limited letterpress edition, 1000 numbered copi…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3332: S7265 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7265) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3332: S7265 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7330) then
    fouten := fouten || E'\n' || 'E3405: S7330 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7330) is distinct from (3405)::text then
      fouten := fouten || E'\n' || 'E3405: S7330 edition_id: verwacht 3405, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7330) is distinct from ($nt$1775.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3405: S7330 catalogue_number: verwacht 1775.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7330) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3405: S7330 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7330) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3405: S7330 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7330) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3405: S7330 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7330) is distinct from ($nt$Letterpress edition: quarter dark blue Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark blue two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3405: S7330 impression_label: verwacht Letterpress edition: quarter dark blue Nigerian goatskin …, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7330) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3405: S7330 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7332) then
    fouten := fouten || E'\n' || 'E3406: S7332 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7332) is distinct from (3406)::text then
      fouten := fouten || E'\n' || 'E3406: S7332 edition_id: verwacht 3406, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7332) is distinct from ($nt$1776.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3406: S7332 catalogue_number: verwacht 1776.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7332) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3406: S7332 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7332) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3406: S7332 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7332) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3406: S7332 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7332) is distinct from ($nt$Letterpress edition: quarter dark blue Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark blue two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3406: S7332 impression_label: verwacht Letterpress edition: quarter dark blue Nigerian goatskin …, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7332) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3406: S7332 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7334) then
    fouten := fouten || E'\n' || 'E3407: S7334 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7334) is distinct from (3407)::text then
      fouten := fouten || E'\n' || 'E3407: S7334 edition_id: verwacht 3407, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7334) is distinct from ($nt$1777.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3407: S7334 catalogue_number: verwacht 1777.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7334) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3407: S7334 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7334) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3407: S7334 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7334) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3407: S7334 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7334) is distinct from ($nt$Letterpress edition: quarter dark red Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark red two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3407: S7334 impression_label: verwacht Letterpress edition: quarter dark red Nigerian goatskin l…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7334) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3407: S7334 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7336) then
    fouten := fouten || E'\n' || 'E3409: S7336 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7336) is distinct from (3409)::text then
      fouten := fouten || E'\n' || 'E3409: S7336 edition_id: verwacht 3409, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7336) is distinct from ($nt$1779.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3409: S7336 catalogue_number: verwacht 1779.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7336) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3409: S7336 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7336) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3409: S7336 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7336) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3409: S7336 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7336) is distinct from ($nt$Letterpress edition: quarter dark blue Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark blue two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3409: S7336 impression_label: verwacht Letterpress edition: quarter dark blue Nigerian goatskin …, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7336) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3409: S7336 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7385) then
    fouten := fouten || E'\n' || 'E3477: S7385 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7385) is distinct from (3477)::text then
      fouten := fouten || E'\n' || 'E3477: S7385 edition_id: verwacht 3477, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7385) is distinct from ($nt$1847.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3477: S7385 catalogue_number: verwacht 1847.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7385) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3477: S7385 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7385) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3477: S7385 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7385) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3477: S7385 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7385) is distinct from ($nt$Letterpress edition: quarter dark green Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark green two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3477: S7385 impression_label: verwacht Letterpress edition: quarter dark green Nigerian goatskin…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7385) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3477: S7385 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7247) then
    fouten := fouten || E'\n' || 'E3309: S7247 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7247) is distinct from (3309)::text then
      fouten := fouten || E'\n' || 'E3309: S7247 (gaat weg) edition_id: verwacht 3309, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7247), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7247) is distinct from ($nt$1679.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3309: S7247 (gaat weg) catalogue_number: verwacht 1679.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7247), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7247) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3309: S7247 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7247), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7249) then
    fouten := fouten || E'\n' || 'E3310: S7249 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7249) is distinct from (3310)::text then
      fouten := fouten || E'\n' || 'E3310: S7249 (gaat weg) edition_id: verwacht 3310, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7249), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7249) is distinct from ($nt$1680.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3310: S7249 (gaat weg) catalogue_number: verwacht 1680.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7249), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7249) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3310: S7249 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7249), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7264) then
    fouten := fouten || E'\n' || 'E3331: S7264 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7264) is distinct from (3331)::text then
      fouten := fouten || E'\n' || 'E3331: S7264 (gaat weg) edition_id: verwacht 3331, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7264), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7264) is distinct from ($nt$1701.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3331: S7264 (gaat weg) catalogue_number: verwacht 1701.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7264), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7264) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3331: S7264 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7264), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7266) then
    fouten := fouten || E'\n' || 'E3332: S7266 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7266) is distinct from (3332)::text then
      fouten := fouten || E'\n' || 'E3332: S7266 (gaat weg) edition_id: verwacht 3332, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7266), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7266) is distinct from ($nt$1702.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3332: S7266 (gaat weg) catalogue_number: verwacht 1702.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7266), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7266) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3332: S7266 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7266), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7331) then
    fouten := fouten || E'\n' || 'E3405: S7331 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7331) is distinct from (3405)::text then
      fouten := fouten || E'\n' || 'E3405: S7331 (gaat weg) edition_id: verwacht 3405, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7331), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7331) is distinct from ($nt$1775.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3405: S7331 (gaat weg) catalogue_number: verwacht 1775.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7331), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7331) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3405: S7331 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7331), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7333) then
    fouten := fouten || E'\n' || 'E3406: S7333 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7333) is distinct from (3406)::text then
      fouten := fouten || E'\n' || 'E3406: S7333 (gaat weg) edition_id: verwacht 3406, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7333), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7333) is distinct from ($nt$1776.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3406: S7333 (gaat weg) catalogue_number: verwacht 1776.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7333), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7333) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3406: S7333 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7333), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7335) then
    fouten := fouten || E'\n' || 'E3407: S7335 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7335) is distinct from (3407)::text then
      fouten := fouten || E'\n' || 'E3407: S7335 (gaat weg) edition_id: verwacht 3407, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7335), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7335) is distinct from ($nt$1777.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3407: S7335 (gaat weg) catalogue_number: verwacht 1777.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7335), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7335) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3407: S7335 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7335), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7337) then
    fouten := fouten || E'\n' || 'E3409: S7337 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7337) is distinct from (3409)::text then
      fouten := fouten || E'\n' || 'E3409: S7337 (gaat weg) edition_id: verwacht 3409, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7337), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7337) is distinct from ($nt$1779.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3409: S7337 (gaat weg) catalogue_number: verwacht 1779.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7337), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7337) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3409: S7337 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7337), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7386) then
    fouten := fouten || E'\n' || 'E3477: S7386 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7386) is distinct from (3477)::text then
      fouten := fouten || E'\n' || 'E3477: S7386 (gaat weg) edition_id: verwacht 3477, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7386), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7386) is distinct from ($nt$1847.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3477: S7386 (gaat weg) catalogue_number: verwacht 1847.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7386), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7386) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3477: S7386 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7386), 60), 'leeg');
    end if;
  end if;

  if exists (select 1 from public.photos where sub_edition_id = 7247) then
    fouten := fouten || E'\n' || 'E3309: S7247 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7249) then
    fouten := fouten || E'\n' || 'E3310: S7249 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7264) then
    fouten := fouten || E'\n' || 'E3331: S7264 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7266) then
    fouten := fouten || E'\n' || 'E3332: S7266 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7331) then
    fouten := fouten || E'\n' || 'E3405: S7331 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7333) then
    fouten := fouten || E'\n' || 'E3406: S7333 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7335) then
    fouten := fouten || E'\n' || 'E3407: S7335 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7337) then
    fouten := fouten || E'\n' || 'E3409: S7337 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7386) then
    fouten := fouten || E'\n' || 'E3477: S7386 (gaat weg) heeft foto''s';
  end if;

  if (select name from public.limited_states where id = 2) is distinct from 'Numbered' then
    fouten := fouten || E'\n' || 'limited_states 2 is niet "Numbered"';
  end if;

  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een subeditie die weggaat'; end if;
  end loop;


  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_ls_backup_editions (backup_at, portie, groep, r)
select now(), '04', 'ls', e from public.editions e where e.id in (3309, 3310, 3331, 3332, 3405, 3406, 3407, 3409, 3477);
insert into public.datacorrectie_fs_ls_backup_subs (backup_at, portie, groep, r)
select now(), '04', 'ls', s from public.sub_editions s where s.id in (7246, 7248, 7263, 7265, 7330, 7332, 7334, 7336, 7385, 7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386);


insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '04', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386);

update public.editions set is_limited_edition = false
where id = 3309;   -- E3309

update public.editions set is_limited_edition = false
where id = 3310;   -- E3310

update public.editions set is_limited_edition = false
where id = 3331;   -- E3331

update public.editions set is_limited_edition = false
where id = 3332;   -- E3332

update public.editions set is_limited_edition = false
where id = 3405;   -- E3405

update public.editions set is_limited_edition = false
where id = 3406;   -- E3406

update public.editions set is_limited_edition = false
where id = 3407;   -- E3407

update public.editions set is_limited_edition = false
where id = 3409;   -- E3409

update public.editions set is_limited_edition = false
where id = 3477;   -- E3477

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 257 × 22 mm.$nt$,
    binding_type = $nt$Quarter leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 7246;   -- E3309

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 257 × 20 mm.$nt$,
    binding_type = $nt$Quarter leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 7248;   -- E3310

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 256 × 20 mm.$nt$,
    binding_type = $nt$Quarter leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 7263;   -- E3331

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1000,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 256 × 20 mm.$nt$,
    binding_type = $nt$Quarter leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 7265;   -- E3332

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7330;   -- E3405

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7332;   -- E3406

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7334;   -- E3407

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7336;   -- E3409

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7385;   -- E3477

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '04', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'ls', 'E3309', 101, 'CONTROLE E3309: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3309), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3309) is true
union all
select now(), 'ls', 'E3309', 102, 'CONTROLE E3309: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3309), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3309) is true
union all
select now(), 'ls', 'E3310', 101, 'CONTROLE E3310: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3310), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3310) is true
union all
select now(), 'ls', 'E3310', 102, 'CONTROLE E3310: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3310), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3310) is true
union all
select now(), 'ls', 'E3331', 101, 'CONTROLE E3331: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3331), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3331) is true
union all
select now(), 'ls', 'E3331', 102, 'CONTROLE E3331: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3331), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3331) is true
union all
select now(), 'ls', 'E3332', 101, 'CONTROLE E3332: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3332), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3332) is true
union all
select now(), 'ls', 'E3332', 102, 'CONTROLE E3332: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3332), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3332) is true
union all
select now(), 'ls', 'E3405', 101, 'CONTROLE E3405: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3405), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3405) is true
union all
select now(), 'ls', 'E3405', 102, 'CONTROLE E3405: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3405), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3405) is true
union all
select now(), 'ls', 'E3406', 101, 'CONTROLE E3406: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3406), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3406) is true
union all
select now(), 'ls', 'E3406', 102, 'CONTROLE E3406: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3406), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3406) is true
union all
select now(), 'ls', 'E3407', 101, 'CONTROLE E3407: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3407), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3407) is true
union all
select now(), 'ls', 'E3407', 102, 'CONTROLE E3407: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3407), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3407) is true
union all
select now(), 'ls', 'E3409', 101, 'CONTROLE E3409: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3409), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3409) is true
union all
select now(), 'ls', 'E3409', 102, 'CONTROLE E3409: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3409), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3409) is true
union all
select now(), 'ls', 'E3477', 101, 'CONTROLE E3477: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3477), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3477) is true
union all
select now(), 'ls', 'E3477', 102, 'CONTROLE E3477: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3477), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 3477) is true
union all
select now(), 'ls', 'E3309', 101, 'CONTROLE S7246: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 257 × 22 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 7246), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 257 × 22 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 7246) is true
union all
select now(), 'ls', 'E3309', 102, 'CONTROLE S7246: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7246), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7246) is true
union all
select now(), 'ls', 'E3310', 101, 'CONTROLE S7248: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 257 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 7248), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 257 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 7248) is true
union all
select now(), 'ls', 'E3310', 102, 'CONTROLE S7248: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7248), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7248) is true
union all
select now(), 'ls', 'E3331', 101, 'CONTROLE S7263: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 7263), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 7263) is true
union all
select now(), 'ls', 'E3331', 102, 'CONTROLE S7263: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7263), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7263) is true
union all
select now(), 'ls', 'E3332', 101, 'CONTROLE S7265: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 7265), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1000)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 7265) is true
union all
select now(), 'ls', 'E3332', 102, 'CONTROLE S7265: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7265), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7265) is true
union all
select now(), 'ls', 'E3405', 101, 'CONTROLE S7330: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7330), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7330) is true
union all
select now(), 'ls', 'E3405', 102, 'CONTROLE S7330: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7330), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7330) is true
union all
select now(), 'ls', 'E3406', 101, 'CONTROLE S7332: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7332), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7332) is true
union all
select now(), 'ls', 'E3406', 102, 'CONTROLE S7332: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7332), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7332) is true
union all
select now(), 'ls', 'E3407', 101, 'CONTROLE S7334: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7334), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7334) is true
union all
select now(), 'ls', 'E3407', 102, 'CONTROLE S7334: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7334), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7334) is true
union all
select now(), 'ls', 'E3409', 101, 'CONTROLE S7336: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7336), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7336) is true
union all
select now(), 'ls', 'E3409', 102, 'CONTROLE S7336: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7336), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7336) is true
union all
select now(), 'ls', 'E3477', 101, 'CONTROLE S7385: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7385), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7385) is true
union all
select now(), 'ls', 'E3477', 102, 'CONTROLE S7385: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7385), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '04' and b.backup_at = now() where x.id = 7385) is true
union all
select now(), 'ls', 'E3309', 105, 'CONTROLE S7247 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7247) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7247)
union all
select now(), 'ls', 'E3310', 105, 'CONTROLE S7249 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7249) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7249)
union all
select now(), 'ls', 'E3331', 105, 'CONTROLE S7264 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7264) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7264)
union all
select now(), 'ls', 'E3332', 105, 'CONTROLE S7266 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7266) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7266)
union all
select now(), 'ls', 'E3405', 105, 'CONTROLE S7331 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7331) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7331)
union all
select now(), 'ls', 'E3406', 105, 'CONTROLE S7333 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7333) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7333)
union all
select now(), 'ls', 'E3407', 105, 'CONTROLE S7335 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7335) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7335)
union all
select now(), 'ls', 'E3409', 105, 'CONTROLE S7337 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7337) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7337)
union all
select now(), 'ls', 'E3477', 105, 'CONTROLE S7386 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7386) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7386)
union all
select now(), 'ls', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 0 - 9 from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', t.edities::text, (select count(*) from public.editions)::text, (select count(*) from public.editions) = t.edities + 0 - 0 from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 902, 'CONTROLE foto''s in de hele database', t.fotos::text, (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 903, 'CONTROLE foto''s zonder eigenaar (hele database)', null, (select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text, not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null);

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 04):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'ls' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'ls')
-- order by groep, nr;
