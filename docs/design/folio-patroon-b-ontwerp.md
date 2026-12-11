# Folio, patroon B: onderzoek en scriptontwerp

**Status (2026-12-11): de eerste ronde is doorgevoerd** (porties 01 t/m 03, alle controles ok; live nagekeken).

Eerste Folio-ronde: **FS-001, FS-002, FS-005, FS-007 t/m FS-014 en FS-016 t/m FS-018 (14 groepen)**; in het
csv `ronde = 1`. FS-003, FS-004 en FS-015 staan in `folio-apart-beoordelen.md` (`ronde = apart`); FS-006
blijft twee edities en is uit het csv gehaald. De stand is op 2026-12-11 via de API gelezen (alleen lezen).
De beslissingen van Eric van 2026-12-11 zijn verwerkt (§2, §3, §6).

**Patroon B in één zin:** de limited editierij L wordt opgeheven. Haar limited subedities verhuizen naar de
gewone editie C (de container), krijgen de gegevens die alleen op L stonden, en `/edition/<L>` verwijst
voortaan met een 308 door naar `/edition/<C>`.

| Groep | C (container) | L (limited editierij) | Bijzonder |
|---|---|---|---|
| FS-001 | E1755 (1999, cat 974; 2 printings) | E3751 (2017, cat 2120) | taal English naar C |
| FS-002 | E1971 (2001) | E3940 (2021) | |
| FS-005 | E3717 | E3989 | S7886 wordt Numbered |
| FS-007 | E3978 (4 printings) | E3875 | geen Numbered (Artist + Lettered) |
| FS-008 | E4073 | E4019 | S7914 wordt Artist; geen Numbered |
| FS-009 | E4092 | E4060 | 7 foto's op L naar S7952 |
| FS-010 | E4130 | E4067 | 14 foto's op L naar S7958 |
| FS-011 | E4140 | E4097 | |
| FS-012 | E4164 | E4109 | |
| FS-013 | E4148 (2 printings, 9 foto's) | E4110 | **proef** |
| FS-014 | E4138 | E4112 | |
| FS-016 | E4195 | E4144 | niet in Folio 78 |
| FS-017 | E4218 | E4160 | niet in Folio 78 |
| FS-018 | E4192 | E4184 | Beagle naar C; niet in Folio 78 |

---

## 1. Jaar van de limited

- `sub_editions.publication_year` **bestaat al**: leeg in alle 5.173 rijen. Het type is via de API niet te
  zien.
- `datacorrectie-schema-folio.sql` (Eric voert het zelf uit) controleert het type (smallint of integer,
  anders stop) en zet het commentaar "leeg = zelfde jaar als de editie". Er komt geen nieuwe kolom.
- Het Folio-script zet op elke verhuisde limited subeditie `publication_year = L.publication_year`, alleen
  als dat jaar verschilt van C. Voorbeeld FS-001: limited 2017, editie 1999.
- Controlequery "edities en limited subedities per jaar": onderaan het schemascript.

### Jaar op de limitedkaart (gebouwd, niet gecommit)

De kaart toont het jaar alleen als het verschilt van het editiejaar: een gedempte regel in IBM Plex Mono
onder de naam. Nu is het jaar overal leeg, dus de site verandert pas zichtbaar na de Folio-correctie.

| Bestand | Wijziging |
|---|---|
| `app/lib/editionPageQuery.ts` | `publication_year` in de select van `sub_editions` |
| `app/lib/editionPage.ts` | `EditionSubRow.publication_year`; `LimitedCard.year`; `ownYear(sub, editionYear)`; `toLimitedCards(subs, title, editionYear)` |
| `components/LimitedEditionCard.tsx` | prop `year`, verborgen als leeg |
| `app/edition/[id]/page.tsx` | geeft het editiejaar door |
| `app/sub-editions/[id]/page.tsx` | geeft het editiejaar door aan de andere kaarten; het jaar in de gele band is dat van de limited, anders dat van de editie. De kruimel naar de editie houdt het editiejaar. |
| `tests/editionPage.test.ts` | jaar gelijk, verschillend, leeg en zonder editiejaar |

De styleguide toont de limitedkaart nog niet; daar is niets aan toegevoegd. De titelpagina toont per editie
alleen het editiejaar; daar verandert niets.

---

## 2. Velden van de limited editierij

| Veld van L | Stand | Waar naartoe |
|---|---|---|
| slipcase, dustjacket, clamshell, size_dimensions, binding_type, typeface | staan al gelijk op de subedities | niets |
| pages_description | verschilt van C in de meeste groepen, leeg op de subs | elke limited sub (alleen als leeg) |
| printer, binder | verschillen in 10 groepen | elke limited sub (alleen als leeg) |
| publisher_url | de productpagina van de limited (9 groepen) | elke limited sub (alleen als leeg) |
| notes | verschillen in alle groepen | **alleen de Numbered-sub** (Eric), alleen als leeg; zonder Numbered de eerste limited: de Artist (FS-007 S7760, FS-008 S7914) |
| publication_year | | elke limited sub, als het verschilt van C (§1) |
| language | alleen FS-001: C leeg, L "English" | C, alleen als leeg (Eric) |
| catalogue_number | bv. 2120 | `edition_redirects.old_catalogue_number`; de subs houden hun eigen nummer (2120.1) |
| details, isbn, folio_number, series_id | leeg op L | niets |
| created_at | | alleen in de back-up |

**Werken:** in alle 14 groepen dezelfde werken op L en C. De work_editions-rijen van L gaan weg.

**Bijdragers** (Eric): alleen toevoegen aan C als de persoon aan beide uitgaven meewerkte.

| Groep | Alleen op L | Beslissing | Wat het script doet |
|---|---|---|---|
| FS-005 | Rose (1969), O'Hanlon (1970) als Introduction; Herbert (2392) als Introduction | Rose en O'Hanlon met rol Editor, Herbert niet | **niets**: Rose en O'Hanlon staan al als Editor op C (E3717) |
| FS-011 | Gaiman (301) | niet | niets |
| FS-017 | Faulks, McDermid, Ferrante, Hustvedt, Weldon | geen enkele | niets |
| FS-018 | Beagle, Peter S. (394), Introduction | toevoegen | 394 Introduction op E4192 (csv: `wijzigt` van de C-rij) |

Wie niet wordt toegevoegd, blijft genoemd in de notes van de Numbered-sub (die komen uit L).

---

## 3. Foto's op de limited editierij zelf

Foto's van een limited subeditie verhuizen mee. Foto's met `edition_id = L` en geen subeditie (Eric):
naar de Numbered-sub, niet als hoofdfoto; mogelijke dubbels alleen melden.

| Groep | Foto's op L | Doel | Hoofdfoto van het doel blijft |
|---|---|---|---|
| FS-009 | 7 (26966 was hoofdfoto) | S7952 Numbered | 27287 |
| FS-010 | 14 (27028 was hoofdfoto) | S7958 Numbered | 27326 |

Elke foto staat in het csv in `wijzigt` van de L-rij, zoals bij patroon A:
`foto 26966: edition_id 4060 → leeg, sub_edition_id leeg → 7952, is_main true → false` (foto's van een
subeditie hebben geen edition_id). Er is dus geen
aparte kolom `fotodoel` nodig. Het rapport meldt ter info foto's van het doel met dezelfde bron.

---

## 4. Doorverwijzing (gebouwd, niet gecommit)

- `edition_redirects` bestaat nog niet; de tabel staat in `datacorrectie-schema-folio.sql`
  (`old_edition_id` pk, `new_edition_id` fk, `old_catalogue_number`, `reason`, `created_at`; RLS aan,
  alleen lezen).
- `app/lib/editionPageQuery.ts`: `getEditionRedirect(id)` leest de tabel. Geeft null als er geen
  doorverwijzing is, als de tabel nog niet bestaat (dan blijft het gewoon een 404) of als ze naar
  zichzelf zou wijzen.
- `app/edition/[id]/page.tsx`: bestaat de editie niet, dan eerst de doorverwijzing opzoeken en
  `permanentRedirect('/edition/<nieuw>')` (308), anders `notFound()`. `generateMetadata` blijft zoals het
  is: bij een doorverwijzing wordt de pagina niet getoond.
- `tests/editionRedirect.test.ts`: gevonden, niet gevonden, tabel ontbreekt, naar zichzelf.
- Moet live staan **vóór** de eerste commit-portie. Volgorde: schemascript, dan deploy van de code, dan de
  proef.
- Opmerkingen (`suggestions`) bewaren `page_path` als tekst ("/edition/3751"); die blijven werken via de
  doorverwijzing. Andere tabellen verwijzen niet naar edities.

---

## 5. Het generatiescript `scripts/genereer-patroon-b.mjs` (gebouwd, niet gecommit)

`node scripts/genereer-patroon-b.mjs` leest het csv en schrijft:

| Bestand | Groepen |
|---|---|
| `docs/design/datacorrectie-folio-01.sql` | FS-013 (proef) |
| `docs/design/datacorrectie-folio-02.sql` | FS-001, 002, 005, 007, 008, 009, 010, 011, 012, 014 |
| `docs/design/datacorrectie-folio-03.sql` | FS-016, 017, 018 |
| `docs/design/datacorrectie-folio-herstel.sql` | alle groepen in de back-up (of één, in blok 1) |

Het script leest de database niet; alle controles zitten in de SQL. Het neemt `parseCsv` over van
`genereer-patroon-a.mjs`; A is niet gewijzigd.

### Invoer

- De Folio-rijen met `ronde = 1`. Per groep één C-rij (rol container), één L-rij (rol limited edition, geen
  `sub_edition_id`) en de subeditierijen; soort en naam uit `voorgestelde_limited_state` en
  `voorgestelde_naam`.
- Uit `wijzigt`: de foto's van L (FS-009, FS-010), de taal van C (FS-001) en de bijdrager (FS-018). Een regel
  die het script niet kent, maakt de groep onbruikbaar (dan schrijft het niets).
- Portie 01 = de groepen met `proef = ja`, daarna per `--porties` (standaard en hoogstens 10).

### Opbouw van één portiescript

1. **Blok 1**: de groepen van de portie (schrap een regel om er een over te slaan). **Blok 2**: het voorstel
   (C, L, catalogusnummer en jaar van L, notes-doel, taal; subs met soort en naam; foto's; bijdragers).
2. **Back-uptabellen** `datacorrectie_fs_backup_editions` (met `rol` C of L), `_sub_editions`, `_photos`,
   `_work_editions`, `_edition_contributors` en het rapport `datacorrectie_fs_rapport`. Elke back-uprij
   bewaart de hele oorspronkelijke rij in kolom `r` (lezen met `(r).id`, `(r).notes`, ...). RLS aan. Ze
   blijven staan tot Eric ze verwijdert.
3. **Controles vooraf** (stop, er is niets gewijzigd): groep al in de back-up; L heeft al een doorverwijzing;
   `edition_redirects` of de jaarkolom ontbreekt; C of L bestaat niet, is niet van Folio, C is limited of L
   niet; catalogusnummer of jaar van L klopt niet met het csv; de subs van L zijn niet precies die uit het csv
   of er is een niet-limited bij; een al ingevulde naam zou overschreven worden; L en C hebben niet dezelfde
   werken; de eigen foto's van L zijn niet precies die uit het csv of het doel is geen sub van L; een bijdrager
   staat niet op L; een andere tabel (foreign key naar `editions`) verwijst nog naar L.
4. **Doel vooraf berekend**: per verhuisde sub alle velden zoals ze na de correctie moeten zijn (lege velden
   aangevuld uit L; notes alleen op het notes-doel; jaar van L als het verschilt van C), per foto van L het doel.
5. **Wijzigingen**: subs naar C met soort, naam en velden; foto's van L naar het notes-doel (de Numbered, of
   de Artist), geen hoofdfoto; taal van C (alleen als leeg); bijdrager van L naar C (rol zoals op L);
   doorverwijzing L → C met het oude catalogusnummer; werk- en bijdragerkoppelingen van L weg; L weg.
6. **Rapport per groep**: de stand voor en na (C, L, doorverwijzing, bijdragers, werken, elke sub met al zijn
   velden, foto's per eigenaar) en de controles 100 t/m 112: L weg, doorverwijzing er, subs en foto's
   allemaal over (niets meer op L), werken en bijdragers kloppen, catalogusnummers gelijk op dat van L na, elke
   sub zoals berekend, notes-doel heeft notes, foto's op hun doel zonder hoofdfoto, hoogstens één hoofdfoto
   per eigenaar en niemand verloor zijn hoofdfoto, taal van C. Ter info (120): foto's met dezelfde bron als
   een foto die al op het doel stond. Over alles heen (ALLE): geen foto zonder eigenaar, geen doorverwijzing
   naar een editie die niet bestaat of vanaf een die nog bestaat.
7. **Eén FOUT houdt de commit tegen**: het script stopt met "CONTROLE MISLUKT" en alles is teruggedraaid.
8. **Blok A** (droogloop, standaard): het rapport als foutmelding, alles teruggedraaid. **Blok B**: commit en
   het rapport als query.

### Herstel

`datacorrectie-folio-herstel.sql` zet terug uit de back-ups, standaard alle groepen, in blok 1 te beperken:
L met hetzelfde id (`overriding system value`, werkt ook als `editions.id` een identity-kolom is) en zijn
werk- en bijdragerkoppelingen; subs en foto's met hun oude velden; de taal van C; de bijdrager die aan C is
toegevoegd weg; de doorverwijzing weg. Daarna moet niets meer afwijken van de back-up (anders stopt het), en
verdwijnen de back-uprijen van die groepen, zodat de correctie opnieuw kan.

### Getest (PGlite, met de echte rijen van de 37 Folio-edities)

- Droogloop portie 01: rapport als fout, niets gewijzigd. Porties 01 t/m 03 als commit: elk 80–100 ms, alle
  controles ok, 14 doorverwijzingen, geen L meer.
- Portie 01 een tweede keer: stopt ("al in de back-up"). Een andere tabel die naar L verwijst: stopt.
- Herstel van alles en van alleen FS-013: de database is weer exact gelijk aan het origineel; daarna kan
  portie 01 opnieuw.
- Drie gesaboteerde scripts (notes niet gezet, hoofdfoto blijft staan, bijdrager niet toegevoegd): telkens
  "CONTROLE MISLUKT" en niets gewijzigd.
- `tests/genereerPatroonB.test.ts` (vitest) leest het echte csv: 14 groepen, notes-doel, porties 1 + 10 + 3,
  onbekende regel in `wijzigt`, droogloop standaard.

### Volgorde

| Stap | Wie | Wat |
|---|---|---|
| 0 | Eric | `datacorrectie-schema-folio.sql` draaien |
| 1 | Eric | code (doorverwijzing en jaar) nakijken, committen en deployen; `/edition/1` moet gewoon werken |
| 2 | Eric | **portie 01 = FS-013 Neuromancer** (proef): droogloop, commit; nakijken — gedaan |
| 3 | Eric | portie 02 (10 groepen) en 03 (3 groepen), elk eerst als droogloop — gedaan |
| 4 | Claude + Eric | FS-003 en FS-004 als eigen script (`folio-apart-beoordelen.md`) |

FS-013 is een goede proef: C heeft printings en eigen foto's, L heeft twee limited subs met foto's, geen
eigen foto's en geen afwijkende bijdragers.

---

## 6. Beslissingen van Eric (2026-12-11) en resterende vragen

- Notes van L zonder Numbered: naar de eerste limited, de Artist (FS-007, FS-008). Verwerkt.
- Back-ups `datacorrectie_fs_*` blijven staan tot Eric ze verwijdert.
- §7 van `voorstel-datacorrectie-edities.md` is bijgewerkt (14 groepen; FS-015 apart; FS-006 twee edities;
  E4131 en E3861 naar de ronde van de 47 en de 66).

Geen open vragen voor de eerste ronde. Voor FS-003 en FS-004: zie `folio-apart-beoordelen.md`.
