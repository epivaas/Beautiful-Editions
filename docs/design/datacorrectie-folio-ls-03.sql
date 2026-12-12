-- =====================================================================================================
-- Datacorrectie The Folio Society, Letterpress Shakespeare, portie 03 van 05: 9 edities, 1 nieuwe Lettered.
-- Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.
--
-- Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase
-- false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",
-- lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het
-- begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.
--
--   E3180 Sonnets & Poems
--   E3193 Henry IV, Part One
--   E3197 Henry IV, Part Two
--   E3205 Henry V
--   E3212 Richard III
--   E3250 Romeo and Juliet
--   E3265 The Merchant of Venice
--   E3280 Much Ado About Nothing
--   E3281 The Taming of the Shrew
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3180 (Numbered Edition en Lettered Edition, geen standard-kaart, geen printings).
--   Terugzetten: datacorrectie-folio-ls-03-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E3180: E3180 is_limited_edition true → false
--   E3193: E3193 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3197: E3197 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3205: E3205 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3212: E3212 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3250: E3250 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3265: E3265 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3280: E3280 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3281: E3281 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E3180: S7053 limited_state_id 8 → 2; name leeg → Numbered Edition; limited_edition_count leeg → 1980; impression_label 2009 limited edition: letterpress volume in a dark blue t… → Limited to 1980 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3193: S7066 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2009 limited edition: letterpress volume in a dark blue t… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3197: S7071 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2009 limited edition: letterpress volume in a dark blue t… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3205: S7090 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2009 limited edition: letterpress volume in a dark blue t… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3212: S7106 limited_state_id 8 → 2; name leeg → Numbered Edition; impression_label 2009 limited edition: letterpress volume in a dark blue t… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3250: S7166 name leeg → Numbered Edition; impression_label 2010 letterpress edition, limited to 1000 numbered copies… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3265: S7183 name leeg → Numbered Edition; impression_label 2010 letterpress edition, limited to 1000 numbered copies… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3280: S7197 name leeg → Numbered Edition; impression_label 2010 letterpress edition, limited to 1000 numbered copies… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3281: S7199 name leeg → Numbered Edition; impression_label 2010 letterpress edition, limited to 1000 numbered copies… → Limited to 1000 numbered copies; notes leeg → The leaf following the title-page reads in part ‘Only 100…
--   E3180: nieuwe subeditie 1552.2 Lettered Edition (20)
--   E3180: S7054 (1552.2) weg
--   E3193: S7067 (1565.2) weg
--   E3197: S7072 (1569.2) weg
--   E3205: S7091 (1577.2) weg
--   E3212: S7107 (1584.2) weg
--   E3250: S7167 (1621.2) weg
--   E3265: S7184 (1635.2) weg
--   E3280: S7198 (1650.2) weg
--   E3281: S7200 (1651.2) weg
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
  if exists (select 1 from public.datacorrectie_fs_ls_log where portie = '03') then
    raise exception 'Portie 03 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3180) then
    fouten := fouten || E'\n' || 'E3180: E3180 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3180) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3180: E3180 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3180), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3180) is distinct from ($nt$1552$nt$)::text then
      fouten := fouten || E'\n' || 'E3180: E3180 catalogue_number: verwacht 1552, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3180), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3180) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3180: E3180 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3180), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3193) then
    fouten := fouten || E'\n' || 'E3193: E3193 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3193) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3193: E3193 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3193) is distinct from ($nt$1565$nt$)::text then
      fouten := fouten || E'\n' || 'E3193: E3193 catalogue_number: verwacht 1565, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3193) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3193: E3193 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3193) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3193: E3193 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3197) then
    fouten := fouten || E'\n' || 'E3197: E3197 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3197) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3197: E3197 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3197) is distinct from ($nt$1569$nt$)::text then
      fouten := fouten || E'\n' || 'E3197: E3197 catalogue_number: verwacht 1569, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3197) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3197: E3197 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3197) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3197: E3197 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3205) then
    fouten := fouten || E'\n' || 'E3205: E3205 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3205) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3205: E3205 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3205) is distinct from ($nt$1577$nt$)::text then
      fouten := fouten || E'\n' || 'E3205: E3205 catalogue_number: verwacht 1577, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3205) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3205: E3205 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3205) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3205: E3205 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3212) then
    fouten := fouten || E'\n' || 'E3212: E3212 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3212) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3212: E3212 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3212) is distinct from ($nt$1584$nt$)::text then
      fouten := fouten || E'\n' || 'E3212: E3212 catalogue_number: verwacht 1584, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3212) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3212: E3212 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3212) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3212: E3212 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3250) then
    fouten := fouten || E'\n' || 'E3250: E3250 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3250) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3250: E3250 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3250) is distinct from ($nt$1621.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3250: E3250 catalogue_number: verwacht 1621.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3250) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3250: E3250 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3250) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3250: E3250 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3265) then
    fouten := fouten || E'\n' || 'E3265: E3265 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3265) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3265: E3265 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3265) is distinct from ($nt$1635.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3265: E3265 catalogue_number: verwacht 1635.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3265) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3265: E3265 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3265) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3265: E3265 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3280) then
    fouten := fouten || E'\n' || 'E3280: E3280 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3280) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3280: E3280 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3280) is distinct from ($nt$1650.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3280: E3280 catalogue_number: verwacht 1650.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3280) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3280: E3280 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3280) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3280: E3280 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3281) then
    fouten := fouten || E'\n' || 'E3281: E3281 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3281) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3281: E3281 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3281) is distinct from ($nt$1651.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3281: E3281 catalogue_number: verwacht 1651.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3281) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3281: E3281 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3281) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3281: E3281 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7053) then
    fouten := fouten || E'\n' || 'E3180: S7053 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7053) is distinct from (3180)::text then
      fouten := fouten || E'\n' || 'E3180: S7053 edition_id: verwacht 3180, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7053) is distinct from ($nt$1552.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3180: S7053 catalogue_number: verwacht 1552.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7053) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3180: S7053 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7053) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3180: S7053 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7053) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3180: S7053 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7053) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3180: S7053 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7053) is distinct from ($nt$2009 limited edition: letterpress volume in a dark blue two-volume clamshell box, with the Oxford University Press volume in a special binding inserted in a recess in the box$nt$)::text then
      fouten := fouten || E'\n' || 'E3180: S7053 impression_label: verwacht 2009 limited edition: letterpress volume in a dark blue t…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7053) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3180: S7053 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7066) then
    fouten := fouten || E'\n' || 'E3193: S7066 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7066) is distinct from (3193)::text then
      fouten := fouten || E'\n' || 'E3193: S7066 edition_id: verwacht 3193, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7066) is distinct from ($nt$1565.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3193: S7066 catalogue_number: verwacht 1565.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7066) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3193: S7066 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7066) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3193: S7066 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7066) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3193: S7066 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7066) is distinct from ($nt$2009 limited edition: letterpress volume in a dark blue two-volume clamshell box, with the Oxford University Press volume in a special binding inserted in a recess in the box$nt$)::text then
      fouten := fouten || E'\n' || 'E3193: S7066 impression_label: verwacht 2009 limited edition: letterpress volume in a dark blue t…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7066) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3193: S7066 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7071) then
    fouten := fouten || E'\n' || 'E3197: S7071 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7071) is distinct from (3197)::text then
      fouten := fouten || E'\n' || 'E3197: S7071 edition_id: verwacht 3197, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7071) is distinct from ($nt$1569.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3197: S7071 catalogue_number: verwacht 1569.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7071) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3197: S7071 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7071) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3197: S7071 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7071) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3197: S7071 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7071) is distinct from ($nt$2009 limited edition: letterpress volume in a dark blue two-volume clamshell box, with the Oxford University Press volume in a special binding inserted in a recess in the box$nt$)::text then
      fouten := fouten || E'\n' || 'E3197: S7071 impression_label: verwacht 2009 limited edition: letterpress volume in a dark blue t…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7071) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3197: S7071 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7090) then
    fouten := fouten || E'\n' || 'E3205: S7090 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7090) is distinct from (3205)::text then
      fouten := fouten || E'\n' || 'E3205: S7090 edition_id: verwacht 3205, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7090) is distinct from ($nt$1577.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3205: S7090 catalogue_number: verwacht 1577.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7090) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3205: S7090 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7090) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3205: S7090 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7090) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3205: S7090 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7090) is distinct from ($nt$2009 limited edition: letterpress volume in a dark blue two-volume clamshell box, with the Oxford University Press volume in a special binding inserted in a recess in the box$nt$)::text then
      fouten := fouten || E'\n' || 'E3205: S7090 impression_label: verwacht 2009 limited edition: letterpress volume in a dark blue t…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7090) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3205: S7090 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7106) then
    fouten := fouten || E'\n' || 'E3212: S7106 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7106) is distinct from (3212)::text then
      fouten := fouten || E'\n' || 'E3212: S7106 edition_id: verwacht 3212, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7106) is distinct from ($nt$1584.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3212: S7106 catalogue_number: verwacht 1584.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7106) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3212: S7106 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7106) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3212: S7106 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7106) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3212: S7106 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7106) is distinct from ($nt$2009 limited edition: letterpress volume in a dark blue two-volume clamshell box, with the Oxford University Press volume in a special binding inserted in a recess in the box$nt$)::text then
      fouten := fouten || E'\n' || 'E3212: S7106 impression_label: verwacht 2009 limited edition: letterpress volume in a dark blue t…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7106) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3212: S7106 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7166) then
    fouten := fouten || E'\n' || 'E3250: S7166 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7166) is distinct from (3250)::text then
      fouten := fouten || E'\n' || 'E3250: S7166 edition_id: verwacht 3250, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7166) is distinct from ($nt$1621.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3250: S7166 catalogue_number: verwacht 1621.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7166) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3250: S7166 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7166) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3250: S7166 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7166) is distinct from ($nt$2010 letterpress edition, limited to 1000 numbered copies, in a clamshell box with the Oxford University Press commentary volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3250: S7166 impression_label: verwacht 2010 letterpress edition, limited to 1000 numbered copies…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7166) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3250: S7166 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7183) then
    fouten := fouten || E'\n' || 'E3265: S7183 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7183) is distinct from (3265)::text then
      fouten := fouten || E'\n' || 'E3265: S7183 edition_id: verwacht 3265, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7183) is distinct from ($nt$1635.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3265: S7183 catalogue_number: verwacht 1635.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7183) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3265: S7183 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7183) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3265: S7183 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7183) is distinct from ($nt$2010 letterpress edition, limited to 1000 numbered copies, in a clamshell box with the Oxford University Press commentary volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3265: S7183 impression_label: verwacht 2010 letterpress edition, limited to 1000 numbered copies…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7183) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3265: S7183 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7197) then
    fouten := fouten || E'\n' || 'E3280: S7197 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7197) is distinct from (3280)::text then
      fouten := fouten || E'\n' || 'E3280: S7197 edition_id: verwacht 3280, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7197) is distinct from ($nt$1650.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3280: S7197 catalogue_number: verwacht 1650.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7197) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3280: S7197 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7197) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3280: S7197 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7197) is distinct from ($nt$2010 letterpress edition, limited to 1000 numbered copies, in a clamshell box with the Oxford University Press commentary volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3280: S7197 impression_label: verwacht 2010 letterpress edition, limited to 1000 numbered copies…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7197) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3280: S7197 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7199) then
    fouten := fouten || E'\n' || 'E3281: S7199 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7199) is distinct from (3281)::text then
      fouten := fouten || E'\n' || 'E3281: S7199 edition_id: verwacht 3281, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7199) is distinct from ($nt$1651.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3281: S7199 catalogue_number: verwacht 1651.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7199) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3281: S7199 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7199) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3281: S7199 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7199) is distinct from ($nt$2010 letterpress edition, limited to 1000 numbered copies, in a clamshell box with the Oxford University Press commentary volume$nt$)::text then
      fouten := fouten || E'\n' || 'E3281: S7199 impression_label: verwacht 2010 letterpress edition, limited to 1000 numbered copies…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7199) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3281: S7199 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7054) then
    fouten := fouten || E'\n' || 'E3180: S7054 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7054) is distinct from (3180)::text then
      fouten := fouten || E'\n' || 'E3180: S7054 (gaat weg) edition_id: verwacht 3180, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7054), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7054) is distinct from ($nt$1552.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3180: S7054 (gaat weg) catalogue_number: verwacht 1552.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7054), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7054) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3180: S7054 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7054), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7067) then
    fouten := fouten || E'\n' || 'E3193: S7067 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7067) is distinct from (3193)::text then
      fouten := fouten || E'\n' || 'E3193: S7067 (gaat weg) edition_id: verwacht 3193, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7067), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7067) is distinct from ($nt$1565.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3193: S7067 (gaat weg) catalogue_number: verwacht 1565.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7067), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7067) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3193: S7067 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7067), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7072) then
    fouten := fouten || E'\n' || 'E3197: S7072 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7072) is distinct from (3197)::text then
      fouten := fouten || E'\n' || 'E3197: S7072 (gaat weg) edition_id: verwacht 3197, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7072), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7072) is distinct from ($nt$1569.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3197: S7072 (gaat weg) catalogue_number: verwacht 1569.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7072), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7072) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3197: S7072 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7072), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7091) then
    fouten := fouten || E'\n' || 'E3205: S7091 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7091) is distinct from (3205)::text then
      fouten := fouten || E'\n' || 'E3205: S7091 (gaat weg) edition_id: verwacht 3205, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7091), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7091) is distinct from ($nt$1577.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3205: S7091 (gaat weg) catalogue_number: verwacht 1577.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7091), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7091) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3205: S7091 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7091), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7107) then
    fouten := fouten || E'\n' || 'E3212: S7107 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7107) is distinct from (3212)::text then
      fouten := fouten || E'\n' || 'E3212: S7107 (gaat weg) edition_id: verwacht 3212, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7107), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7107) is distinct from ($nt$1584.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3212: S7107 (gaat weg) catalogue_number: verwacht 1584.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7107), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7107) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3212: S7107 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7107), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7167) then
    fouten := fouten || E'\n' || 'E3250: S7167 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7167) is distinct from (3250)::text then
      fouten := fouten || E'\n' || 'E3250: S7167 (gaat weg) edition_id: verwacht 3250, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7167), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7167) is distinct from ($nt$1621.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3250: S7167 (gaat weg) catalogue_number: verwacht 1621.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7167), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7167) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3250: S7167 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7167), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7184) then
    fouten := fouten || E'\n' || 'E3265: S7184 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7184) is distinct from (3265)::text then
      fouten := fouten || E'\n' || 'E3265: S7184 (gaat weg) edition_id: verwacht 3265, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7184), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7184) is distinct from ($nt$1635.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3265: S7184 (gaat weg) catalogue_number: verwacht 1635.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7184), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7184) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3265: S7184 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7184), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7198) then
    fouten := fouten || E'\n' || 'E3280: S7198 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7198) is distinct from (3280)::text then
      fouten := fouten || E'\n' || 'E3280: S7198 (gaat weg) edition_id: verwacht 3280, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7198), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7198) is distinct from ($nt$1650.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3280: S7198 (gaat weg) catalogue_number: verwacht 1650.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7198), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7198) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3280: S7198 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7198), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7200) then
    fouten := fouten || E'\n' || 'E3281: S7200 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7200) is distinct from (3281)::text then
      fouten := fouten || E'\n' || 'E3281: S7200 (gaat weg) edition_id: verwacht 3281, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7200), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7200) is distinct from ($nt$1651.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3281: S7200 (gaat weg) catalogue_number: verwacht 1651.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7200), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7200) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3281: S7200 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7200), 60), 'leeg');
    end if;
  end if;

  if exists (select 1 from public.photos where sub_edition_id = 7054) then
    fouten := fouten || E'\n' || 'E3180: S7054 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7067) then
    fouten := fouten || E'\n' || 'E3193: S7067 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7072) then
    fouten := fouten || E'\n' || 'E3197: S7072 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7091) then
    fouten := fouten || E'\n' || 'E3205: S7091 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7107) then
    fouten := fouten || E'\n' || 'E3212: S7107 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7167) then
    fouten := fouten || E'\n' || 'E3250: S7167 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7184) then
    fouten := fouten || E'\n' || 'E3265: S7184 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7198) then
    fouten := fouten || E'\n' || 'E3280: S7198 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 7200) then
    fouten := fouten || E'\n' || 'E3281: S7200 (gaat weg) heeft foto''s';
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1552.2$nt$::text), '\.0$', '') and s.id not in (7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1552.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3180: nummer 1552.2 is al in gebruik: ' || bezet;
  end if;
  if (select name from public.limited_states where id = 2) is distinct from 'Numbered' then
    fouten := fouten || E'\n' || 'limited_states 2 is niet "Numbered"';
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
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200];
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
select now(), '03', 'ls', e from public.editions e where e.id in (3180, 3193, 3197, 3205, 3212, 3250, 3265, 3280, 3281);
insert into public.datacorrectie_fs_ls_backup_subs (backup_at, portie, groep, r)
select now(), '03', 'ls', s from public.sub_editions s where s.id in (7053, 7066, 7071, 7090, 7106, 7166, 7183, 7197, 7199, 7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200);


insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '03', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200);

update public.editions set is_limited_edition = false
where id = 3180;   -- E3180

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3193;   -- E3193

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3197;   -- E3197

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3205;   -- E3205

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3212;   -- E3212

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3250;   -- E3250

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3265;   -- E3265

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3280;   -- E3280

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3281;   -- E3281

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 1980,
    impression_label = $nt$Limited to 1980 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7053;   -- E3180

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7066;   -- E3193

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7071;   -- E3197

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7090;   -- E3205

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7106;   -- E3212

update public.sub_editions set name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7166;   -- E3250

update public.sub_editions set name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7183;   -- E3265

update public.sub_editions set name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7197;   -- E3280

update public.sub_editions set name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 1000 numbered copies$nt$,
    notes = $nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 7199;   -- E3281

-- E3180: nieuwe subeditie E3180-lettered (1552.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3180, true, 1, $nt$Lettered Edition$nt$, 20, $nt$20 lettered copies not for sale$nt$, $nt$1552.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3180-lettered', 'sub_editions', id, 'E3180' from x;

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '03', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'ls', 'E3180', 101, 'CONTROLE E3180: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 3180), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 3180) is true
union all
select now(), 'ls', 'E3180', 102, 'CONTROLE E3180: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3180), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3180) is true
union all
select now(), 'ls', 'E3193', 101, 'CONTROLE E3193: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3193), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3193) is true
union all
select now(), 'ls', 'E3193', 102, 'CONTROLE E3193: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3193), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3193) is true
union all
select now(), 'ls', 'E3197', 101, 'CONTROLE E3197: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3197), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3197) is true
union all
select now(), 'ls', 'E3197', 102, 'CONTROLE E3197: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3197), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3197) is true
union all
select now(), 'ls', 'E3205', 101, 'CONTROLE E3205: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3205), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3205) is true
union all
select now(), 'ls', 'E3205', 102, 'CONTROLE E3205: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3205), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3205) is true
union all
select now(), 'ls', 'E3212', 101, 'CONTROLE E3212: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3212), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3212) is true
union all
select now(), 'ls', 'E3212', 102, 'CONTROLE E3212: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3212), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3212) is true
union all
select now(), 'ls', 'E3250', 101, 'CONTROLE E3250: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3250), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3250) is true
union all
select now(), 'ls', 'E3250', 102, 'CONTROLE E3250: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3250), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3250) is true
union all
select now(), 'ls', 'E3265', 101, 'CONTROLE E3265: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3265), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3265) is true
union all
select now(), 'ls', 'E3265', 102, 'CONTROLE E3265: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3265), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3265) is true
union all
select now(), 'ls', 'E3280', 101, 'CONTROLE E3280: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3280), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3280) is true
union all
select now(), 'ls', 'E3280', 102, 'CONTROLE E3280: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3280), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3280) is true
union all
select now(), 'ls', 'E3281', 101, 'CONTROLE E3281: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3281), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3281) is true
union all
select now(), 'ls', 'E3281', 102, 'CONTROLE E3281: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3281), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 3281) is true
union all
select now(), 'ls', 'E3180', 101, 'CONTROLE S7053: limited_state_id, name, limited_edition_count, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1980)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1980 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7053), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (1980)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 1980 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7053) is true
union all
select now(), 'ls', 'E3180', 102, 'CONTROLE S7053: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7053), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7053) is true
union all
select now(), 'ls', 'E3193', 101, 'CONTROLE S7066: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7066), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7066) is true
union all
select now(), 'ls', 'E3193', 102, 'CONTROLE S7066: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7066), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7066) is true
union all
select now(), 'ls', 'E3197', 101, 'CONTROLE S7071: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7071), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7071) is true
union all
select now(), 'ls', 'E3197', 102, 'CONTROLE S7071: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7071), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7071) is true
union all
select now(), 'ls', 'E3205', 101, 'CONTROLE S7090: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7090), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7090) is true
union all
select now(), 'ls', 'E3205', 102, 'CONTROLE S7090: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7090), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7090) is true
union all
select now(), 'ls', 'E3212', 101, 'CONTROLE S7106: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7106), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7106) is true
union all
select now(), 'ls', 'E3212', 102, 'CONTROLE S7106: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7106), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7106) is true
union all
select now(), 'ls', 'E3250', 101, 'CONTROLE S7166: name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7166), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7166) is true
union all
select now(), 'ls', 'E3250', 102, 'CONTROLE S7166: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7166), (select (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7166) is true
union all
select now(), 'ls', 'E3265', 101, 'CONTROLE S7183: name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7183), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7183) is true
union all
select now(), 'ls', 'E3265', 102, 'CONTROLE S7183: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7183), (select (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7183) is true
union all
select now(), 'ls', 'E3280', 101, 'CONTROLE S7197: name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7197), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7197) is true
union all
select now(), 'ls', 'E3280', 102, 'CONTROLE S7197: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7197), (select (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7197) is true
union all
select now(), 'ls', 'E3281', 101, 'CONTROLE S7199: name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 7199), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 7199) is true
union all
select now(), 'ls', 'E3281', 102, 'CONTROLE S7199: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7199), (select (to_jsonb(x) - array['name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '03' and b.backup_at = now() where x.id = 7199) is true
union all
select now(), 'ls', 'E3180', 103, 'CONTROLE nieuwe subeditie E3180-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3180)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1552.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3180-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3180)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (20)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$20 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1552.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3180-lettered')) is true
union all
select now(), 'ls', 'E3180', 105, 'CONTROLE S7054 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7054) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7054)
union all
select now(), 'ls', 'E3193', 105, 'CONTROLE S7067 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7067) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7067)
union all
select now(), 'ls', 'E3197', 105, 'CONTROLE S7072 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7072) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7072)
union all
select now(), 'ls', 'E3205', 105, 'CONTROLE S7091 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7091) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7091)
union all
select now(), 'ls', 'E3212', 105, 'CONTROLE S7107 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7107) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7107)
union all
select now(), 'ls', 'E3250', 105, 'CONTROLE S7167 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7167) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7167)
union all
select now(), 'ls', 'E3265', 105, 'CONTROLE S7184 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7184) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7184)
union all
select now(), 'ls', 'E3280', 105, 'CONTROLE S7198 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7198) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7198)
union all
select now(), 'ls', 'E3281', 105, 'CONTROLE S7200 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7200) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7200)
union all
select now(), 'ls', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 1 - 9 from fd_totaal_voor t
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
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 03):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'ls' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'ls')
-- order by groep, nr;
