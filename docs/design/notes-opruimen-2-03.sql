-- =====================================================================================================
-- Notes opruimen, tweede ronde (Folio): werkopmerkingen weg uit notes, labels en fysieke velden.
-- Portie 03 van 04: 8 velden. Gegenereerd door scripts/genereer-notes-opruimen-2.mjs uit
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
--   - na de update een tekst niet exact de nieuwe tekst is, of de back-up niet 8 rijen heeft.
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
  (1, 'editions', 780, 'notes', 'cd0b5aec843285f33e2ab01791f36a22',   -- the Spanish bawd, being the tragi-comedy of Calisto and Meli
   $nt$Printed by J.M. Dent, the collotypes by Cotswold Collotype. Bound by J.M. Dent in full blue cloth with a design in gold, black and red by Jeff Clements; black endleaves. Pale blue slip case. The first edition of Calisto (later called La Celestina) was published in 1499, and the book quickly achieved popularity. It is written in the form of a drama, although Cohen describes it as 'certainly a novel' on page 7. The present translation was first published in the Penguin Classics series in 1964. Cohen's Folio translation title is 'The Spanish Bawd'.$nt$),
  (2, 'editions', 823, 'notes', 'ea306eb30c712459381cd724765075a6',   -- Roget's Thesaurus of English Words and Phrases . . . Second 
   $nt$This is a reissue of the dictionary, with the first gathering reprinted to include the Folio imprint on the title-page. Copies were bought from the Longman Group, and specially bound in this manner for sale to members at £19.50 in late 1974. See also catalogue number 366.9 (Chambers Biographical Dictionary reissue a different reference work in the same 'members' reissue' program).$nt$),
  (3, 'editions', 859, 'notes', '0d54245915d482d7b78552477cb30802',   -- The Royal Pavilion, Brighton
   $nt$A 'Folio Miniature' (Michael Joseph Ltd in association with the Folio Society). Reproduces some of the hand-coloured aquatints in John Nash's The Royal Pavilion at Brighton ... ([1826]), plus photographs of the Pavilion as it was in the 1970s; the endleaves reproduce the longitudinal section of the Pavilion from Nash's work, and the front board bears a photograph of part of the roof showing the onion domes. Folio 78 itself does not identify the typeface with certainty ('an unidentified Monophoto face, resembling Garamond').$nt$),
  (4, 'editions', 874, 'notes', '41ac2d892a2cb161c1654b5ee2242210',   -- The Folio Press Shakespeare
   $nt$Once the last of the 37 plays securely attributed to Shakespeare had been published (with catalogue number 406, Timon of Athens), Folio assembled this uniform 37-volume boxed set not from a fresh print run but from existing stock: 675 (some prospectuses say 750) sets of previously-printed sheets of each of the 37 plays, left over from the plays' original printings between 1950 and 1976, that had never been bound or sold. These surplus sheets were bound up in a new uniform vegetable-parchment binding with John Westwood's series design and issued in six numbered, colour-coded slip cases; the full set sold for £165.00. Each volume carries a leaf listing the works in the series, printed in 10-point Bembo. This is a repackaging of 37 already-published, already-catalogued Folio editions (no new text, translation, illustration, or introduction). Folio 78 itself notes that sufficient unsold sheet stocks from the 1950s and 60s survived to make this possible, that the production partly served to use up those remaining stocks, and that it cleared the way for a wholly new Folio Shakespeare based on a more modern text. Full contents of the six slip cases (each entry: play, its own original publication year and Folio-78 item number, and impression used):$nt$ || chr(10) || chr(10) || $nt$Slip case 1 (red-brown): [1–3] Henry VI, parts 1–3 (1967, catalogue number 241); [4] Titus Andronicus (1970, catalogue number 288); [5] Richard III (1961, catalogue number 154, 2nd impr. 1970); [6] The Taming of the Shrew (1960, catalogue number 142, 2nd impr. 1973); [7] The Comedy of Errors (1969, catalogue number 273).$nt$ || chr(10) || $nt$Slip case 2 (dark purple): [8] Love's Labour's Lost (1959, catalogue number 129, 2nd impr. 1973); [9] The Two Gentlemen of Verona (1974, catalogue number 358); [10] Richard II (1958, catalogue number 118, 3rd impr. 1974); [11] Romeo and Juliet (1960, catalogue number 140.5, 'fourth impression' 1972); [12] A Midsummer Night's Dream (1961, catalogue number 151.5, 'third impression' 1968); [13] The Merchant of Venice (1975, catalogue number 368).$nt$ || chr(10) || $nt$Slip case 3 (dark red): [14] King John (1973, catalogue number 335); [15] Henry IV part 1 (1965, catalogue number 215, 2nd impr. 1975); [16] Henry IV part 2 (1975, catalogue number 383); [17] Henry V (1976, catalogue number 392); [18] Much Ado About Nothing (1976, catalogue number 400); [19] The Merry Wives of Windsor (1974, catalogue number 349).$nt$ || chr(10) || $nt$Slip case 4 (dark green): [20] Julius Caesar (1962, catalogue number 173, 2nd impr. 1970); [21] Twelfth Night (1966, catalogue number 230, 2nd impr. 1973); [22] As You Like It (1959, catalogue number 135.5, 'fourth impression' 1973); [23] Hamlet (1961, catalogue number 154.5, 'fourth impression' 1970); [24] Troilus and Cressida (1968, catalogue number 257, 2nd impr. 1975); [25] Othello (1962, catalogue number 175.5, 4th impr. 1973).$nt$ || chr(10) || $nt$Slip case 5 (dark brown): [26] All's Well That Ends Well (1963, catalogue number 188); [27] Measure for Measure (1964, catalogue number 199); [28] Timon of Athens (1976, catalogue number 406); [29] King Lear (1956, catalogue number 93, 3rd impr. 1973); [30] Antony & Cleopatra (1963, catalogue number 189.5, 'fourth impression' 1975); [31] Macbeth (1964, catalogue number 202.5, 2nd edition, 3rd impr. 1973).$nt$ || chr(10) || $nt$Slip case 6 (dark blue): [32] Coriolanus (1975, catalogue number 388); [33] Pericles, Prince of Tyre (1972, catalogue number 321); [34] Cymbeline (1976, catalogue number 396); [35] The Winter's Tale (1975, catalogue number 372); [36] The Tempest (1971, catalogue number 302); [37] Henry VIII (1974, catalogue number 353).$nt$),
  (5, 'editions', 1036, 'notes', 'cfd914a28e7ee806f306f68b34919b69',   -- The Return of the Native
   $nt$Folio 78 gives this only as a bare catalogue-number stub: "The return of the native... Reprint [i.e. fourth impression]. See catalogue number 294." No physical description of its own is given in Folio 78. Physical details for this 1986 impression printed and bound by the Bath Press, spine-label blocked rather than of leather Illustrator (Peter Reddick, 38 wood-engravings), typeface (Baskerville) and the series binding style are carried forward unchanged from catalogue number 294$nt$),
  (6, 'editions', 1071, 'notes', 'c5d268d49b429ece0e53e7b0be34ead4',   -- The hound of the Baskervilles
   $nt$Full black cloth with a design in yellow and white by Bawden; black endleaves. Cream slip case. These splendid linocuts were among Bawden’s last published book illustrations. The LibraryThing wiki’s structured data lists the slipcase colour as both cream and black across different catalogued copies; Folio 78 states only a cream slip case, with no second colour or impression mentioned.$nt$),
  (7, 'editions', 1104, 'notes', '6be76870800278b2ffd2c0d4b0480eff',   -- Under the Greenwood Tree, or The Mellstock Quire, a Rural Pa
   $nt$Full dark green series binding decorated in pale green (see catalogue number 248); green endleaves with the map in dark green; pale green slipcase (later printings pale brown). Thirteen wood-engravings by Reddick, including the frontispiece. Some of the later impressions were issued only with the boxed sets of Hardy's novels (catalogue number 698.5). The LibraryThing wiki's structured data lists both a pale green and a pale brown slipcase for this item; this is consistent with, not contrary to, Folio 78's own printing history (green for the first impressions, brown from the third printing, 1990, onward).$nt$),
  (8, 'editions', 1122, 'notes', 'f97ba60a8b4a21ba4cb70ec6dc19ba27',   -- Phineas Finn, the Irish Member
   $nt$Quarter green series binding (see catalogue number 632), pale green paper boards with the border in green; pale green endleaves; pale green slipcase (fifth printing, 1998, has a green slipcase). First published in Saint Pauls Magazine between October 1867 and May 1869. The LibraryThing wiki's structured data gives the slipcase colour as 'pale green OR light brown' without narrative confirmation of a second issue.$nt$);

-- -----------------------------------------------------------------------------------------------------
-- 2. Huidige tekst per veld
-- -----------------------------------------------------------------------------------------------------
create temp view no2_huidig as
select r.nr, r.tabel, r.id, r.veld,
       case
         when r.tabel = 'editions' and r.veld = 'notes' then (select x.notes from public.editions x where x.id = r.id)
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
  if exists (select 1 from public.notes_opruimen_2_backup where portie = '03') then
    raise exception 'Portie 03 is al gedraaid (staat in notes_opruimen_2_backup). Eerst herstellen.';
  end if;
  if (select count(*) from no2_rijen) <> 8 then
    raise exception 'Verwacht 8 rijen in blok 1.';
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
select now(), '03', h.tabel, h.id, h.veld, h.tekst, r.nieuw
from no2_huidig h join no2_rijen r using (nr);

-- -----------------------------------------------------------------------------------------------------
-- 5. De wijzigingen
-- -----------------------------------------------------------------------------------------------------
update public.editions x set notes = r.nieuw
from no2_rijen r where r.tabel = 'editions' and r.veld = 'notes' and x.id = r.id;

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
  if (select count(*) from public.notes_opruimen_2_backup where run_at = now() and portie = '03') <> 8 then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: back-up bevat niet 8 rijen.';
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
  from public.notes_opruimen_2_backup where run_at = now() and portie = '03';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou wijzigen (portie 03):\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select portie, tabel, id, veld, length(coalesce(oude_tekst, '')) - length(nieuwe_tekst) as tekens_weg
-- from public.notes_opruimen_2_backup where portie = '03' order by tabel, id, veld;
