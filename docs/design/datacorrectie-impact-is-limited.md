# Impact: `is_limited_edition = false` op de container

Impactanalyse bij `voorstel-datacorrectie-edities.md` §5, gemaakt vóór de droogloop van Curious King (CK). Er is nog geen code aangepast.

**Wat verandert er bij CK?**

- Op de 15 edities gaat `is_limited_edition` van true naar false en `limited_edition_count` naar null.
- Op 17 subedities gaat `is_limited_edition` van false naar true.

Allebei hebben gevolgen. De subedities zelf raken meer plaatsen dan de editievlag, daarom staan ze er ook in.

## 1. Waar `editions.is_limited_edition` en `editions.limited_edition_count` gelezen worden

Er zijn maar **twee plaatsen** die de editievlag echt gebruiken. Al het andere leest de velden van de subedities.

| Plaats | Wat het doet | Wat verandert bij CK | Aanpassen? |
|---|---|---|---|
| [titlePage.ts:243](../../app/lib/titlePage.ts#L243) `toEditionRow` | Staat de editie zelf als limited, dan komt er een extra chip "Edition of N" (de oplage van de editie) vóór de chips van de subedities. Gebruikt op de editiekaarten van de titelpagina, de spotlight op de startpagina en de uitgeverspagina. | De chip "Edition of 676" verdwijnt. Dat is goed: het was het opgetelde totaal en geen echte uitgave. De chips van de subedities blijven, en er komt er één bij (zie §2). | **Ja, later.** Nu nog niet weghalen: voor de 66 limited Folio-edities zonder subedities (§3) is dit de enige chip. Weghalen zodra die zijn opgelost. Test: [titlePage.test.ts:145](../../tests/titlePage.test.ts#L145). |
| [searchQueries.ts:91](../../app/lib/searchQueries.ts#L91) `getEditionIndex` | Het filter "Limited editions" bij zoeken: de editie is limited, **of** heeft een limited subeditie. | Niets: elke CK-editie houdt limited subedities en blijft dus in het filter. | **Ja, later.** `Boolean(e.is_limited_edition) \|\|` en het veld in de select kunnen weg na de 66 Folio-edities. Dan wordt "heeft limited editions" overal uit de subedities afgeleid. |
| [titlePageQuery.ts:9](../../app/lib/titlePageQuery.ts#L9), [editionPageQuery.ts:10](../../app/lib/editionPageQuery.ts#L10) | Selecteren beide velden van de editie. | Niets. De editiepagina gebruikt de velden niet: de kop, de Gloed en de kaarten rekenen alleen met de subedities. | Alleen opruimen als de velden vervallen. Ook de types in [editionPage.ts:50](../../app/lib/editionPage.ts#L50), [titlePage.ts:24](../../app/lib/titlePage.ts#L24) en [types/database.ts:43](../../types/database.ts#L43). |

**Wat de code niet gebruikt:**

- **Views en rpc's:** de code roept geen `.rpc(` aan en leest alleen tabellen. Of er in de database views of functies op deze velden steunen, kan ik met de anon key niet zien (het schema-endpoint vraagt een secret key). Eric, draai daarom de query in §5.
- **Sorteren en tellen:** gebeurt nergens op de editievlag. Tellingen van limited editions komen altijd uit `sub_editions`.
- **Limited-state-weergave:** `limited_states` hangt alleen aan subedities. Een editie heeft geen soort ([titlePage.ts:242](../../app/lib/titlePage.ts#L242) zegt dat ook).

## 2. Gevolgen van de subedities die op `true` gaan (17 bij CK)

Dit is het grootste zichtbare verschil. Zo'n subeditie gaat van "printing" naar "limited edition".

| Plaats | Wat verandert | Aanpassen? |
|---|---|---|
| Editiepagina: [editionPage.ts:148](../../app/lib/editionPage.ts#L148) `toLimitedCards` en [:163](../../app/lib/editionPage.ts#L163) `toPrintingRows` | De Lettered en Roman Numeral Editions verdwijnen uit de printingtabel en komen als kaart bij "Limited editions". Bij CK verdwijnt de printingtabel helemaal. | Nee, dat is de bedoeling. |
| Gloed op de editiepagina: [editionPage.ts:179](../../app/lib/editionPage.ts#L179) `bandCounts` | CK-002 toont nu "2 limited editions · 1 printing" en straks "3 limited editions". | Nee. |
| Editiekaart: [titlePage.ts:264](../../app/lib/titlePage.ts#L264) `printings`, regel "2 limited editions · 3 printings" | Het aantal printings van CK-kaarten daalt naar 0, het aantal limited stijgt. | Nee. |
| Variantpagina: [sub-editions/[id]/page.tsx:51](../../app/sub-editions/%5Bid%5D/page.tsx#L51) | Stuurde deze subedities door naar `/edition/…#printings`. Nu krijgen ze een eigen pagina. | Nee. Wel nakijken in de proef (bv. `/sub-editions/1484`). |
| Variantpagina, zusters: [variantPage.ts:68](../../app/lib/variantPage.ts#L68) | De lijst met andere limited editions wordt langer. | Nee. |
| Foto's: [titlePage.ts:105](../../app/lib/titlePage.ts#L105) `subEditionPlace` | Een foto van zo'n subeditie linkt nu naar de variantpagina, niet meer naar de printingtabel. | Nee. |
| Fotobronnen op de editiepagina: [edition/[id]/page.tsx:69](../../app/edition/%5Bid%5D/page.tsx#L69) | De bronnen van deze subedities verhuizen van de editiepagina naar hun eigen variantpagina (DESIGN.md §7, Foto's). | Nee. |
| Aantallen per uitgever: [overviewQueries.ts:170](../../app/lib/overviewQueries.ts#L170) `getLimitedByPublisher` | Curious King gaat van 29 naar 46 limited editions. Dat zie je op Publishers, in de zoekresultaten bij uitgevers en in de uitgeversspotlight op de startpagina ([home.ts:72](../../app/lib/home.ts#L72)). | Nee. |
| Cache (`unstable_cache`, 1 uur) in [overviewQueries.ts](../../app/lib/overviewQueries.ts), [searchQueries.ts](../../app/lib/searchQueries.ts) en [homeQueries.ts](../../app/lib/homeQueries.ts) | Na de proef tonen de overzichten tot een uur lang de oude aantallen. | Na de proef een uur wachten of opnieuw deployen. |

## 3. Wat de pagina's nog niet kunnen (nodig vóór de proef, §6 "Code")

- **`name`:** wordt nog nergens gelezen. De naam komt nu uit [editionPage.ts:63](../../app/lib/editionPage.ts#L63) `limitedEditionName` (soort plus "edition"). Dat moet worden: `name` als die ingevuld is, anders zoals nu. Het geldt voor de kaart, de chip, de kop, de paginatitel en de fotolabels.
- **`count_note`:** wordt nergens getoond. Volgens DESIGN.md §7 ("Onbekende oplage") komt de toelichting dan op kaart, chip en Gloed-blok in plaats van "Edition of …". Bij CK gaat het om drie subedities: 595 en 596 (Ready Player One) en 621 (Red Rising, als Eric het voorstel volgt).
- **Pages, Printer en Binder op de variantpagina:** [variantPage.ts:53-55](../../app/lib/variantPage.ts#L53-L55) vergelijkt die nu altijd met `null` aan de kant van de subeditie. Met de nieuwe kolommen moet dat `sub.pages_description`, `sub.printer` en `sub.binder` worden. Bij CK zijn ze nog leeg, dus dit is pas voor Folio nodig.

## 4. Hoeveel edities worden inconsistent?

Telling over de hele database (2026-12-10):

| Uitgever | Edities | `is_limited_edition = true` | waarvan zonder subedities | waarvan met subedities |
|---|---:|---:|---:|---:|
| The Folio Society | 2710 | 188 | **66** | 122 |
| Suntup Editions | 96 | 96 | 0 | 96 |
| Curious King | 15 | 15 | 0 | 15 |
| Amaranthine Books | 9 | 9 | 0 | 9 |
| Athenaeum | 21 | 0 | 0 | 0 |

- **Inconsistent zijn alleen de 66 van de Folio Society.** Het zijn limited edities zonder subeditie, en alle 66 hebben een oplage op de editie zelf. Een andere uitgever heeft dit niet.
- **Tijdelijk ook inconsistent:** de 122 + 96 + 9 edities met subedities. Die gaan pas goed als hun uitgever aan de beurt is.
- **Ook gevonden:** 2 Folio-edities staan op `is_limited_edition = false` maar hebben toch een `limited_edition_count`.

## 5. Voor Eric om uit te voeren (alleen lezen)

Met de anon key kan ik views, functies en indexen niet zien. Draai dit in de SQL-editor van Supabase:

```sql
-- Views en functies die een van de twee velden noemen
select 'view' as soort, schemaname || '.' || viewname as naam
from pg_views
where schemaname not in ('pg_catalog', 'information_schema')
  and (definition ilike '%is_limited_edition%' or definition ilike '%limited_edition_count%')
union all
select 'function', n.nspname || '.' || p.proname
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname not in ('pg_catalog', 'information_schema')
  and (pg_get_functiondef(p.oid) ilike '%is_limited_edition%' or pg_get_functiondef(p.oid) ilike '%limited_edition_count%');

-- Constraints en indexen op catalogue_number (vraag 4)
select tablename, indexname, indexdef
from pg_indexes
where schemaname = 'public' and indexdef ilike '%catalogue_number%';
```

Als een van de twee queries `pg_get_functiondef` niet aankan (bij aggregate-functies), voeg dan `and p.prokind = 'f'` toe.

## 6. Kunnen de twee velden op `editions` vervallen?

**Voorstel: ja, als laatste stap, en alleen met akkoord van Eric.** Dat kan pas nadat:

1. alle vier de uitgevers gecorrigeerd zijn, ook de 66 Folio-edities zonder subeditie;
2. [titlePage.ts:243](../../app/lib/titlePage.ts#L243) en [searchQueries.ts:91](../../app/lib/searchQueries.ts#L91) weg zijn, met hun test;
3. de selects en de types opgeruimd zijn;
4. de query van §5 geen view of functie meer toont.

Een oplage voor de hele editie wordt dan, waar nodig, berekend als de som van de oplagen van haar limited editions. Nu toont geen enkele pagina zo'n totaal, behalve de chip van punt 2.

Tot dan is er een veilige tussenstap: een controlequery die geen editie met `is_limited_edition = true` én subedities toelaat. Die zit al in het script van patroon A.
