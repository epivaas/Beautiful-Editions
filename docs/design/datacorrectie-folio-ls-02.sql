-- =====================================================================================================
-- Datacorrectie The Folio Society, Letterpress Shakespeare, portie 02 van 05: 10 edities, 10 nieuwe Lettered.
-- Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.
--
-- Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase
-- false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",
-- lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het
-- begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.
--
--   E2984 Hamlet
--   E3003 King Lear
--   E3011 Macbeth
--   E3038 The Tragedy of Othello, the Moor of Veni
--   E3063 A Midsummer Night's Dream
--   E3072 As You Like It
--   E3110 Antony and Cleopatra
--   E3111 Julius Caesar
--   E3125 Coriolanus
--   E3132 Titus Andronicus
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/2984 (Numbered Edition en Lettered Edition, geen standard-kaart, geen printings).
--   Terugzetten: datacorrectie-folio-ls-02-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E2984: E2984 is_limited_edition true → false; slipcase true → false; clamshell false → true; notes The letterpress Shakespeare, Hamlet: dark red two-volume … → The letterpress Shakespeare, Hamlet: dark red two-volume …
--   E3003: E3003 is_limited_edition true → false; slipcase true → false; clamshell false → true; notes The letterpress Shakespeare, King Lear: dark red two-volu… → The letterpress Shakespeare, King Lear: dark red two-volu…
--   E3011: E3011 is_limited_edition true → false; slipcase true → false; clamshell false → true; notes The letterpress Shakespeare, Macbeth: dark red two-volume… → The letterpress Shakespeare, Macbeth: dark red two-volume…
--   E3038: E3038 is_limited_edition true → false; slipcase true → false; clamshell false → true; notes The letterpress Shakespeare, Othello: dark red two-volume… → The letterpress Shakespeare, Othello: dark red two-volume…
--   E3063: E3063 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3072: E3072 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3110: E3110 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3111: E3111 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3125: E3125 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3132: E3132 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E2984: S6732 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 3750; impression_label Vol. [1], limited letterpress edition: quarter dark red N… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…; size_dimensions leeg → 355 × 255 × 23 mm; binding_type leeg → Quarter goatskin leather; typeface leeg → Baskerville; clamshell false → true
--   E3003: S6748 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 3750; impression_label Vol. [1], limited letterpress edition: quarter dark red N… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…; size_dimensions leeg → 355 × 255 × 21 mm; binding_type leeg → Quarter goatskin leather; typeface leeg → Baskerville; clamshell false → true
--   E3011: S6761 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 3750; impression_label Vol. [1], limited letterpress edition: quarter dark red N… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…; size_dimensions leeg → 355 × 255 × 19 mm; binding_type leeg → Quarter goatskin leather; typeface leeg → Baskerville; clamshell false → true
--   E3038: S6786 limited_state_id leeg → 2; name leeg → Numbered Edition; limited_edition_count leeg → 3750; impression_label Vol. [1], limited letterpress edition: quarter dark red N… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…; size_dimensions leeg → 355 × 258 × 21 mm; binding_type leeg → Quarter goatskin leather; typeface leeg → Baskerville; clamshell false → true
--   E3063: S6868 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3072: S6877 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3110: S6940 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3111: S6942 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3125: S6957 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3132: S6963 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E2984: nieuwe subeditie 1358.2 Lettered Edition (25)
--   E3003: nieuwe subeditie 1377.2 Lettered Edition (25)
--   E3011: nieuwe subeditie 1385.2 Lettered Edition (25)
--   E3038: nieuwe subeditie 1412.2 Lettered Edition (25)
--   E3063: nieuwe subeditie 1437.2 Lettered Edition (25)
--   E3072: nieuwe subeditie 1446.2 Lettered Edition (25)
--   E3110: nieuwe subeditie 1484.2 Lettered Edition (25)
--   E3111: nieuwe subeditie 1485.2 Lettered Edition (25)
--   E3125: nieuwe subeditie 1499.2 Lettered Edition (25)
--   E3132: nieuwe subeditie 1506.2 Lettered Edition (25)
--   E2984: S6733 (1358.2) weg
--   E3003: S6749 (1377.2) weg
--   E3011: S6762 (1385.2) weg
--   E3038: S6787 (1412.2) weg
--   E3063: S6869 (1437.2) weg
--   E3072: S6878 (1446.2) weg
--   E3110: S6941 (1484.2) weg
--   E3111: S6943 (1485.2) weg
--   E3125: S6958 (1499.2) weg
--   E3132: S6964 (1506.2) weg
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
  if exists (select 1 from public.datacorrectie_fs_ls_log where portie = '02') then
    raise exception 'Portie 02 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 2984) then
    fouten := fouten || E'\n' || 'E2984: E2984 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 2984) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 2984) is distinct from ($nt$1358$nt$)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 catalogue_number: verwacht 1358, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 2984) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 2984) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 2984) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 2984) is distinct from ($nt$The letterpress Shakespeare, Hamlet: dark red two-volume clamshell box, leather spine-label. Vol. [1]: edited by G.R. Hibbard, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 1987. A small number of members opted for a slip case instead of the clamshell box, an option offered throughout the Letterpress Shakespeare series. Vol. [2]: a special-binding trade edition to accompany the Letterpress Shakespeare, printed by the Saint Edmundsbury Press, full dark red buckram with paper label on front board, inserted in a recess beneath the first volume; available to purchase separately from 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'E2984: E2984 notes: verwacht The letterpress Shakespeare, Hamlet: dark red two-volume …, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3003) then
    fouten := fouten || E'\n' || 'E3003: E3003 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3003) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3003) is distinct from ($nt$1377$nt$)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 catalogue_number: verwacht 1377, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3003) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3003) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3003) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3003) is distinct from ($nt$The letterpress Shakespeare, King Lear: dark red two-volume clamshell box. Vol. [1]: edited by Stanley Wells on the basis of a text prepared by Gary Taylor, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 2000. Vol. [2]: accompanying trade-binding volume 'the history of King Lear', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'E3003: E3003 notes: verwacht The letterpress Shakespeare, King Lear: dark red two-volu…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3011) then
    fouten := fouten || E'\n' || 'E3011: E3011 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3011) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3011) is distinct from ($nt$1385$nt$)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 catalogue_number: verwacht 1385, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3011) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3011) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3011) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3011) is distinct from ($nt$The letterpress Shakespeare, Macbeth: dark red two-volume clamshell box. Vol. [1]: edited by Nicholas Brooke, typeset by Gloucester Typesetting Services, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by the Clarendon Press in 1990. Vol. [2]: accompanying trade-binding volume 'the tragedy of Macbeth', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'E3011: E3011 notes: verwacht The letterpress Shakespeare, Macbeth: dark red two-volume…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3038) then
    fouten := fouten || E'\n' || 'E3038: E3038 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3038) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3038) is distinct from ($nt$1412$nt$)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 catalogue_number: verwacht 1412, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3038) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3038) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3038) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3038) is distinct from ($nt$The letterpress Shakespeare, Othello: dark red two-volume clamshell box. Vol. [1]: edited by Michael Neill, typeset by Gloucester Typesetting Services and Offizin Haag-Drugulin, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by Oxford University Press in 2006. Vol. [2]: accompanying trade-binding volume 'Othello, the Moor of Venice', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'E3038: E3038 notes: verwacht The letterpress Shakespeare, Othello: dark red two-volume…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3063) then
    fouten := fouten || E'\n' || 'E3063: E3063 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3063) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3063: E3063 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3063) is distinct from ($nt$1437.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3063: E3063 catalogue_number: verwacht 1437.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3063) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3063: E3063 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3063) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3063: E3063 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3072) then
    fouten := fouten || E'\n' || 'E3072: E3072 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3072) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3072: E3072 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3072) is distinct from ($nt$1446.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3072: E3072 catalogue_number: verwacht 1446.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3072) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3072: E3072 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3072) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3072: E3072 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3110) then
    fouten := fouten || E'\n' || 'E3110: E3110 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3110) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3110: E3110 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3110) is distinct from ($nt$1484.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3110: E3110 catalogue_number: verwacht 1484.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3110) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3110: E3110 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3110) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3110: E3110 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3111) then
    fouten := fouten || E'\n' || 'E3111: E3111 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3111) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3111: E3111 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3111) is distinct from ($nt$1485.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3111: E3111 catalogue_number: verwacht 1485.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3111) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3111: E3111 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3111) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3111: E3111 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3125) then
    fouten := fouten || E'\n' || 'E3125: E3125 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3125) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3125: E3125 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3125) is distinct from ($nt$1499.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3125: E3125 catalogue_number: verwacht 1499.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3125) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3125: E3125 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3125) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3125: E3125 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3132) then
    fouten := fouten || E'\n' || 'E3132: E3132 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3132) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3132: E3132 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3132) is distinct from ($nt$1506.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3132: E3132 catalogue_number: verwacht 1506.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3132) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3132: E3132 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3132) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3132: E3132 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6732) then
    fouten := fouten || E'\n' || 'E2984: S6732 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6732) is distinct from (2984)::text then
      fouten := fouten || E'\n' || 'E2984: S6732 edition_id: verwacht 2984, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$1358.1$nt$)::text then
      fouten := fouten || E'\n' || 'E2984: S6732 catalogue_number: verwacht 1358.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6732) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2984: S6732 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Vol. [1], limited letterpress edition: quarter dark red Nigerian goatskin leather, marbled paper boards by Ann Muir, top edge gilt; limited to 3750 numbered copies plus 25 lettered copies not for sale.$nt$)::text then
      fouten := fouten || E'\n' || 'E2984: S6732 impression_label: verwacht Vol. [1], limited letterpress edition: quarter dark red N…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6732) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2984: S6732 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6732) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2984: S6732 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6748) then
    fouten := fouten || E'\n' || 'E3003: S6748 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6748) is distinct from (3003)::text then
      fouten := fouten || E'\n' || 'E3003: S6748 edition_id: verwacht 3003, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$1377.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3003: S6748 catalogue_number: verwacht 1377.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6748) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3003: S6748 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Vol. [1], limited letterpress edition: quarter dark red Nigerian goatskin leather, marbled paper boards by Ann Muir, top edge gilt; limited to 3750 numbered copies plus 25 lettered copies not for sale.$nt$)::text then
      fouten := fouten || E'\n' || 'E3003: S6748 impression_label: verwacht Vol. [1], limited letterpress edition: quarter dark red N…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6748) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3003: S6748 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6748) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3003: S6748 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6761) then
    fouten := fouten || E'\n' || 'E3011: S6761 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6761) is distinct from (3011)::text then
      fouten := fouten || E'\n' || 'E3011: S6761 edition_id: verwacht 3011, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$1385.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3011: S6761 catalogue_number: verwacht 1385.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6761) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3011: S6761 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Vol. [1], limited letterpress edition: quarter dark red Nigerian goatskin leather, marbled paper boards by Ann Muir, top edge gilt; limited to 3750 numbered copies plus 25 lettered copies not for sale.$nt$)::text then
      fouten := fouten || E'\n' || 'E3011: S6761 impression_label: verwacht Vol. [1], limited letterpress edition: quarter dark red N…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6761) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3011: S6761 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6761) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3011: S6761 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6786) then
    fouten := fouten || E'\n' || 'E3038: S6786 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6786) is distinct from (3038)::text then
      fouten := fouten || E'\n' || 'E3038: S6786 edition_id: verwacht 3038, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$1412.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3038: S6786 catalogue_number: verwacht 1412.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6786) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3038: S6786 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Vol. [1], limited letterpress edition: quarter dark red Nigerian goatskin leather, marbled paper boards by Ann Muir, top edge gilt; limited to 3750 numbered copies plus 25 lettered copies not for sale.$nt$)::text then
      fouten := fouten || E'\n' || 'E3038: S6786 impression_label: verwacht Vol. [1], limited letterpress edition: quarter dark red N…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6786) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3038: S6786 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6786) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3038: S6786 clamshell: verwacht false, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6868) then
    fouten := fouten || E'\n' || 'E3063: S6868 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6868) is distinct from (3063)::text then
      fouten := fouten || E'\n' || 'E3063: S6868 edition_id: verwacht 3063, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6868) is distinct from ($nt$1437.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3063: S6868 catalogue_number: verwacht 1437.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6868) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3063: S6868 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6868) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3063: S6868 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6868) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3063: S6868 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6868) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3063: S6868 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6868) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3063: S6868 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6877) then
    fouten := fouten || E'\n' || 'E3072: S6877 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6877) is distinct from (3072)::text then
      fouten := fouten || E'\n' || 'E3072: S6877 edition_id: verwacht 3072, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6877) is distinct from ($nt$1446.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3072: S6877 catalogue_number: verwacht 1446.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6877) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3072: S6877 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6877) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3072: S6877 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6877) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3072: S6877 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6877) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3072: S6877 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6877) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3072: S6877 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6940) then
    fouten := fouten || E'\n' || 'E3110: S6940 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6940) is distinct from (3110)::text then
      fouten := fouten || E'\n' || 'E3110: S6940 edition_id: verwacht 3110, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6940) is distinct from ($nt$1484.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3110: S6940 catalogue_number: verwacht 1484.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6940) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3110: S6940 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6940) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3110: S6940 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6940) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3110: S6940 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6940) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3110: S6940 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6940) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3110: S6940 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6942) then
    fouten := fouten || E'\n' || 'E3111: S6942 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6942) is distinct from (3111)::text then
      fouten := fouten || E'\n' || 'E3111: S6942 edition_id: verwacht 3111, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6942) is distinct from ($nt$1485.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3111: S6942 catalogue_number: verwacht 1485.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6942) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3111: S6942 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6942) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3111: S6942 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6942) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3111: S6942 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6942) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3111: S6942 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6942) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3111: S6942 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6957) then
    fouten := fouten || E'\n' || 'E3125: S6957 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6957) is distinct from (3125)::text then
      fouten := fouten || E'\n' || 'E3125: S6957 edition_id: verwacht 3125, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6957) is distinct from ($nt$1499.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3125: S6957 catalogue_number: verwacht 1499.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6957) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3125: S6957 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6957) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3125: S6957 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6957) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3125: S6957 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6957) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3125: S6957 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6957) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3125: S6957 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6963) then
    fouten := fouten || E'\n' || 'E3132: S6963 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6963) is distinct from (3132)::text then
      fouten := fouten || E'\n' || 'E3132: S6963 edition_id: verwacht 3132, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6963) is distinct from ($nt$1506.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3132: S6963 catalogue_number: verwacht 1506.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6963) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3132: S6963 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6963) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3132: S6963 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6963) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3132: S6963 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6963) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3132: S6963 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6963) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3132: S6963 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6733) then
    fouten := fouten || E'\n' || 'E2984: S6733 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6733) is distinct from (2984)::text then
      fouten := fouten || E'\n' || 'E2984: S6733 (gaat weg) edition_id: verwacht 2984, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6733), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6733) is distinct from ($nt$1358.2$nt$)::text then
      fouten := fouten || E'\n' || 'E2984: S6733 (gaat weg) catalogue_number: verwacht 1358.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6733), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6733) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2984: S6733 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6733), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6749) then
    fouten := fouten || E'\n' || 'E3003: S6749 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6749) is distinct from (3003)::text then
      fouten := fouten || E'\n' || 'E3003: S6749 (gaat weg) edition_id: verwacht 3003, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6749), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6749) is distinct from ($nt$1377.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3003: S6749 (gaat weg) catalogue_number: verwacht 1377.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6749), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6749) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3003: S6749 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6749), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6762) then
    fouten := fouten || E'\n' || 'E3011: S6762 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6762) is distinct from (3011)::text then
      fouten := fouten || E'\n' || 'E3011: S6762 (gaat weg) edition_id: verwacht 3011, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6762), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6762) is distinct from ($nt$1385.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3011: S6762 (gaat weg) catalogue_number: verwacht 1385.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6762), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6762) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3011: S6762 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6762), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6787) then
    fouten := fouten || E'\n' || 'E3038: S6787 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6787) is distinct from (3038)::text then
      fouten := fouten || E'\n' || 'E3038: S6787 (gaat weg) edition_id: verwacht 3038, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6787), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6787) is distinct from ($nt$1412.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3038: S6787 (gaat weg) catalogue_number: verwacht 1412.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6787), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6787) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3038: S6787 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6787), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6869) then
    fouten := fouten || E'\n' || 'E3063: S6869 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6869) is distinct from (3063)::text then
      fouten := fouten || E'\n' || 'E3063: S6869 (gaat weg) edition_id: verwacht 3063, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6869), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6869) is distinct from ($nt$1437.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3063: S6869 (gaat weg) catalogue_number: verwacht 1437.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6869), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6869) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3063: S6869 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6869), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6878) then
    fouten := fouten || E'\n' || 'E3072: S6878 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6878) is distinct from (3072)::text then
      fouten := fouten || E'\n' || 'E3072: S6878 (gaat weg) edition_id: verwacht 3072, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6878), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6878) is distinct from ($nt$1446.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3072: S6878 (gaat weg) catalogue_number: verwacht 1446.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6878), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6878) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3072: S6878 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6878), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6941) then
    fouten := fouten || E'\n' || 'E3110: S6941 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6941) is distinct from (3110)::text then
      fouten := fouten || E'\n' || 'E3110: S6941 (gaat weg) edition_id: verwacht 3110, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6941), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6941) is distinct from ($nt$1484.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3110: S6941 (gaat weg) catalogue_number: verwacht 1484.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6941), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6941) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3110: S6941 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6941), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6943) then
    fouten := fouten || E'\n' || 'E3111: S6943 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6943) is distinct from (3111)::text then
      fouten := fouten || E'\n' || 'E3111: S6943 (gaat weg) edition_id: verwacht 3111, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6943), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6943) is distinct from ($nt$1485.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3111: S6943 (gaat weg) catalogue_number: verwacht 1485.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6943), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6943) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3111: S6943 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6943), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6958) then
    fouten := fouten || E'\n' || 'E3125: S6958 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6958) is distinct from (3125)::text then
      fouten := fouten || E'\n' || 'E3125: S6958 (gaat weg) edition_id: verwacht 3125, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6958), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6958) is distinct from ($nt$1499.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3125: S6958 (gaat weg) catalogue_number: verwacht 1499.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6958), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6958) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3125: S6958 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6958), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6964) then
    fouten := fouten || E'\n' || 'E3132: S6964 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6964) is distinct from (3132)::text then
      fouten := fouten || E'\n' || 'E3132: S6964 (gaat weg) edition_id: verwacht 3132, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6964), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6964) is distinct from ($nt$1506.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3132: S6964 (gaat weg) catalogue_number: verwacht 1506.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6964), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6964) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3132: S6964 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6964), 60), 'leeg');
    end if;
  end if;

  if exists (select 1 from public.photos where sub_edition_id = 6733) then
    fouten := fouten || E'\n' || 'E2984: S6733 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6749) then
    fouten := fouten || E'\n' || 'E3003: S6749 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6762) then
    fouten := fouten || E'\n' || 'E3011: S6762 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6787) then
    fouten := fouten || E'\n' || 'E3038: S6787 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6869) then
    fouten := fouten || E'\n' || 'E3063: S6869 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6878) then
    fouten := fouten || E'\n' || 'E3072: S6878 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6941) then
    fouten := fouten || E'\n' || 'E3110: S6941 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6943) then
    fouten := fouten || E'\n' || 'E3111: S6943 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6958) then
    fouten := fouten || E'\n' || 'E3125: S6958 (gaat weg) heeft foto''s';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6964) then
    fouten := fouten || E'\n' || 'E3132: S6964 (gaat weg) heeft foto''s';
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1358.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1358.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E2984: nummer 1358.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1377.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1377.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3003: nummer 1377.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1385.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1385.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3011: nummer 1385.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1412.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1412.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3038: nummer 1412.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1437.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1437.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3063: nummer 1437.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1446.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1446.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3072: nummer 1446.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1484.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1484.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3110: nummer 1484.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1485.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1485.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3111: nummer 1485.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1499.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1499.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3125: nummer 1499.2 is al in gebruik: ' || bezet;
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1506.2$nt$::text), '\.0$', '') and s.id not in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1506.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3132: nummer 1506.2 is al in gebruik: ' || bezet;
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
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964];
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
select now(), '02', 'ls', e from public.editions e where e.id in (2984, 3003, 3011, 3038, 3063, 3072, 3110, 3111, 3125, 3132);
insert into public.datacorrectie_fs_ls_backup_subs (backup_at, portie, groep, r)
select now(), '02', 'ls', s from public.sub_editions s where s.id in (6732, 6748, 6761, 6786, 6868, 6877, 6940, 6942, 6957, 6963, 6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964);


insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '02', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964);

update public.editions set is_limited_edition = false,
    slipcase = false,
    clamshell = true,
    notes = $nt$The letterpress Shakespeare, Hamlet: dark red two-volume clamshell box, leather spine-label. Vol. [1]: edited by G.R. Hibbard, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 1987. A small number of members opted for a slip case instead of the clamshell box, an option offered throughout the Letterpress Shakespeare series. Vol. [2]: a special-binding trade edition to accompany the Letterpress Shakespeare, printed by the Saint Edmundsbury Press, full dark red buckram with paper label on front board, inserted in a recess beneath the first volume; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 30 mm (Folio 78).$nt$
where id = 2984;   -- E2984

update public.editions set is_limited_edition = false,
    slipcase = false,
    clamshell = true,
    notes = $nt$The letterpress Shakespeare, King Lear: dark red two-volume clamshell box. Vol. [1]: edited by Stanley Wells on the basis of a text prepared by Gary Taylor, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 2000. Vol. [2]: accompanying trade-binding volume 'the history of King Lear', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 31 mm (Folio 78).$nt$
where id = 3003;   -- E3003

update public.editions set is_limited_edition = false,
    slipcase = false,
    clamshell = true,
    notes = $nt$The letterpress Shakespeare, Macbeth: dark red two-volume clamshell box. Vol. [1]: edited by Nicholas Brooke, typeset by Gloucester Typesetting Services, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by the Clarendon Press in 1990. Vol. [2]: accompanying trade-binding volume 'the tragedy of Macbeth', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 26 mm (Folio 78).$nt$
where id = 3011;   -- E3011

update public.editions set is_limited_edition = false,
    slipcase = false,
    clamshell = true,
    notes = $nt$The letterpress Shakespeare, Othello: dark red two-volume clamshell box. Vol. [1]: edited by Michael Neill, typeset by Gloucester Typesetting Services and Offizin Haag-Drugulin, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by Oxford University Press in 2006. Vol. [2]: accompanying trade-binding volume 'Othello, the Moor of Venice', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 31 mm (Folio 78).$nt$
where id = 3038;   -- E3038

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3063;   -- E3063

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3072;   -- E3072

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3110;   -- E3110

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3111;   -- E3111

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3125;   -- E3125

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3132;   -- E3132

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 3750,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 255 × 23 mm$nt$,
    binding_type = $nt$Quarter goatskin leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 6732;   -- E2984

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 3750,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 255 × 21 mm$nt$,
    binding_type = $nt$Quarter goatskin leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 6748;   -- E3003

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 3750,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 255 × 19 mm$nt$,
    binding_type = $nt$Quarter goatskin leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 6761;   -- E3011

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    limited_edition_count = 3750,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$,
    size_dimensions = $nt$355 × 258 × 21 mm$nt$,
    binding_type = $nt$Quarter goatskin leather$nt$,
    typeface = $nt$Baskerville$nt$,
    clamshell = true
where id = 6786;   -- E3038

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6868;   -- E3063

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6877;   -- E3072

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6940;   -- E3110

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6942;   -- E3111

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6957;   -- E3125

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6963;   -- E3132

-- E2984: nieuwe subeditie E2984-lettered (1358.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (2984, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1358.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E2984-lettered', 'sub_editions', id, 'E2984' from x;

-- E3003: nieuwe subeditie E3003-lettered (1377.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3003, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1377.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3003-lettered', 'sub_editions', id, 'E3003' from x;

-- E3011: nieuwe subeditie E3011-lettered (1385.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3011, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1385.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3011-lettered', 'sub_editions', id, 'E3011' from x;

-- E3038: nieuwe subeditie E3038-lettered (1412.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3038, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1412.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3038-lettered', 'sub_editions', id, 'E3038' from x;

-- E3063: nieuwe subeditie E3063-lettered (1437.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3063, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1437.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3063-lettered', 'sub_editions', id, 'E3063' from x;

-- E3072: nieuwe subeditie E3072-lettered (1446.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3072, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1446.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3072-lettered', 'sub_editions', id, 'E3072' from x;

-- E3110: nieuwe subeditie E3110-lettered (1484.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3110, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1484.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3110-lettered', 'sub_editions', id, 'E3110' from x;

-- E3111: nieuwe subeditie E3111-lettered (1485.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3111, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1485.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3111-lettered', 'sub_editions', id, 'E3111' from x;

-- E3125: nieuwe subeditie E3125-lettered (1499.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3125, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1499.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3125-lettered', 'sub_editions', id, 'E3125' from x;

-- E3132: nieuwe subeditie E3132-lettered (1506.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3132, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1506.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3132-lettered', 'sub_editions', id, 'E3132' from x;

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '02', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'ls', 'E2984', 101, 'CONTROLE E2984: is_limited_edition, slipcase, clamshell, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Hamlet: dark red two-volume clamshell box, leather spine-label. Vol. [1]: edited by G.R. Hibbard, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 1987. A small number of members opted for a slip case instead of the clamshell box, an option offered throughout the Letterpress Shakespeare series. Vol. [2]: a special-binding trade edition to accompany the Letterpress Shakespeare, printed by the Saint Edmundsbury Press, full dark red buckram with paper label on front board, inserted in a recess beneath the first volume; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 30 mm (Folio 78).$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = 2984), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Hamlet: dark red two-volume clamshell box, leather spine-label. Vol. [1]: edited by G.R. Hibbard, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 1987. A small number of members opted for a slip case instead of the clamshell box, an option offered throughout the Letterpress Shakespeare series. Vol. [2]: a special-binding trade edition to accompany the Letterpress Shakespeare, printed by the Saint Edmundsbury Press, full dark red buckram with paper label on front board, inserted in a recess beneath the first volume; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 30 mm (Folio 78).$nt$)::text then 'notes' end) = '' from public.editions x where x.id = 2984) is true
union all
select now(), 'ls', 'E2984', 102, 'CONTROLE E2984: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 2984), (select (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 2984) is true
union all
select now(), 'ls', 'E3003', 101, 'CONTROLE E3003: is_limited_edition, slipcase, clamshell, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, King Lear: dark red two-volume clamshell box. Vol. [1]: edited by Stanley Wells on the basis of a text prepared by Gary Taylor, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 2000. Vol. [2]: accompanying trade-binding volume 'the history of King Lear', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 31 mm (Folio 78).$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = 3003), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, King Lear: dark red two-volume clamshell box. Vol. [1]: edited by Stanley Wells on the basis of a text prepared by Gary Taylor, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 2000. Vol. [2]: accompanying trade-binding volume 'the history of King Lear', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 31 mm (Folio 78).$nt$)::text then 'notes' end) = '' from public.editions x where x.id = 3003) is true
union all
select now(), 'ls', 'E3003', 102, 'CONTROLE E3003: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3003), (select (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3003) is true
union all
select now(), 'ls', 'E3011', 101, 'CONTROLE E3011: is_limited_edition, slipcase, clamshell, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Macbeth: dark red two-volume clamshell box. Vol. [1]: edited by Nicholas Brooke, typeset by Gloucester Typesetting Services, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by the Clarendon Press in 1990. Vol. [2]: accompanying trade-binding volume 'the tragedy of Macbeth', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 26 mm (Folio 78).$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = 3011), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Macbeth: dark red two-volume clamshell box. Vol. [1]: edited by Nicholas Brooke, typeset by Gloucester Typesetting Services, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by the Clarendon Press in 1990. Vol. [2]: accompanying trade-binding volume 'the tragedy of Macbeth', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 26 mm (Folio 78).$nt$)::text then 'notes' end) = '' from public.editions x where x.id = 3011) is true
union all
select now(), 'ls', 'E3011', 102, 'CONTROLE E3011: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3011), (select (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3011) is true
union all
select now(), 'ls', 'E3038', 101, 'CONTROLE E3038: is_limited_edition, slipcase, clamshell, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Othello: dark red two-volume clamshell box. Vol. [1]: edited by Michael Neill, typeset by Gloucester Typesetting Services and Offizin Haag-Drugulin, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by Oxford University Press in 2006. Vol. [2]: accompanying trade-binding volume 'Othello, the Moor of Venice', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 31 mm (Folio 78).$nt$)::text then 'notes' end), ''), 'ok') from public.editions x where x.id = 3038), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end, case when x.notes::text is distinct from ($nt$The letterpress Shakespeare, Othello: dark red two-volume clamshell box. Vol. [1]: edited by Michael Neill, typeset by Gloucester Typesetting Services and Offizin Haag-Drugulin, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by Oxford University Press in 2006. Vol. [2]: accompanying trade-binding volume 'Othello, the Moor of Venice', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 31 mm (Folio 78).$nt$)::text then 'notes' end) = '' from public.editions x where x.id = 3038) is true
union all
select now(), 'ls', 'E3038', 102, 'CONTROLE E3038: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3038), (select (to_jsonb(x) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'slipcase', 'clamshell', 'notes']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3038) is true
union all
select now(), 'ls', 'E3063', 101, 'CONTROLE E3063: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3063), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3063) is true
union all
select now(), 'ls', 'E3063', 102, 'CONTROLE E3063: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3063), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3063) is true
union all
select now(), 'ls', 'E3072', 101, 'CONTROLE E3072: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3072), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3072) is true
union all
select now(), 'ls', 'E3072', 102, 'CONTROLE E3072: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3072), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3072) is true
union all
select now(), 'ls', 'E3110', 101, 'CONTROLE E3110: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3110), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3110) is true
union all
select now(), 'ls', 'E3110', 102, 'CONTROLE E3110: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3110), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3110) is true
union all
select now(), 'ls', 'E3111', 101, 'CONTROLE E3111: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3111), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3111) is true
union all
select now(), 'ls', 'E3111', 102, 'CONTROLE E3111: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3111), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3111) is true
union all
select now(), 'ls', 'E3125', 101, 'CONTROLE E3125: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3125), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3125) is true
union all
select now(), 'ls', 'E3125', 102, 'CONTROLE E3125: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3125), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3125) is true
union all
select now(), 'ls', 'E3132', 101, 'CONTROLE E3132: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3132), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3132) is true
union all
select now(), 'ls', 'E3132', 102, 'CONTROLE E3132: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3132), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 3132) is true
union all
select now(), 'ls', 'E2984', 101, 'CONTROLE S6732: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 23 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 6732), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 23 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 6732) is true
union all
select now(), 'ls', 'E2984', 102, 'CONTROLE S6732: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6732), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6732) is true
union all
select now(), 'ls', 'E3003', 101, 'CONTROLE S6748: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 21 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 6748), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 21 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 6748) is true
union all
select now(), 'ls', 'E3003', 102, 'CONTROLE S6748: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6748), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6748) is true
union all
select now(), 'ls', 'E3011', 101, 'CONTROLE S6761: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 19 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 6761), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 255 × 19 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 6761) is true
union all
select now(), 'ls', 'E3011', 102, 'CONTROLE S6761: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6761), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6761) is true
union all
select now(), 'ls', 'E3038', 101, 'CONTROLE S6786: limited_state_id, name, limited_edition_count, impression_label, notes, size_dimensions, binding_type, typeface, clamshell zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 258 × 21 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = 6786), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (3750)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end, case when x.size_dimensions::text is distinct from ($nt$355 × 258 × 21 mm$nt$)::text then 'size_dimensions' end, case when x.binding_type::text is distinct from ($nt$Quarter goatskin leather$nt$)::text then 'binding_type' end, case when x.typeface::text is distinct from ($nt$Baskerville$nt$)::text then 'typeface' end, case when x.clamshell::text is distinct from (true)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = 6786) is true
union all
select now(), 'ls', 'E3038', 102, 'CONTROLE S6786: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6786), (select (to_jsonb(x) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'limited_edition_count', 'impression_label', 'notes', 'size_dimensions', 'binding_type', 'typeface', 'clamshell']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6786) is true
union all
select now(), 'ls', 'E3063', 101, 'CONTROLE S6868: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6868), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6868) is true
union all
select now(), 'ls', 'E3063', 102, 'CONTROLE S6868: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6868), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6868) is true
union all
select now(), 'ls', 'E3072', 101, 'CONTROLE S6877: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6877), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6877) is true
union all
select now(), 'ls', 'E3072', 102, 'CONTROLE S6877: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6877), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6877) is true
union all
select now(), 'ls', 'E3110', 101, 'CONTROLE S6940: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6940), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6940) is true
union all
select now(), 'ls', 'E3110', 102, 'CONTROLE S6940: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6940), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6940) is true
union all
select now(), 'ls', 'E3111', 101, 'CONTROLE S6942: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6942), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6942) is true
union all
select now(), 'ls', 'E3111', 102, 'CONTROLE S6942: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6942), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6942) is true
union all
select now(), 'ls', 'E3125', 101, 'CONTROLE S6957: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6957), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6957) is true
union all
select now(), 'ls', 'E3125', 102, 'CONTROLE S6957: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6957), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6957) is true
union all
select now(), 'ls', 'E3132', 101, 'CONTROLE S6963: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6963), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6963) is true
union all
select now(), 'ls', 'E3132', 102, 'CONTROLE S6963: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6963), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '02' and b.backup_at = now() where x.id = 6963) is true
union all
select now(), 'ls', 'E2984', 103, 'CONTROLE nieuwe subeditie E2984-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (2984)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1358.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E2984-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (2984)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1358.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E2984-lettered')) is true
union all
select now(), 'ls', 'E3003', 103, 'CONTROLE nieuwe subeditie E3003-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3003)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1377.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3003-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3003)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1377.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3003-lettered')) is true
union all
select now(), 'ls', 'E3011', 103, 'CONTROLE nieuwe subeditie E3011-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3011)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1385.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3011-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3011)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1385.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3011-lettered')) is true
union all
select now(), 'ls', 'E3038', 103, 'CONTROLE nieuwe subeditie E3038-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3038)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1412.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3038-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3038)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1412.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3038-lettered')) is true
union all
select now(), 'ls', 'E3063', 103, 'CONTROLE nieuwe subeditie E3063-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3063)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1437.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3063-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3063)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1437.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3063-lettered')) is true
union all
select now(), 'ls', 'E3072', 103, 'CONTROLE nieuwe subeditie E3072-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3072)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1446.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3072-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3072)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1446.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3072-lettered')) is true
union all
select now(), 'ls', 'E3110', 103, 'CONTROLE nieuwe subeditie E3110-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3110)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1484.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3110-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3110)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1484.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3110-lettered')) is true
union all
select now(), 'ls', 'E3111', 103, 'CONTROLE nieuwe subeditie E3111-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3111)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1485.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3111-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3111)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1485.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3111-lettered')) is true
union all
select now(), 'ls', 'E3125', 103, 'CONTROLE nieuwe subeditie E3125-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3125)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1499.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3125-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3125)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1499.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3125-lettered')) is true
union all
select now(), 'ls', 'E3132', 103, 'CONTROLE nieuwe subeditie E3132-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3132)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1506.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3132-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3132)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1506.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3132-lettered')) is true
union all
select now(), 'ls', 'E2984', 105, 'CONTROLE S6733 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6733) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6733)
union all
select now(), 'ls', 'E3003', 105, 'CONTROLE S6749 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6749) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6749)
union all
select now(), 'ls', 'E3011', 105, 'CONTROLE S6762 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6762) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6762)
union all
select now(), 'ls', 'E3038', 105, 'CONTROLE S6787 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6787) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6787)
union all
select now(), 'ls', 'E3063', 105, 'CONTROLE S6869 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6869) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6869)
union all
select now(), 'ls', 'E3072', 105, 'CONTROLE S6878 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6878) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6878)
union all
select now(), 'ls', 'E3110', 105, 'CONTROLE S6941 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6941) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6941)
union all
select now(), 'ls', 'E3111', 105, 'CONTROLE S6943 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6943) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6943)
union all
select now(), 'ls', 'E3125', 105, 'CONTROLE S6958 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6958) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6958)
union all
select now(), 'ls', 'E3132', 105, 'CONTROLE S6964 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6964) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6964)
union all
select now(), 'ls', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 10 - 10 from fd_totaal_voor t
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
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 02):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'ls' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'ls')
-- order by groep, nr;
