-- =====================================================================================================
-- Notes opruimen, tweede ronde (Folio): werkopmerkingen weg uit notes, labels en fysieke velden.
-- Portie 04 van 04: 8 velden. Gegenereerd door scripts/genereer-notes-opruimen-2.mjs uit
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
  (1, 'editions', 1161, 'notes', '41d7909e3eb6e4372bddd374c456bc67',   -- Crime Stories from the 'Strand'
   $nt$Crime stories from the 'Strand', selected by Geraldine Beare, introduction by H.R.F. Keating, illustrations by David Eccles. Designed by David Eccles. Pp. [i-vi] vii-xviii, [1-2] 3-350. Type: Ehrhardt with Gill Shadow for display. Typeset by Fakenham Photosetting, printed and bound by the Bath Press. Full blue-grey cloth with a design in black and gold; dark red endleaves. Gold slip case. There are 19 stories, originally published in the Strand magazine between 1891 and 1940, each illustrated with a full-page drawing; there are also three smaller drawings, and a frontispiece, all by Eccles. Short stories from the 'Strand' (1992 catalogue number 711) and Adventure stories from the 'Strand' (1995 catalogue number 802) were published in the same series, with the same style of binding and slip case. The wiki structured data lists this item's slipcase colour ambiguously as 'Gold OR blue' Folio 78 gives only gold. Folio-compiled selection of stories from many Strand Magazine contributors.$nt$),
  (2, 'editions', 1176, 'notes', '63587222c563ea6f431bee379f235e90',   -- Folio series of Hardy's works: novels
   $nt$[Folio series of Hardy's works: novels]. 6 vols (see below). Printed and bound by the Bath Press. Dark green six-volume slip case with the Folio device in gold. Once the series of Hardy's works was well under way, the six most popular novels were reprinted and issued together (the only works from the series not to be included at this stage were The woodlanders (1991 catalogue number 681) and Wessex tales (1987 catalogue number 583)). Each time the boxed set was reprinted over the next few years, extra copies of certain novels were ordered, for separate issue. [1] [1] Far from the madding crowd . . . (1985 item 545, fifth printing 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Sixth printing: 1992. ¶ Seventh printing: 1992. ¶ Eighth printing: 1993. ¶ Ninth printing: 1993. ¶ Tenth$nt$ || chr(13) || chr(10) || $nt$printing: 1993. Part of this impression was issued with item 769.5.$nt$ || chr(13) || chr(10) || $nt$[2] The life and death of the Mayor of Casterbridge . . . (1968 item 248, ‘fourth printing’ 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Fifth [i.e. sixth] printing: 1992. ¶ Sixth [i.e. seventh] printing: 1992. ¶ Seventh [i.e. eighth] printing: 1993.$nt$ || chr(13) || chr(10) || $nt$¶ Eighth [i.e. ninth] printing: 1993. ¶ Ninth [i.e. tenth] printing: 1993. Part of this impression was issued$nt$ || chr(13) || chr(10) || $nt$with item 769.5.$nt$ || chr(13) || chr(10) || $nt$[3] The return of the native . . . (1971 item 294, ‘fifth printing’ 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Sixth [i.e. ninth] printing: 1992. ¶ Seventh [i.e. tenth] printing: 1992. ¶ Eighth [i.e. eleventh] printing:$nt$ || chr(13) || chr(10) || $nt$1993. ¶ Ninth [i.e. twelfth] printing: 1993. Part of this impression was issued with item 769.5. ¶ Tenth [i.e.$nt$ || chr(13) || chr(10) || $nt$thirteenth] printing: 1993.$nt$ || chr(13) || chr(10) || $nt$[4] Tess of the d’Urbervilles . . . (1988 item 607, ‘Reprint [i.e. fourth impression]’ 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Fifth printing: 1991 [i.e. 1992]. ¶ Reprint [i.e. sixth impression]: 1992. ¶ Reprint [i.e. seventh impression]:$nt$ || chr(13) || chr(10) || $nt$1993. ¶ Reprint [i.e. eighth impression]: 1993. Part of this impression was issued with item 769.5. ¶ Reprint$nt$ || chr(13) || chr(10) || $nt$[i.e. ninth impression]: 1993.$nt$ || chr(13) || chr(10) || $nt$[5] The trumpet-major . . . (1990 item 654, third printing 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Fourth printing: 1992. ¶ Fifth printing: 1992. ¶ Sixth printing: 1993. ¶ Seventh printing: 1993. ¶ Eighth$nt$ || chr(13) || chr(10) || $nt$printing: 1993. Part of this impression was issued with item 769.5.$nt$ || chr(13) || chr(10) || $nt$[6] Under the greenwood tree . . . (1989 item 629, fourth printing 1991).$nt$ || chr(13) || chr(10) || $nt$¶ Fifth printing: 1992. ¶ Sixth printing: 1992. ¶ Seventh printing: 1993. ¶ Eighth printing: 1993. ¶ Ninth$nt$ || chr(13) || chr(10) || $nt$printing: 1993. $nt$ || chr(13) || chr(10) || $nt$The LibraryThing wiki carries a stray duplicate/leftover 'Five Novels by Thomas Hardy (5v.)' entry omitting Under the Greenwood Tree, alongside a correct 'Works by Thomas Hardy (6v.)' entry listing all six -- the 6-volume enumeration matches Folio 78 exactly.$nt$),
  (3, 'editions', 1221, 'notes', 'bd2391b27cf4cbf079d3496716c005c6',   -- Bed 29 and Other Stories
   $nt$Full pale brown cloth with a design in dark brown by Smithson; dark brown endleaves. Dark brown slip case. In conjunction with this new collection, Folio also reprinted the Short stories of 1959, with a new title (see catalogue number 747). The two collections were designed to be similar in appearance. A selection of Maupassant short stories. The translator is confirmed as Donald Adamson.$nt$),
  (4, 'editions', 2200, 'notes', 'bd84abc113447498d6c01fdbaf22025a',   -- The Shadow-Line and Within the Tides
   $nt$Series binding (see catalogue number 852). LibraryThing wiki: bound in decorated dark blue cloth, blue slip case with Conrad's signature blocked in silver (shared design element with catalogue number 1053, Chance, issued the same year). Folio's title page bundles two independently published Conrad works, The Shadow-Line: A Confession (1917) and the story collection Within the Tides (1915).$nt$),
  (5, 'editions', 2528, 'notes', '81c193066906e29d1ae42394b7f27473',   -- The Blue Fairy Book
   $nt$Full dark blue buckram with a design by van Sandwyk in red, cream and gold; dark blue endleaves with a design in gold by van Sandwyk. Dark blue slip case. This gives the appearance of being another in Folio's series of facsimile children's books. However, this volume is different, since the text was originally published (in 1889) in a smaller format with different illustrations, and the present volume has been typeset and illustrated by a contemporary artist in the style of the early twentieth century. In addition to the plates and the title-page design, there are 28 line-drawn illustrations and decorations by van Sandwyk, three repeated. Fifth printing and eighth printing not seen, no year given for either. foliosociety.com: the current listing gives 400 pages, a frontispiece and 14 colour illustrations, a two-colour decorative title-page, 2 full-page black & white integrated illustrations and numerous black & white tail-pieces, printed endpapers and coloured top edges; set in Founder’s Caslon; plain slip case (10˝ × 7½˝).$nt$),
  (6, 'editions', 2762, 'notes', '9031ed772be36d9225ded1dd5d7cf14a',   -- Satyrica
   $nt$A new translation by Frederic Raphael. Quarter dark brown buckram, orange paper boards with a design in gold, silver and copper by Packer; pale yellow endleaves with a design in brown by the late Sarah Raphael. Dark brown slip case. In addition to Packer's plates there is a drawing by the late Sarah Raphael on page [8]; in 1992 Sarah and Frederic Raphael had collaborated on Of Gods and Men (catalogue number 737). Text survives only in fragments; per wcarter's review, written c. 60 AD. u/wcarter: the endleaf design depicts multiple pieces of gladiatorial equipment, and the book is printed on a thicker-than-normal Clan Bookwove paper stock.$nt$),
  (7, 'sub_editions', 1665, 'impression_label', '7e81e52cad17d8f584779855250d948a',   -- Zuleika Dobson, or An Oxford Love Story
   $nt$Special facsimile edition: 1985, of Beerbohm's own annotated copy of Zuleika Dobson, reproducing all 70 of his colour sketches (more than the selection reproduced in the 1966 first edition). Published by Yale University Press; most copies bear the Yale University Press imprint, bound in yellow cloth with a design blocked in brown, no slipcase. Some copies instead carry The Folio Society imprint on the title page and were issued by Yale University Press in a brown cloth binding with a dust-jacket. Folio 78 itself gives no catalogue number for this facsimile.$nt$),
  (8, 'sub_editions', 719, 'impression_label', 'f7c52e9305c10fbe178b3f2bfdf979e6',   -- Contemporary Chronicles of the Hundred Years War
   $nt$Third impression: 1969 (per Folio 78, marked 'not seen' by the bibliographer)$nt$);

-- -----------------------------------------------------------------------------------------------------
-- 2. Huidige tekst per veld
-- -----------------------------------------------------------------------------------------------------
create temp view no2_huidig as
select r.nr, r.tabel, r.id, r.veld,
       case
         when r.tabel = 'editions' and r.veld = 'notes' then (select x.notes from public.editions x where x.id = r.id)
         when r.tabel = 'sub_editions' and r.veld = 'impression_label' then (select x.impression_label from public.sub_editions x where x.id = r.id)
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
  if exists (select 1 from public.notes_opruimen_2_backup where portie = '04') then
    raise exception 'Portie 04 is al gedraaid (staat in notes_opruimen_2_backup). Eerst herstellen.';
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
select now(), '04', h.tabel, h.id, h.veld, h.tekst, r.nieuw
from no2_huidig h join no2_rijen r using (nr);

-- -----------------------------------------------------------------------------------------------------
-- 5. De wijzigingen
-- -----------------------------------------------------------------------------------------------------
update public.editions x set notes = r.nieuw
from no2_rijen r where r.tabel = 'editions' and r.veld = 'notes' and x.id = r.id;

update public.sub_editions x set impression_label = r.nieuw
from no2_rijen r where r.tabel = 'sub_editions' and r.veld = 'impression_label' and x.id = r.id;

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
  if (select count(*) from public.notes_opruimen_2_backup where run_at = now() and portie = '04') <> 8 then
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
  from public.notes_opruimen_2_backup where run_at = now() and portie = '04';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou wijzigen (portie 04):\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select portie, tabel, id, veld, length(coalesce(oude_tekst, '')) - length(nieuwe_tekst) as tekens_weg
-- from public.notes_opruimen_2_backup where portie = '04' order by tabel, id, veld;
