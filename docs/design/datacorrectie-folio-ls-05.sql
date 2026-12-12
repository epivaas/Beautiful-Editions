-- =====================================================================================================
-- Datacorrectie The Folio Society, Letterpress Shakespeare, portie 05 van 05: 9 edities, 0 nieuwe Lettered.
-- Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.
--
-- Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase
-- false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",
-- lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het
-- begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.
--
--   E3478 The Two Gentlemen of Verona
--   E3491 The Comedy of Errors
--   E3492 The Merry Wives of Windsor
--   E3521 A Reconstructed Text of Pericles, Prince
--   E3522 Cymbeline
--   E3548 The Two Noble Kinsmen
--   E3549 Henry VI, Part One
--   E3550 Henry VI, Part Two
--   E3551 Henry VI, Part Three
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3478 (alleen de Numbered Edition, geen standard-kaart, geen printings).
--   Terugzetten: datacorrectie-folio-ls-05-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E3478: E3478 is_limited_edition true → false
--   E3491: E3491 is_limited_edition true → false
--   E3492: E3492 is_limited_edition true → false
--   E3521: E3521 is_limited_edition true → false
--   E3522: E3522 is_limited_edition true → false
--   E3548: E3548 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3549: E3549 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3550: E3550 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3551: E3551 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3478: S7387 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark green Nigerian goatskin… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3491: S7392 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark green Nigerian goatskin… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3492: S7394 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark green Nigerian goatskin… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3521: S7426 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark green Nigerian goatskin… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3522: S7428 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label Letterpress edition: quarter dark red Nigerian goatskin l… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3548: S7457 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2014 letterpress edition, limited to 1000 copies: quarter… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3549: S7459 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2014 letterpress edition, limited to 1000 copies: quarter… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3550: S7461 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2014 letterpress edition, limited to 1000 copies: quarter… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3551: S7463 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2014 letterpress edition, limited to 1000 copies: quarter… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3478: S7388 (1848.2) weg
--   E3491: S7393 (1861.2) weg
--   E3492: S7395 (1862.2) weg
--   E3521: S7427 (1891.2) weg
--   E3522: S7429 (1892.2) weg
--   E3548: S7458 (1918.2) weg
--   E3549: S7460 (1919.2) weg
--   E3550: S7462 (1920.2) weg
--   E3551: S7464 (1921.2) weg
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
  if exists (select 1 from public.datacorrectie_fs_ls_log where portie = '05') then
    raise exception 'Portie 05 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3478) then
    fouten := fouten || E'\n' || 'E3478: E3478 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3478) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3478: E3478 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3478), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3478) is distinct from ($nt$1848$nt$)::text then
      fouten := fouten || E'\n' || 'E3478: E3478 catalogue_number: verwacht 1848, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3478), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3478) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3478: E3478 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3478), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3491) then
    fouten := fouten || E'\n' || 'E3491: E3491 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3491) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3491: E3491 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3491), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3491) is distinct from ($nt$1861$nt$)::text then
      fouten := fouten || E'\n' || 'E3491: E3491 catalogue_number: verwacht 1861, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3491), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3491) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3491: E3491 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3491), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3492) then
    fouten := fouten || E'\n' || 'E3492: E3492 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3492) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3492: E3492 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3492), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3492) is distinct from ($nt$1862$nt$)::text then
      fouten := fouten || E'\n' || 'E3492: E3492 catalogue_number: verwacht 1862, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3492), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3492) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3492: E3492 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3492), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3521) then
    fouten := fouten || E'\n' || 'E3521: E3521 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3521) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3521: E3521 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3521), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3521) is distinct from ($nt$1891$nt$)::text then
      fouten := fouten || E'\n' || 'E3521: E3521 catalogue_number: verwacht 1891, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3521), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3521) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3521: E3521 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3521), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3522) then
    fouten := fouten || E'\n' || 'E3522: E3522 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3522) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3522: E3522 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3522), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3522) is distinct from ($nt$1892$nt$)::text then
      fouten := fouten || E'\n' || 'E3522: E3522 catalogue_number: verwacht 1892, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3522), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3522) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3522: E3522 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3522), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3548) then
    fouten := fouten || E'\n' || 'E3548: E3548 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3548) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3548: E3548 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3548) is distinct from ($nt$1918$nt$)::text then
      fouten := fouten || E'\n' || 'E3548: E3548 catalogue_number: verwacht 1918, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3548) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3548: E3548 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3548) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3548: E3548 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3549) then
    fouten := fouten || E'\n' || 'E3549: E3549 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3549) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3549: E3549 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3549) is distinct from ($nt$1919$nt$)::text then
      fouten := fouten || E'\n' || 'E3549: E3549 catalogue_number: verwacht 1919, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3549) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3549: E3549 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3549) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3549: E3549 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3550) then
    fouten := fouten || E'\n' || 'E3550: E3550 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3550) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3550: E3550 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3550) is distinct from ($nt$1920$nt$)::text then
      fouten := fouten || E'\n' || 'E3550: E3550 catalogue_number: verwacht 1920, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3550) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3550: E3550 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3550) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3550: E3550 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3551) then
    fouten := fouten || E'\n' || 'E3551: E3551 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3551) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3551: E3551 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3551) is distinct from ($nt$1921$nt$)::text then
      fouten := fouten || E'\n' || 'E3551: E3551 catalogue_number: verwacht 1921, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3551) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3551: E3551 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3551) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3551: E3551 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7387) then
    fouten := fouten || E'\n' || 'E3478: S7387 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7387) is distinct from (3478)::text then
      fouten := fouten || E'\n' || 'E3478: S7387 edition_id: verwacht 3478, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7387) is distinct from ($nt$1848.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3478: S7387 catalogue_number: verwacht 1848.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7387) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3478: S7387 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7387) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3478: S7387 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7387) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3478: S7387 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7387) is distinct from ($nt$Letterpress edition: quarter dark green Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark green two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3478: S7387 impression_label: verwacht Letterpress edition: quarter dark green Nigerian goatskin…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7387) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3478: S7387 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7392) then
    fouten := fouten || E'\n' || 'E3491: S7392 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7392) is distinct from (3491)::text then
      fouten := fouten || E'\n' || 'E3491: S7392 edition_id: verwacht 3491, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7392) is distinct from ($nt$1861.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3491: S7392 catalogue_number: verwacht 1861.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7392) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3491: S7392 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7392) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3491: S7392 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7392) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3491: S7392 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7392) is distinct from ($nt$Letterpress edition: quarter dark green Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark green two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3491: S7392 impression_label: verwacht Letterpress edition: quarter dark green Nigerian goatskin…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7392) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3491: S7392 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7394) then
    fouten := fouten || E'\n' || 'E3492: S7394 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7394) is distinct from (3492)::text then
      fouten := fouten || E'\n' || 'E3492: S7394 edition_id: verwacht 3492, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7394) is distinct from ($nt$1862.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3492: S7394 catalogue_number: verwacht 1862.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7394) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3492: S7394 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7394) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3492: S7394 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7394) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3492: S7394 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7394) is distinct from ($nt$Letterpress edition: quarter dark green Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark green two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3492: S7394 impression_label: verwacht Letterpress edition: quarter dark green Nigerian goatskin…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7394) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3492: S7394 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7426) then
    fouten := fouten || E'\n' || 'E3521: S7426 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7426) is distinct from (3521)::text then
      fouten := fouten || E'\n' || 'E3521: S7426 edition_id: verwacht 3521, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7426) is distinct from ($nt$1891.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3521: S7426 catalogue_number: verwacht 1891.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7426) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3521: S7426 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7426) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3521: S7426 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7426) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3521: S7426 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7426) is distinct from ($nt$Letterpress edition: quarter dark green Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark green two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3521: S7426 impression_label: verwacht Letterpress edition: quarter dark green Nigerian goatskin…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7426) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3521: S7426 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7428) then
    fouten := fouten || E'\n' || 'E3522: S7428 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7428) is distinct from (3522)::text then
      fouten := fouten || E'\n' || 'E3522: S7428 edition_id: verwacht 3522, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7428) is distinct from ($nt$1892.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3522: S7428 catalogue_number: verwacht 1892.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7428) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3522: S7428 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7428) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3522: S7428 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7428) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3522: S7428 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7428) is distinct from ($nt$Letterpress edition: quarter dark red Nigerian goatskin leather with marbled paper boards by Jemma Lewis, top edge gilt, in dark red two-volume clamshell box with the Oxford University Press companion volume; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3522: S7428 impression_label: verwacht Letterpress edition: quarter dark red Nigerian goatskin l…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7428) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3522: S7428 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7457) then
    fouten := fouten || E'\n' || 'E3548: S7457 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7457) is distinct from (3548)::text then
      fouten := fouten || E'\n' || 'E3548: S7457 edition_id: verwacht 3548, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7457) is distinct from ($nt$1918.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3548: S7457 catalogue_number: verwacht 1918.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7457) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3548: S7457 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7457) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3548: S7457 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7457) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3548: S7457 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7457) is distinct from ($nt$2014 letterpress edition, limited to 1000 copies: quarter dark green Nigerian goatskin, in dark green two-volume clamshell box with the Oxford University Press companion volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3548: S7457 impression_label: verwacht 2014 letterpress edition, limited to 1000 copies: quarter…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7457) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3548: S7457 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7459) then
    fouten := fouten || E'\n' || 'E3549: S7459 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7459) is distinct from (3549)::text then
      fouten := fouten || E'\n' || 'E3549: S7459 edition_id: verwacht 3549, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7459) is distinct from ($nt$1919.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3549: S7459 catalogue_number: verwacht 1919.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7459) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3549: S7459 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7459) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3549: S7459 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7459) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3549: S7459 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7459) is distinct from ($nt$2014 letterpress edition, limited to 1000 copies: quarter dark blue Nigerian goatskin, in dark blue two-volume clamshell box with the Oxford University Press companion volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3549: S7459 impression_label: verwacht 2014 letterpress edition, limited to 1000 copies: quarter…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7459) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3549: S7459 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7461) then
    fouten := fouten || E'\n' || 'E3550: S7461 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7461) is distinct from (3550)::text then
      fouten := fouten || E'\n' || 'E3550: S7461 edition_id: verwacht 3550, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7461) is distinct from ($nt$1920.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3550: S7461 catalogue_number: verwacht 1920.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7461) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3550: S7461 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7461) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3550: S7461 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7461) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3550: S7461 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7461) is distinct from ($nt$2014 letterpress edition, limited to 1000 copies: quarter dark blue Nigerian goatskin, in dark blue two-volume clamshell box with the Oxford University Press companion volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3550: S7461 impression_label: verwacht 2014 letterpress edition, limited to 1000 copies: quarter…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7461) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3550: S7461 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7463) then
    fouten := fouten || E'\n' || 'E3551: S7463 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7463) is distinct from (3551)::text then
      fouten := fouten || E'\n' || 'E3551: S7463 edition_id: verwacht 3551, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7463) is distinct from ($nt$1921.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3551: S7463 catalogue_number: verwacht 1921.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7463) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3551: S7463 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7463) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3551: S7463 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7463) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3551: S7463 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7463) is distinct from ($nt$2014 letterpress edition, limited to 1000 copies: quarter dark blue Nigerian goatskin, in dark blue two-volume clamshell box with the Oxford University Press companion volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3551: S7463 impression_label: verwacht 2014 letterpress edition, limited to 1000 copies: quarter…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7463) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3551: S7463 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7388) then
    fouten := fouten || E'\n' || 'E3478: S7388 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7388) is distinct from (3478)::text then
      fouten := fouten || E'\n' || 'E3478: S7388 (gaat weg) edition_id: verwacht 3478, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7388), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7388) is distinct from ($nt$1848.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3478: S7388 (gaat weg) catalogue_number: verwacht 1848.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7388), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7388) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3478: S7388 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7388), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7393) then
    fouten := fouten || E'\n' || 'E3491: S7393 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7393) is distinct from (3491)::text then
      fouten := fouten || E'\n' || 'E3491: S7393 (gaat weg) edition_id: verwacht 3491, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7393), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7393) is distinct from ($nt$1861.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3491: S7393 (gaat weg) catalogue_number: verwacht 1861.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7393), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7393) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3491: S7393 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7393), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7395) then
    fouten := fouten || E'\n' || 'E3492: S7395 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7395) is distinct from (3492)::text then
      fouten := fouten || E'\n' || 'E3492: S7395 (gaat weg) edition_id: verwacht 3492, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7395), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7395) is distinct from ($nt$1862.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3492: S7395 (gaat weg) catalogue_number: verwacht 1862.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7395), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7395) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3492: S7395 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7395), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7427) then
    fouten := fouten || E'\n' || 'E3521: S7427 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7427) is distinct from (3521)::text then
      fouten := fouten || E'\n' || 'E3521: S7427 (gaat weg) edition_id: verwacht 3521, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7427), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7427) is distinct from ($nt$1891.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3521: S7427 (gaat weg) catalogue_number: verwacht 1891.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7427), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7427) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3521: S7427 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7427), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7429) then
    fouten := fouten || E'\n' || 'E3522: S7429 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7429) is distinct from (3522)::text then
      fouten := fouten || E'\n' || 'E3522: S7429 (gaat weg) edition_id: verwacht 3522, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7429), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7429) is distinct from ($nt$1892.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3522: S7429 (gaat weg) catalogue_number: verwacht 1892.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7429), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7429) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3522: S7429 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7429), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7458) then
    fouten := fouten || E'\n' || 'E3548: S7458 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7458) is distinct from (3548)::text then
      fouten := fouten || E'\n' || 'E3548: S7458 (gaat weg) edition_id: verwacht 3548, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7458), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7458) is distinct from ($nt$1918.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3548: S7458 (gaat weg) catalogue_number: verwacht 1918.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7458), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7458) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3548: S7458 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7458), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7460) then
    fouten := fouten || E'\n' || 'E3549: S7460 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7460) is distinct from (3549)::text then
      fouten := fouten || E'\n' || 'E3549: S7460 (gaat weg) edition_id: verwacht 3549, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7460), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7460) is distinct from ($nt$1919.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3549: S7460 (gaat weg) catalogue_number: verwacht 1919.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7460), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7460) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3549: S7460 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7460), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7462) then
    fouten := fouten || E'\n' || 'E3550: S7462 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7462) is distinct from (3550)::text then
      fouten := fouten || E'\n' || 'E3550: S7462 (gaat weg) edition_id: verwacht 3550, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7462), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7462) is distinct from ($nt$1920.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3550: S7462 (gaat weg) catalogue_number: verwacht 1920.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7462), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7462) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3550: S7462 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7462), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7464) then
    fouten := fouten || E'\n' || 'E3551: S7464 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7464) is distinct from (3551)::text then
      fouten := fouten || E'\n' || 'E3551: S7464 (gaat weg) edition_id: verwacht 3551, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7464), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7464) is distinct from ($nt$1921.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3551: S7464 (gaat weg) catalogue_number: verwacht 1921.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7464), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7464) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3551: S7464 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7464), 60), 'leeg');
    end if;
  end if;

  if exists (select 1 from public.photos where sub_edition_id = 7388) then
    fouten := fouten || E'\n' || 'E3478: S7388 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7393) then
    fouten := fouten || E'\n' || 'E3491: S7393 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7395) then
    fouten := fouten || E'\n' || 'E3492: S7395 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7427) then
    fouten := fouten || E'\n' || 'E3521: S7427 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7429) then
    fouten := fouten || E'\n' || 'E3522: S7429 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7458) then
    fouten := fouten || E'\n' || 'E3548: S7458 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7460) then
    fouten := fouten || E'\n' || 'E3549: S7460 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7462) then
    fouten := fouten || E'\n' || 'E3550: S7462 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7464) then
    fouten := fouten || E'\n' || 'E3551: S7464 (gaat weg) heeft foto''s';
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
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464];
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
select now(), '05', 'ls', e from public.editions e where e.id in (3478, 3491, 3492, 3521, 3522, 3548, 3549, 3550, 3551);
insert into public.datacorrectie_fs_ls_backup_subs (backup_at, portie, groep, r)
select now(), '05', 'ls', s from public.sub_editions s where s.id in (7387, 7392, 7394, 7426, 7428, 7457, 7459, 7461, 7463, 7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464);


insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '05', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464);

update public.editions set is_limited_edition = false
where id = 3478;   -- E3478

update public.editions set is_limited_edition = false
where id = 3491;   -- E3491

update public.editions set is_limited_edition = false
where id = 3492;   -- E3492

update public.editions set is_limited_edition = false
where id = 3521;   -- E3521

update public.editions set is_limited_edition = false
where id = 3522;   -- E3522

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3548;   -- E3548

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3549;   -- E3549

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3550;   -- E3550

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3551;   -- E3551

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7387;   -- E3478

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7392;   -- E3491

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7394;   -- E3492

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7426;   -- E3521

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7428;   -- E3522

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7457;   -- E3548

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7459;   -- E3549

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7461;   -- E3550

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7463;   -- E3551

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '05', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'ls', 'E3478', 101, 'CONTROLE E3478: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3478), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3478) is true
union all
select now(), 'ls', 'E3478', 102, 'CONTROLE E3478: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3478), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3478) is true
union all
select now(), 'ls', 'E3491', 101, 'CONTROLE E3491: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3491), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3491) is true
union all
select now(), 'ls', 'E3491', 102, 'CONTROLE E3491: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3491), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3491) is true
union all
select now(), 'ls', 'E3492', 101, 'CONTROLE E3492: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3492), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3492) is true
union all
select now(), 'ls', 'E3492', 102, 'CONTROLE E3492: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3492), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3492) is true
union all
select now(), 'ls', 'E3521', 101, 'CONTROLE E3521: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3521), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3521) is true
union all
select now(), 'ls', 'E3521', 102, 'CONTROLE E3521: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3521), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3521) is true
union all
select now(), 'ls', 'E3522', 101, 'CONTROLE E3522: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3522), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3522) is true
union all
select now(), 'ls', 'E3522', 102, 'CONTROLE E3522: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3522), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3522) is true
union all
select now(), 'ls', 'E3548', 101, 'CONTROLE E3548: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3548), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3548) is true
union all
select now(), 'ls', 'E3548', 102, 'CONTROLE E3548: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3548), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3548) is true
union all
select now(), 'ls', 'E3549', 101, 'CONTROLE E3549: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3549), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3549) is true
union all
select now(), 'ls', 'E3549', 102, 'CONTROLE E3549: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3549), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3549) is true
union all
select now(), 'ls', 'E3550', 101, 'CONTROLE E3550: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3550), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3550) is true
union all
select now(), 'ls', 'E3550', 102, 'CONTROLE E3550: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3550), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3550) is true
union all
select now(), 'ls', 'E3551', 101, 'CONTROLE E3551: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3551), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3551) is true
union all
select now(), 'ls', 'E3551', 102, 'CONTROLE E3551: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3551), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 3551) is true
union all
select now(), 'ls', 'E3478', 101, 'CONTROLE S7387: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7387), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7387) is true
union all
select now(), 'ls', 'E3478', 102, 'CONTROLE S7387: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7387), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7387) is true
union all
select now(), 'ls', 'E3491', 101, 'CONTROLE S7392: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7392), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7392) is true
union all
select now(), 'ls', 'E3491', 102, 'CONTROLE S7392: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7392), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7392) is true
union all
select now(), 'ls', 'E3492', 101, 'CONTROLE S7394: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7394), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7394) is true
union all
select now(), 'ls', 'E3492', 102, 'CONTROLE S7394: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7394), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7394) is true
union all
select now(), 'ls', 'E3521', 101, 'CONTROLE S7426: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7426), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7426) is true
union all
select now(), 'ls', 'E3521', 102, 'CONTROLE S7426: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7426), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7426) is true
union all
select now(), 'ls', 'E3522', 101, 'CONTROLE S7428: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7428), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7428) is true
union all
select now(), 'ls', 'E3522', 102, 'CONTROLE S7428: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7428), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7428) is true
union all
select now(), 'ls', 'E3548', 101, 'CONTROLE S7457: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7457), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7457) is true
union all
select now(), 'ls', 'E3548', 102, 'CONTROLE S7457: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7457), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7457) is true
union all
select now(), 'ls', 'E3549', 101, 'CONTROLE S7459: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7459), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7459) is true
union all
select now(), 'ls', 'E3549', 102, 'CONTROLE S7459: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7459), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7459) is true
union all
select now(), 'ls', 'E3550', 101, 'CONTROLE S7461: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7461), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7461) is true
union all
select now(), 'ls', 'E3550', 102, 'CONTROLE S7461: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7461), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7461) is true
union all
select now(), 'ls', 'E3551', 101, 'CONTROLE S7463: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7463), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7463) is true
union all
select now(), 'ls', 'E3551', 102, 'CONTROLE S7463: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7463), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '05' and b.backup_at = now() where x.id = 7463) is true
union all
select now(), 'ls', 'E3478', 105, 'CONTROLE S7388 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7388) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7388)
union all
select now(), 'ls', 'E3491', 105, 'CONTROLE S7393 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7393) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7393)
union all
select now(), 'ls', 'E3492', 105, 'CONTROLE S7395 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7395) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7395)
union all
select now(), 'ls', 'E3521', 105, 'CONTROLE S7427 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7427) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7427)
union all
select now(), 'ls', 'E3522', 105, 'CONTROLE S7429 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7429) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7429)
union all
select now(), 'ls', 'E3548', 105, 'CONTROLE S7458 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7458) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7458)
union all
select now(), 'ls', 'E3549', 105, 'CONTROLE S7460 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7460) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7460)
union all
select now(), 'ls', 'E3550', 105, 'CONTROLE S7462 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7462) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7462)
union all
select now(), 'ls', 'E3551', 105, 'CONTROLE S7464 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7464) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7464)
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
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 05):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'ls' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'ls')
-- order by groep, nr;
