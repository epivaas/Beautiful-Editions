-- =====================================================================================================
-- Notes opruimen, tweede ronde (Folio): werkopmerkingen weg uit notes, labels en fysieke velden.
-- Portie 02 van 04: 9 velden. Gegenereerd door scripts/genereer-notes-opruimen-2.mjs uit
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
  (1, 'editions', 2497, 'notes', '684ba80d6f5692eff8a34032cd90a487',   -- The Rise and Fall of the Third Reich, a History of Nazi Germ
   $nt$Typeset by Fakenham Photosetting, printed and bound by Butler and Tanner. Full red cloth with a swastika design (fractured for volume II) in black and white; endleaves with maps in red and black by Denys Baker. Black two-volume slip case printed in black and white. The plates reproduce contemporary photographs.$nt$),
  (2, 'editions', 421, 'notes', '93f3d9a611bf9c534d5115cd6a8fb9bb',   -- Poems of Love
   $nt$Printed in red and black by the Westerham Press. Bound by the Dorstel Press (some copies by Mackay) in quarter dark red-brown leather, pale blue cloth boards. Pale brown dust-jacket printed in red and black. Part of an informal poetry series (see catalogue number 4). This is a most attractive and restrained edition of Donne's poems, designed by John Ryder (the only book he designed for Folio), and always popular with the members. There were numerous reprints, and the history of these is somewhat complex. In the first impression the titles to the poems were printed in black, with a Monotype ornament in red at either end; the third impression had the titles in red, without the ornaments. Folio's own selection of Donne's love poetry.$nt$),
  (3, 'editions', 529, 'notes', 'abfb46e2f669e5b9969ee5ecff8363f3',   -- The Gold Rush, an Account of Six Months in the California Di
   $nt$[Folio 78] Plates after contemporary paintings and wood engravings, mostly from periodicals. Text adapted from the first edition, published in 1850 as 'Six Months in the Gold Mines'. The omission of pages 31 and 32 was due to the removal of leaf B8 — Charles Ede: 'probably because it was a blank preceding the blank recto of a plate'.$nt$),
  (4, 'editions', 582, 'notes', 'ed9dfd2be59dda932a56c5f1ae194d71',   -- Through the Looking-Glass and What Alice Found There
   $nt$Pale blue slip case. Printed in red and black. The 50 wood-engraved illustrations from the first edition are printed in the text in red. Issued in an informal series of 'Children's Classics' (see catalogue number 162, Alice's Adventures in Wonderland, 1961), one title issued every year from 1961 to 1966; for others in the series see items 187, 200, 214 and 228. ¶ Reissued [i.e. another impression]: 1990 (catalogue number 679), issued together with Alice's Adventures in Wonderland.$nt$),
  (5, 'editions', 588, 'notes', '2b8a41bb2dbfedd8bd17e8a61be72da0',   -- At the Court of the Borgia, being an account of the reign of
   $nt$Bound by Key and Whiting in full dark brown buckram with a design in gold, black and red; endleaves with a map in red-brown in reverse. White slip case. The gravures were printed by the Vandyck Printers. Maps by K.C. Jordan. The plates reproduce contemporary portraits and etchings, and there are also maps on pages [40–41], [68], 86, 133 and 189. There is a typographical head-piece at the beginning of each chapter. The text is the first English translation of selected passages from the diary kept by Burchard between 1483 and 1506, which was first published in Castile [i.e. Italy, first critical edition by E. Celani] in 1906. LibraryThing wiki confirms: white slipcase for the first edition; describes the second impression (1990) as bound in darker brown buckram with a black slipcase (Folio 78 describes it as full brown cloth).$nt$),
  (6, 'editions', 628, 'notes', '8d4d8adf85d3eda769ae6e3a1bb85f7b',   -- Scott's Last Expedition, the Personal Journals of Captain R.
   $nt$With an introduction by Sir Vivian Fuchs. Bound by Mackay in full blue linen with a design in gold by Brian Paine; endleaves with a map in dark blue. Pale grey and black slip case. The plates reproduce photographs taken on the expedition; there is also a ground plan of the hut used by Scott and his party on page 69. ¶ Second impression: 1965. ¶ Third impression: 1968.$nt$),
  (7, 'editions', 633, 'notes', '95cd6743108ff16d570cc6414383f7aa',   -- The Tragedy of Macbeth
   $nt$Second Folio edition of Macbeth. As the first edition of 1951 (catalogue number 33) but reset throughout. Printed in red and black by Mackay, the lithographs by Brüder Rosenbaum. Mottled grey slip case. The present edition is completely reset, with a new series of plates showing the original costume designs by Michael Ayrton and John Minton from John Gielgud's production staged at the Piccadilly Theatre in 1942 (the 1951 first edition used designs redrawn by Ayrton alone, after the 1942 originals). There is a variant binding in darker red cloth. ¶ Second impression: 1968. ¶ Third impression: 1973. $nt$),
  (8, 'editions', 656, 'notes', 'c48d7dc4875d1d268fcf4529ec2c4103',   -- Contemporary Chronicles of the Hundred Years War
   $nt$Bound by Mackay in quarter dark blue leather, wood-veneer boards; endleaves with crests in dark blue. Blue-grey slip case. The plates reproduce miniatures from manuscripts in the British Library and Bibliothèque Nationale. In addition there are 13 maps by K.C. Jordan in the text. Thompson's translation and selection from the three chronicles was specially commissioned by Folio. Individual author Wikipedia pages: Jean le Bel https://en.wikipedia.org/wiki/Jean_Le_Bel, Jean Froissart https://en.wikipedia.org/wiki/Jean_Froissart, Enguerrand de Monstrelet https://en.wikipedia.org/wiki/Enguerrand_de_Monstrelet ¶ Second impression: 1966 (same year as the first). ¶ Third impression: 1969 (marked 'not seen' by Folio 78's own bibliographer).$nt$),
  (9, 'editions', 692, 'notes', '9d6753031d8674037d3885e2b451a297',   -- The Fine Art of Food
   $nt$Folio 78 (catalogue number 256): "Reay Tannahill, the fine art of food. 254 × 192 × 15 mm. Pp. [1–5] 6–128. Type: Garamond. Printed and bound by Jarrold. Quarter green cloth, white, pink and pale green patterned paper boards. Glassine dust-jacket. The Presentation Volume for 1969. The text includes 62 illustrations, 30 in colour, reproducing paintings, drawings and prints depicting food and gastronomy. The book was printed lithographically throughout. A number of sets of sheets were also sold to the Australian publisher Alpha Books, which issued them with a cancel title-leaf in Sydney in 1968, in a full red cloth binding." LibraryThing wiki adds: 'Some copies were issued in brown mottled boards'. The Presentation Volume for 1969.$nt$);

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
  if exists (select 1 from public.notes_opruimen_2_backup where portie = '02') then
    raise exception 'Portie 02 is al gedraaid (staat in notes_opruimen_2_backup). Eerst herstellen.';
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
select now(), '02', h.tabel, h.id, h.veld, h.tekst, r.nieuw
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
  if (select count(*) from public.notes_opruimen_2_backup where run_at = now() and portie = '02') <> 9 then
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
  from public.notes_opruimen_2_backup where run_at = now() and portie = '02';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou wijzigen (portie 02):\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select portie, tabel, id, veld, length(coalesce(oude_tekst, '')) - length(nieuwe_tekst) as tekens_weg
-- from public.notes_opruimen_2_backup where portie = '02' order by tabel, id, veld;
