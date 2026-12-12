-- =====================================================================================================
-- Notes opruimen, tweede ronde (Folio): werkopmerkingen weg uit notes, labels en fysieke velden.
-- Portie 01 van 04: 9 velden. Gegenereerd door scripts/genereer-notes-opruimen-2.mjs uit
-- notes-opruimen-2-voorstel.csv (actie "aanpassen") en de momentopname notes-opruimen-2-stand.json.
-- Niet met de hand aanpassen; pas het csv aan en genereer opnieuw.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
--   Terugzetten: notes-opruimen-2-herstel.sql (alle porties, of één).
--
-- Regeleinden: in dit script staat geen regeleinde letterlijk in een tekst; ze staan er als chr(13) || chr(10)
-- (CRLF, zoals in de database bij E1176). Plakken in de editor verandert dus niets aan de teksten.
--
-- Het script stopt (alles teruggedraaid) als:
--   - deze portie al gedraaid is (staat in public.notes_opruimen_2_backup);
--   - een rij niet bestaat of de huidige tekst niet meer exact die van de momentopname is (md5);
--   - na de update een tekst niet exact de nieuwe tekst is, of de back-up niet 9 rijen heeft.
-- Back-up: public.notes_opruimen_2_backup (oude en nieuwe tekst per veld, met de portie; RLS aan, geen policies).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. De velden van deze portie
-- -----------------------------------------------------------------------------------------------------
create temp table no2_rijen (
  nr int primary key,
  tabel text not null check (tabel in ('editions', 'sub_editions')),
  id int not null,
  veld text not null,
  oud_md5 text not null,
  nieuw text not null,
  unique (tabel, id, veld)
) on commit drop;

insert into no2_rijen (nr, tabel, id, veld, oud_md5, nieuw) values
  (1, 'editions', 2726, 'notes', 'a407c481fe1a7161ee57f828d1fbd1e0',   -- Tractatus de Herbis
   $nt$British Library Egerton MS 747. 2 vols in a dark green two-volume clamshell box, spine-label. This work consists of a facsimile of a late thirteenth-century herbal now in the British Library, and a separate volume of commentary by Minta Collins (with a list of plants by Sandra Raphael), housed in a recess in the box which contains the facsimile. Although dated 2002 on Folio's own numbering, copies were not ready for distribution until early 2003, hence publication year is 2003. [1] Facsimile: photographed digitally by Laurence Pordes. Bound by Smith Settle in full dark green morocco with raised bands and bevelled boards, titled in gold and decorated in black and blind, with red onlays, to a design by David Eccles, gilt edges; pale green and dark green hand-made endleaves. The colophon records that 1000 numbered copies were printed (a further 100 copies for private distribution). A slip on the care of leather is loosely inserted. [2] Commentary (Minta Collins, list of plants Sandra Raphael): bound by the Bath Press in quarter dark green buckram, pale green hand-made paper boards, cover-label; dark green endleaves.$nt$),
  (2, 'editions', 1668, 'notes', 'da0ad4babc19d1ccf6e69705667a89e9',   -- The Times Comprehensive Atlas of the World: Millennium Editi
   $nt$Not catalogued in Folio 78 (falls outside its regular numbered special-editions sequence). u/wcarter (LibraryThing topic 274863): "In 1999 the FS superbly rebound the Millennial Edition of The Times Comprehensive Atlas of the World and marketed it as a limited edition of 1000 copies... The contents of the FS LE is identical to the standard Times atlas except for an added colophon page which has the details of the binding and the limitation number. The atlas is quarter bound in maroon Wassa goatskin with leather corners and gilt embossing. The sides are in maroon serana cloth, as is the heavy duty gilt embossed slipcase. It is a large book 47 x 32.5 cm. and has 124 map plates. There are three maroon ribbon markers and the page tops are gilt." u/wcarter also notes: "This atlas was not part of the current Limited Editions program, which commenced in 2001. Prior to this, LEs were produced randomly rather than as part of a regular schedule" -- which explains its absence from Folio 78's own numbered sequence. No individual editor is credited for this specific edition.$nt$),
  (3, 'editions', 740, 'size_dimensions', '1b01a11316c4ab89bef4272f17d1630c',   -- Seven engravings by Thomas and John Bewick in a portfolio
   $nt$28.6 × 25.5 cm$nt$),
  (4, 'editions', 740, 'binding_type', 'bbdb32acf028a1ca431816d4c9be90ae',   -- Seven engravings by Thomas and John Bewick in a portfolio
   $nt$Quarter bound in mid-blue cloth with blue-toned marbled paper boards, closed with a tie ribbon (portfolio format).$nt$),
  (5, 'sub_editions', 8128, 'size_dimensions', '1b01a11316c4ab89bef4272f17d1630c',   -- Seven engravings by Thomas and John Bewick in a portfolio
   $nt$28.6 × 25.5 cm$nt$),
  (6, 'sub_editions', 8128, 'binding_type', 'bbdb32acf028a1ca431816d4c9be90ae',   -- Seven engravings by Thomas and John Bewick in a portfolio
   $nt$Quarter bound in mid-blue cloth with blue-toned marbled paper boards, closed with a tie ribbon (portfolio format).$nt$),
  (7, 'editions', 342, 'notes', '0e2c1d81ef86ea8d13d9593046f9d94c',   -- The Tragedy of Antony & Cleopatra
   $nt$Printed in purple and black by Mackay, the lithographs by Jarrold. Bound by Mackay in purple series binding (see catalogue number 27). White dust-jacket printed in yellow, black and colour. In addition to the plates, which show costume designs by Cruddas, there are five sketches of set designs by Furse in the text. Glossary by Josephine Lane. Introduction by Sir Laurence Olivier. All the designs were made for Olivier's 1952 production at the Saint James's Theatre. Folio 78 gives Mackay as printer of the letterpress, with Jarrold printing the lithographed plates only. $nt$),
  (8, 'editions', 381, 'notes', 'cd8f3fda8aff874bc2d0ed6dee4ae8f5',   -- Rubáiyát of Omar Khayyám
   $nt$Rubáiyát of Omar Khayyám, the first version of Edward Fitzgerald. Printed in red and black by Oxford University Press. Bound by the Pitman Press in full red brocade with a design in silver and gold; pale blue-green endleaves. Gold clamshell box with a red paper label. The plates are reproductions of four Persian miniatures found by Desmond Flower in a manuscript of the poem in the collection of Professor S. Najib Ashraf Nadvi in Patna. The brocade was specially commissioned for this edition. Second impression: 1959 (not seen). Fourth impression: 1962 (not seen). Related but bibliographically distinct edition: Folio published a second Rubáiyát edition in 1970 (catalobue number 287), same FitzGerald first-version text but described by Folio 78 itself as 'a very different format' — new drawings by Virgil Burnett replacing the miniature reproductions used here, different binding/enclosure.$nt$),
  (9, 'editions', 383, 'notes', 'f4224c904fcc9b33023a01cdf48c5d2f',   -- The Poems by Rupert Brooke
   $nt$Rupert Brooke, poems... As the 1948 edition (catalogue number 9) but reset throughout. Type in italic. Printed and bound by Mackay, quarter-bound in blue leather with pink cloth covers (per LibraryThing wiki). White dust-jacket printed in blue and black. It is not stated anywhere in the book that this is a new edition; the title-page is still dated 1948, and it is necessary to examine the typeface or dust-jacket to distinguish the two editions. This edition probably appeared in 1955, although the copy in Folio's library is dated '1956' in pencil. It was included in 'The Folio Poets' series (see catalogue number 4). Third impression [i.e. second edition, second impression?]: 1958 (not seen). Fourth impression [i.e. second edition, third impression?]: 1959 (not seen). Fifth impression [i.e. second edition, fourth impression?]: 1961 (not seen). TheBookExaminer.com: confirms this 1955 reset (catalogue number 86.5) is set in Bembo italic, printed and bound by Mackay's of Chatham, and retains John Buckland-Wright's scraperboard illustrations from the 1948 edition. Folio 78 tentatively numbers the later impressions as 'third/fourth/fifth impression [i.e. second edition, second/third/fourth impression?]', dated 1958/1959/1961 respectively, each marked 'not seen'. Later impressions: blue slipcase (per LibraryThing wiki).$nt$);

-- -----------------------------------------------------------------------------------------------------
-- 2. Huidige tekst per veld
-- -----------------------------------------------------------------------------------------------------
create temp view no2_huidig as
select r.nr, r.tabel, r.id, r.veld,
       case
         when r.tabel = 'editions' and r.veld = 'binding_type' then (select x.binding_type from public.editions x where x.id = r.id)
         when r.tabel = 'editions' and r.veld = 'notes' then (select x.notes from public.editions x where x.id = r.id)
         when r.tabel = 'editions' and r.veld = 'size_dimensions' then (select x.size_dimensions from public.editions x where x.id = r.id)
         when r.tabel = 'sub_editions' and r.veld = 'binding_type' then (select x.binding_type from public.sub_editions x where x.id = r.id)
         when r.tabel = 'sub_editions' and r.veld = 'size_dimensions' then (select x.size_dimensions from public.sub_editions x where x.id = r.id)
       end as tekst
from no2_rijen r;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabel (blijft bestaan na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.notes_opruimen_2_backup (
  run_at timestamptz not null,
  portie text not null,
  tabel text not null,
  id int not null,
  veld text not null,
  oude_tekst text,
  nieuwe_tekst text not null
);
alter table public.notes_opruimen_2_backup enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare fouten text;
begin
  if exists (select 1 from public.notes_opruimen_2_backup where portie = '01') then
    raise exception 'Portie 01 is al gedraaid (staat in notes_opruimen_2_backup). Eerst herstellen.';
  end if;
  if (select count(*) from no2_rijen) <> 9 then
    raise exception 'Verwacht 9 rijen in blok 1.';
  end if;
  if exists (select 1 from public.notes_opruimen_2_backup b join no2_rijen r using (tabel, id, veld)) then
    raise exception 'Een veld van deze portie staat al in de back-up van een andere portie.';
  end if;
  select string_agg(h.tabel || ' ' || h.id || ' ' || h.veld ||
                    case when h.tekst is null then ': rij of tekst bestaat niet' else ': tekst is intussen gewijzigd' end,
                    E'\n' order by h.nr)
  into fouten
  from no2_huidig h join no2_rijen r using (nr)
  where h.tekst is null or md5(h.tekst) <> r.oud_md5;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd. Deze velden kloppen niet meer met de momentopname:\n%', fouten;
  end if;
end $$;

insert into public.notes_opruimen_2_backup (run_at, portie, tabel, id, veld, oude_tekst, nieuwe_tekst)
select now(), '01', h.tabel, h.id, h.veld, h.tekst, r.nieuw
from no2_huidig h join no2_rijen r using (nr);

-- -----------------------------------------------------------------------------------------------------
-- 5. De wijzigingen
-- -----------------------------------------------------------------------------------------------------
update public.editions x set binding_type = r.nieuw
from no2_rijen r where r.tabel = 'editions' and r.veld = 'binding_type' and x.id = r.id;

update public.editions x set notes = r.nieuw
from no2_rijen r where r.tabel = 'editions' and r.veld = 'notes' and x.id = r.id;

update public.editions x set size_dimensions = r.nieuw
from no2_rijen r where r.tabel = 'editions' and r.veld = 'size_dimensions' and x.id = r.id;

update public.sub_editions x set binding_type = r.nieuw
from no2_rijen r where r.tabel = 'sub_editions' and r.veld = 'binding_type' and x.id = r.id;

update public.sub_editions x set size_dimensions = r.nieuw
from no2_rijen r where r.tabel = 'sub_editions' and r.veld = 'size_dimensions' and x.id = r.id;

-- -----------------------------------------------------------------------------------------------------
-- 6. Controles achteraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare fouten text;
begin
  select string_agg(h.tabel || ' ' || h.id || ' ' || h.veld, ', ' order by h.nr)
  into fouten
  from no2_huidig h join no2_rijen r using (nr)
  where h.tekst is distinct from r.nieuw;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid. Tekst niet zoals verwacht bij:\n%', fouten;
  end if;
  if (select count(*) from public.notes_opruimen_2_backup where run_at = now() and portie = '01') <> 9 then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: back-up bevat niet 9 rijen.';
  end if;
end $$;

drop view no2_huidig;   -- hangt af van de tijdelijke tabel; weg vóór commit

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(tabel || ' ' || id || ' ' || veld || ': ' || (length(coalesce(oude_tekst, '')) - length(nieuwe_tekst)) || ' tekens weg',
                    E'\n' order by tabel, id, veld)
  into rapport
  from public.notes_opruimen_2_backup where run_at = now() and portie = '01';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou wijzigen (portie 01):\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select portie, tabel, id, veld, length(coalesce(oude_tekst, '')) - length(nieuwe_tekst) as tekens_weg
-- from public.notes_opruimen_2_backup where portie = '01' order by tabel, id, veld;
