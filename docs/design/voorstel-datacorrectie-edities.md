# Datacorrectie: wat is een editie?

Opdracht voor Claude Code. Stand van zaken: stap 1 (schema) en stap 2 (detectie) zijn gedaan, het voorstel staat in `datacorrectie-edities-voorstel.csv` (526 rijen, één bestand voor alle uitgevers). Er is niets in de database gewijzigd en dat blijft zo tot Eric per uitgever het voorstel heeft goedgekeurd. De correctie gebeurt **per uitgever**, telkens met een **proef op één groep** voordat het hele script voor die uitgever draait (§4).

## 1. De definitie (beslist)

Een **editie** is een publicatie van een titel door één uitgever, bepaald door wat je leest en bekijkt:

- de tekst (vertaling, versie, inleiding),
- de illustraties (illustrator),
- de uitgever,
- het eigen boekontwerp (zetwerk, lay-out, formaat).

Verandert er alleen iets aan binding of verpakking (kaft, cassette, clamshell, extra suite, nummering, handtekening), dan is het dezelfde editie:

- **limited edition**: bewust tegelijk gemaakt, met eigen oplage en exclusiviteit (Numbered, Lettered, Artist, Named Edition, Standard, Deluxe, Limited);
- **printing**: een latere herdruk van dezelfde editie, nooit limited.

Een catalogusnummer bepaalt dit niet. Elke editie, limited edition en printing mag een eigen catalogusnummer hebben.

Een editie mag alleen limited editions hebben en geen eigen fysieke vorm (Suntup: artist, numbered en lettered zijn drie limited editions van één editie).

## 2. Wat er echt fout zit (uit de detectie)

Er zijn **twee verschillende patronen**, en dus twee soorten script.

**Patroon A: de vlaggen kloppen niet (Suntup, Curious King, ook Amaranthine).** Elke titel is al één editie, met de limited editions als subedities. Maar:

- de editie zelf staat als limited (`is_limited_edition = true`) met de opgetelde oplage (bv. 1291), terwijl zij een container is;
- alleen de eerste subeditie staat op `is_limited_edition = true`; de latere staan op `false`, hoewel ze limited zijn en een oplage hebben (Suntup 169 subedities, Curious King 17);
- `limited_state_id` is vaak leeg en de naam staat alleen in `impression_label`.

De correctie is dus een **update van vlaggen, soort en naam**. Er verhuizen geen rijen, de edition-id's blijven bestaan en er zijn geen redirects nodig.

**Patroon B: twee edities voor één uitgave (Folio Society).** Een gewone en een limited editie van hetzelfde werk (zelfde illustrator, vertaler, formaat) staan als twee edities. De limited editie is zelf een container met eigen limited subedities (bv. Numbered 500 en Lettered 20). Correctie: de subedities verhuizen naar de gewone editie (alleen `edition_id` verandert), de lege limited editierij wordt verwijderd en krijgt een redirect. Per groep is er precies één gewone editie; er zijn geen gevallen van `printing`.

**Wat het voorstel dekt:** Suntup 96 groepen, Curious King 15, Folio Society 18, Amaranthine 9 (alleen ter info). Athenaeum is in orde. Loeb staat niet in de database.

**Buiten het voorstel, maar wel Folio** (zie §7): 47 limited edities hebben niet-limited subedities (printings van een limited editie, volgens de definitie niet toegestaan) en 66 limited edities hebben helemaal geen subedities.

## 3. Het schema (gelezen) en wat eraan ontbreekt

Het schema-endpoint is met de anon key niet bereikbaar; de kolommen zijn afgeleid uit de rijen (types en NOT NULL zijn dus niet gecontroleerd).

- `editions`: id, publisher_id, series_id, title, isbn, folio_number, publication_year, language, slipcase, dustjacket, clamshell, size_dimensions, pages_description, binding_type, typeface, printer, binder, details, notes, sequence_number, catalogue_number, is_limited_edition, limited_edition_count, publisher_url, created_at.
- `sub_editions`: id, edition_id, impression_number, impression_label, publication_year, limitation_number, isbn, details, sequence_number, catalogue_number, is_limited_edition, limited_edition_count, limited_state_id, publisher_url, slipcase, dustjacket, clamshell, size_dimensions, binding_type, typeface.
- `photos`: id, edition_id, sub_edition_id, storage_path, caption, sort_order, source_type, source, author, copyright_statement, is_main. Koppeltabellen: `work_editions`, `edition_contributors` (rol Illustrator, Introduction, Translator, Editor), `contributors`, `works`. `limited_states` (10): Lettered, Roman Numeral, Numbered, Artist, Deluxe, Deluxe State, Standard, Standard State, Limited, Named Edition.

**Voorstel voor een eerste, alleen toevoegend schema-script** (`docs/design/datacorrectie-schema.sql`, Eric voert het uit vóór de eerste proef; het wijzigt geen bestaande rijen):

- `sub_editions.name` (text, nullable): de naam zoals de uitgever die geeft ("Numbered Edition", "Artist Edition", "Hyde Edition", "Unsigned Edition"). Nu leiden de pagina's de naam af uit de soort plus "edition", en bij een Named Edition uit het stuk vóór de dubbele punt van `impression_label`.
- **Verschil met `limited_state_id`:** de soort (`limited_state_id`, een van de 10 vaste waarden in `limited_states`) is de categorie, waarop we filteren, groeperen en sorteren ("alle lettered editions"). De naam is het label van deze ene limited edition, in de woorden van de uitgever, en dat is wat de bezoeker leest. Meestal volgt de naam uit de soort (Numbered → "Numbered Edition"), maar niet altijd: bij een Named Edition is de naam de eigen naam ("Hyde Edition"), en een edities zonder passende soort ("Unsigned Edition") heeft wel een naam. Een lege soort kan dus bestaan naast een ingevulde naam, en omgekeerd.
- `sub_editions.pages_description`, `printer`, `binder`, `notes` (text, nullable): de velden die bij Folio van de op te heffen limited editierij op de subedities terecht moeten komen en die de pagina van een limited edition al als "afwijkend van de editie" kan tonen.
- `sub_editions.count_note` (text, nullable): een toelichting op de oplage als het getal niet bekend is, bv. "20 copies together with the Signed First Edition". Staat er een `limited_edition_count`, dan is de toelichting niet nodig; staat er geen, dan toont de site de toelichting in plaats van het getal. Eric heeft dit voor Ready Player One gevraagd; het veld is bewust algemeen.
- Niet toevoegen: `language` en `series_id`. Een andere taal is volgens de definitie een andere editie, en de reeks hoort bij de editie.
- `edition_redirects` komt **niet** in dit script. Het is een hulptabel (oude edition-id → nieuwe edition-id, met het oude catalogusnummer) waarmee een link naar een editierij die verdwijnt, blijft werken. Dat gebeurt alleen bij Folio (Patroon B); bij Patroon A blijven alle edition-id's bestaan. De tabel wordt dus pas gemaakt in het script voor Folio.

De pagina's tonen `name` waar ze is ingevuld en vallen anders terug op de huidige afleiding. Bij Patroon A is `name` de enige echte nieuwe informatie op de pagina; zonder dit veld verandert er voor de bezoeker weinig.

**De kolom `voorgestelde_rol` in het csv** is alleen een hulpkolom voor Eric en voor het script; hij komt niet in de database. Bij Patroon A zegt hij niets wat `edition_id` en `sub_edition_id` niet al zeggen (een rij zonder `sub_edition_id` is de container, een rij met is een limited edition). Echt van belang is hij alleen bij Folio, waar hij aanduidt welke editierij wordt opgeheven. Voeg daarom aan het csv een kolom `wijzigt` toe die per rij exact opsomt wat er verandert, als "veld: oud → nieuw" (bv. `is_limited_edition: false → true; limited_state_id: leeg → Lettered; name: leeg → Lettered Edition`). Daarop beoordeelt Eric.

## 4. Werkwijze: per uitgever, met proef

**Volgorde:** Curious King (de kleinste), daarna Suntup (en dan Amaranthine met hetzelfde script, als Eric dat wil), daarna Folio Society. Een uitgever is pas klaar als Eric de controle heeft goedgekeurd; pas dan begint de volgende.

**Per uitgever** (je slaat geen stap over):

1. Eric keurt de rijen van die uitgever in het csv goed of past ze aan.
2. Eén script per uitgever, in een transactie, met als parameter de lijst van groep-id's (nooit "alles" hard in het script). Drie rondes:
   - **Droogloop**: het script voor de proefgroep eindigt met `rollback` en toont de controlequery's (voor/na). Er verandert niets.
   - **Proef**: dezelfde groep met `commit`. Kies een groep mét foto's, anders test je de fotoweergave niet (SU-004 Horns heeft er geen: kies voor Suntup een andere proefgroep; CK-002 en FS-013 hebben wel foto's). Eric kijkt op de site naar de editiepagina, de titelpagina, de fotopagina en, bij Folio, de oude link.
   - **Rest van de uitgever**, in één keer, met dezelfde controlequery's. Eric keurt goed.
3. Naast het script komt een **herstelscript per groep** dat de back-uptabellen gebruikt om een groep terug te zetten (bij Folio ook de redirects en de heropgebouwde limited editierij).

De proef is niet optioneel.

**Status (2026-12-10): Curious King is klaar.** Alle 15 groepen (CK-001 t/m CK-015) zijn doorgevoerd met `datacorrectie-curious-king.sql`, in vier porties na een droogloop per portie, met alle controles op `ok`. De back-uptabellen `datacorrectie_ck_*` bestaan nog en blijven bestaan tot Eric ze opruimt. Lessen voor de volgende uitgevers:

- De SQL-editor van Supabase breekt na ongeveer een minuut af ("upstream timeout"). Verwerk daarom maximaal vier groepen per run (Curious King: 14 groepen in één keer lukte niet). Het script is per editie onafhankelijk, dus porties kunnen elk afzonderlijk als droogloop en daarna als commit draaien, in elke volgorde.
- Bij een groot aantal groepen (Suntup: 96) vraagt dat om een script dat de edities in porties aanpakt of sneller wordt gemaakt, bijvoorbeeld met `union all` in plaats van `or` bij de foto's en door de stand eenmaal op te slaan.
- Onbekende oplage: `limited_edition_count` blijft leeg, `count_note` toont de toelichting en het gekende totaal komt in `notes` van de editie (Ready Player One).
- De `notes` en `impression_label` bevatten onderzoeksnotities en citaten van personen (bv. gebruikersnamen van Reddit) die op de pagina verschijnen. Dat is een aparte opruimronde met een eigen csv ter goedkeuring.
- Het limited-filter bij zoeken heeft nog de tijdelijke "of editievlag" voor de 66 Folio-edities zonder subeditie; die vervalt na de Folio-correctie.

**Status (2026-12-11): Amaranthine en Suntup zijn klaar.** Amaranthine (9 groepen) met `datacorrectie-amaranthine.sql`: proef op 704, daarna de andere acht. Suntup (96 groepen) met `datacorrectie-suntup-01.sql` t/m `-10.sql`: proef SU-002 en SU-039, daarna porties van 10 en de laatste drie van 12, elk eerst als droogloop, met alle controles op `ok`. Resultaat Suntup: 94 Numbered, 93 Lettered, 70 Artist, 7 Roman Numeral en 1 Classic Edition (S353, soort Artist). De beslissingen staan in `suntup-nakijken.md`. De back-uptabellen `datacorrectie_am_*` en `datacorrectie_su_*` blijven bestaan tot Eric ze opruimt. Lessen:

- De scripts komen nu uit `scripts/genereer-patroon-a.mjs` en het csv. Met `--porties N` krijgt elke portie een eigen script met alleen haar gegevens; `--vanaf` en `--eerste` genereren de rest opnieuw zonder de porties die al gedraaid hebben te hernummeren.
- Met `union all` bij de foto's en de stand eenmaal per run duurt een portie van 10 tot 12 groepen een paar seconden. De grens staat op 12 per run.
- Lees de `notes` van de editie naast de gokken: bij S217 zei de droogloop "Artist" (stofomslag), de notes "The Numbered Edition (250 copies". Een controle van alle Suntup-notes vond verder geen tegenspraak (224 van 225 treffers klopten).
- Na de correctie kan de editiepagina de soort tonen; ze sorteert de limited editions op `limited_states.sort_order` (Lettered, Roman Numeral, Numbered, Artist, ...).

**Status (2026-12-11): Folio, eerste ronde (patroon B) is klaar.** 14 groepen (FS-001, FS-002, FS-005, FS-007 t/m FS-014, FS-016 t/m FS-018) met `datacorrectie-folio-01.sql` t/m `-03.sql` uit `scripts/genereer-patroon-b.mjs`: proef FS-013 Neuromancer, daarna 10 en 3 groepen, elk eerst als droogloop, met alle controles op `ok`. Vooraf liep `datacorrectie-schema-folio.sql` (`edition_redirects`, commentaar op `sub_editions.publication_year`) en ging de code live die een opgeheven editie met een 308 doorstuurt en het eigen jaar van een limited op haar kaart toont. Resultaat: 14 limited editierijen opgeheven, elk met een doorverwijzing naar de gewone editie (oud catalogusnummer bewaard); hun 28 limited subedities staan onder de gewone editie, met de velden van de opgeheven rij en hun eigen jaar; S7886 is Numbered, S7914 Artist; de notes staan op de Numbered (bij FS-007 en FS-008 op de Artist); de 21 eigen foto's van FS-009 en FS-010 staan op de Numbered; E1755 kreeg taal English en E4192 bijdrager Beagle. Geen foto zonder eigenaar. Controle achteraf (alleen lezen, live data tegen het csv en de momentopname van vooraf, en /edition/<L> op productie): alle 14 groepen ok, elke /edition/<L> geeft een 308 naar C. De back-uptabellen `datacorrectie_fs_*` blijven bestaan tot Eric ze opruimt. Nog open voor Folio: FS-003 en FS-004 (eigen script, `folio-apart-beoordelen.md`), de zinnen in de notes voor FS-006 en FS-015, en de ronde van de 47 en de 66 (met E4131 en E3861). Lessen:

- Een back-uprij met de hele oorspronkelijke rij in één kolom (`r`) maakt het herstel van een verwijderde rij eenvoudig: `insert ... overriding system value select (r).*`.
- De verwachte toestand vooraf berekenen (`fs_doel_sub`) en na de wijziging vergelijken, maakt de controles kort en exact. In PGlite getest met drie gesaboteerde scripts: elke afwijking hield de commit tegen.

## 5. Regels voor alle scripts

**Catalogusnummers worden nooit hernummerd of verwijderd.** Een catalogusnummer is een identificatie, geen volgnummer.

- Curious King, Suntup en Amaranthine: de nummers (editie 4, subedities 4.1, 4.2, 4.3) hebben we zelf aangemaakt en blijven zoals ze zijn.
- Folio Society: de nummers komen uit de catalogi. Een limited subeditie die naar de gewone editie verhuist, behoudt haar eigen nummer (2476.1 blijft 2476.1; ze schuift niet op naar 2513.x). De gewone editie behoudt 2513. Het nummer van de op te heffen limited editierij (2476.0 of een heel nummer als 812) gaat niet verloren: het komt als `old_catalogue_number` in `edition_redirects`. Een limited editierij met alleen een heel nummer en geen subedities (de 66 uit §7) wordt later een subeditie die dat hele nummer overneemt (812), niet 812.1.
- Subedities met een heel nummer (Folio) naast subedities met een ".1" (de rest) zijn dus bewust en toegestaan. Pas bij een eventuele latere first printing (§8) wordt hernummeren een vraag, en dan beslist Eric dat apart.
- Controleer vóór elk script of `catalogue_number` een uniek-constraint of index heeft (per editie of globaal), en meld dubbele nummers binnen één editie na de verhuizing. Er bestaan al dubbele nummers (79 binnen één editie bij `sub_editions`, 62 over `editions` heen; bij Curious King geen enkele): die blijven zoals ze zijn, maar geen script mag er nieuwe maken, vooral niet de verhuizing bij Folio. De controlequery's tonen de verzameling catalogusnummers voor en na: die moet gelijk zijn, behalve de nummers van opgeheven editierijen, die in `edition_redirects` staan.

**Oplage van de container nooit zomaar op null.** Vóór `limited_edition_count` van een container op null gaat, vergelijkt het script hem met de som van de oplagen van de subedities. Is hij gelijk (de meeste groepen), dan verdwijnt er niets. Is hij niet gelijk of mist een subeditie haar oplage, dan meldt het script dat in de opmerking en stopt het voor die groep, tenzij Eric voor die groep heeft bepaald hoe het totaal bewaard blijft (zoals bij CK-001: onbekende oplagen blijven null, de toelichting komt in `count_note` en het gekende totaal in `notes`). Voorbeeld: Ready Player One (CK-001) heeft 26 op de editie, subedities met 6 en twee zonder oplage; de 26 hoort waarschijnlijk bij één subeditie en moet daar eerst naartoe.

**Gevolgen van `is_limited_edition = false` op de container: eerst onderzoeken.** De editie is dan niet meer limited in de database, en alles in de code dat die vlag of `limited_edition_count` op editieniveau leest, gedraagt zich anders. Doe vóór de proef een impactanalyse en toon die aan Eric:

- zoek elk gebruik van `editions.is_limited_edition` en `editions.limited_edition_count` in de code, queries, views, rpc's en filters (limited-filter, zoeken, sorteren, de tellingen en Gloed-blokken op home en overzichten, kaarten, de limited-state-weergave);
- beschrijf per plaats wat er verandert en of het moet worden aangepast. De bedoeling is dat "heeft limited editions" overal afgeleid wordt uit de subedities, en dat de oplage van een editie de som van die van haar limited editions is;
- tel hoeveel edities in de hele database nog `is_limited_edition = true` hebben zonder subedities (naast de 66 van Folio): die zijn na deze regel inconsistent;
- stel voor of de twee velden op `editions` daarna kunnen vervallen (pas aan het eind, nadat niets ze nog leest, en alleen met Erics akkoord).

## 6. Scripts

**Patroon A (Curious King, Suntup, Amaranthine).** Per groep:

- zet de editie zelf op `is_limited_edition = false` en `limited_edition_count = null` (zij is een container); controleer eerst of `binding_type`, formaat, includes enz. op de editie iets zeggen over de eerste limited edition alleen; laat gemeenschappelijke gegevens staan en meld afwijkingen;
- zet `is_limited_edition = true` op alle subedities die in het csv als `limited edition` staan;
- vul `limited_state_id` en `name` in (kolommen `voorgestelde_limited_state` en `voorgestelde_naam`);
- verplaats een foto die op de editie zelf staat naar de subeditie die Eric kiest (`photos.edition_id` wordt `photos.sub_edition_id`, `is_main` blijft zoals het was als er nog geen hoofdfoto op die subeditie is);
- bewaar eerst een back-up van de betrokken rijen van `editions`, `sub_editions` en `photos`; eindig met controlequery's (aantal limited subedities per groep, geen editie met `is_limited_edition = true` die subedities heeft, geen foto zonder eigenaar).

**Patroon B (Folio).** Per groep:

- verhuis de limited subedities van de limited editierij naar de gewone editie (`sub_editions.edition_id`);
- zet printer, binder, pages_description en notes van de op te heffen editierij op elke verhuisde subeditie (alleen als de subeditie ze nog niet zelf heeft);
- verplaats foto's die op de limited editierij zelf staan naar een subeditie (Eric kiest; twee groepen hebben er 7 en 14);
- schrijf de mapping oude edition-id → gewone edition-id in `edition_redirects`, en verwijder daarna pas de lege editierij (ook de rijen in `work_editions` en `edition_contributors`, na back-up);
- vul `limited_state_id` en `name` in zoals bij A;
- eindig met controlequery's (aantal edities, subedities en foto's voor en na, geen subeditie zonder container, geen foto zonder eigenaar, elke redirect wijst naar een bestaande editie).

**Code (vóór de proef van de eerste uitgever; daarna alleen nog bij Folio):** toon `name` waar ingevuld; laat de editiepagina een oude edition-id uit `edition_redirects` doorsturen met een 308 (bij Folio); controleer of de limited-state-weergave en de Gloed-blokken kloppen met de nieuwe vlaggen.

## 7. Open punten voor Eric

Elk punt heeft een voorstel; Eric bevestigt of past aan.

- **Schema-script (§3)**: Eric is akkoord met de vijf nieuwe kolommen op `sub_editions` (name, pages_description, printer, binder, notes); `count_note` is een zesde, door Eric gevraagd voor Ready Player One. `edition_redirects` komt pas bij Folio.
- **Ready Player One (CK-001), beslist door Eric** op basis van de eigen namen van Curious King: subeditie 595 heet "Unsigned First Edition", 596 "Signed First Edition" en 1483 "Deluxe Edition" (de uitgever zegt "Deluxe, limited to 6 pieces"). Soort van 595 en 596: `Standard`; van 1483: `Deluxe`. Het csv had 596 als Lettered voorgesteld: dat is fout, pas het aan. Oplagen: Deluxe 6; in totaal 26 exemplaren, dus Signed en Unsigned samen 20; de verdeling is niet bekend (de meeste Standard-exemplaren zijn ook Signed). **Onbekende oplagen blijven leeg (null), nooit geschat.** In `count_note` van 595 komt "20 copies together with the Signed First Edition" en in die van 596 "20 copies together with the Unsigned First Edition". Het totaal komt bovendien in `notes` van de editie ("26 copies in total: 6 Deluxe and 20 Signed or Unsigned First Edition, split unknown, the majority signed"), zodat de container-oplage van 26 pas daarna op null gaat. De foto die op de editie zelf staat, gaat naar de Deluxe Edition (1483).
- **Suntup: 239 gokken** (soort afgeleid uit oplage 26 = Lettered, "dust jacket" = Artist, of de positie). Het csv krijgt een kolom `zekerheid` (zeker of gok) en de rijen staan per reden gegroepeerd, zodat Eric alleen de gokken nakijkt. In 13 groepen komt Artist twee keer voor: Claude Code stelt per groep voor welke eigenlijk Numbered is. Bij 5 rijen is de soort onbekend.
- **Folio: het criterium is de catalogus, niet het jaarverschil (beslist door Eric, 2026-12-11).** Of een limited editie en een gewone editie dezelfde editie zijn, bepaalt wat Folio 78 zelf zegt: "As item X but …", "A limited edition of item X" en "Based on Folio's first edition (item X)" betekenen dezelfde editie; "reset", "now in two volumes" of een andere zetter betekenen een aparte editie. Een jaarverschil is alleen een reden om te controleren. Daarom worden FS-001 Monte Cristo (18 jaar) en FS-002 Three Musketeers (20 jaar) wél samengevoegd: de catalogus zegt "Based on Folio's first edition", zelfde tekst, inleiding en illustrator. De limited subeditie behoudt haar eigen jaartal. Per groep komt de relatiezin uit Folio 78 in het voorstel (kolom `catalogus_relatie`).
- **Folio, eerste ronde** (bijgewerkt 2026-12-11) = FS-001, FS-002, FS-005, FS-007 t/m FS-014 en FS-016 t/m FS-018 (14 groepen; in het csv `ronde = 1`), met `scripts/genereer-patroon-b.mjs`; proef FS-013. **Apart, met een eigen mini-voorstel** in `folio-apart-beoordelen.md` (`ronde = apart`): FS-003 Bible (1696 is een eigen editie; S7242 wordt haar Numbered, de Jubilee 1793 wordt een limited subeditie ervan) en FS-004 Moby-Dick (samenvoegen in E3179, editiejaar 2009; de uitgave van 2017 wordt printing S7052). **Aparte editie, geen correctie**: FS-015 Poe (2539 is "in one volume", de limited twee delen) en FS-006 Book of the New Sun (2307 is "reset for two volumes"; uit het csv gehaald).
- **Oorspronkelijke lijst van uitzonderingen**: FS-003 Bible (geen illustrator, twee kruisverwijzingen: S7242 dubbel van E3326 en S7320 dubbel van de Jubilee Bible E3423), FS-004 Moby-Dick (de limited editie heeft een niet-limited subeditie S7052, wat niet mag), en Gormenghast (net buiten de marge van 5 mm bij het formaat). S7886 mist een soort.
- **Folio: de 47 en de 66** (zie §2). De 47 zijn printings van een limited editie; dat mag volgens de definitie niet, dus hoort elke printing bij een gewone editie of is hij een aparte limited edition. De 66 hebben geen subeditie: een editie die alleen uit limited editions bestaat en nog geen subeditie heeft, krijgt er een bij die haar eigen fysieke gegevens overneemt. Dat raakt de vraag van §8. Folio is pas klaar als ook deze twee beslist zijn, in een eigen voorstel.
  - **Ronde C1 gedraaid (2026-12-12):** de 32 limited edities met één soort exemplaren en nog geen subeditie (`datacorrectie-folio-c1-01.sql` t/m `-05.sql`, `scripts/genereer-folio-c1.mjs`, onderzoek en besluiten in `folio-ronde-47-66.md`). Elk werd een container met één limited subeditie die het hele catalogusnummer overneemt; E1668 kreeg 1002.5.1, E874 kreeg 407.0 (gedeeld met 34 subedities van de toneelstukken, die onaangeroerd bleven). Nagekeken op de live gegevens: alle 32 ok. Daarna nog 82 Folio-edities limited: C2 30, Letterpress Shakespeare 39, B3 3, FS-003 1 (E3326), apart 2 (E2743, E3127), vlag 2, klein 2, heruitgave 2, dubbel 1 (tabel in `folio-ronde-47-66.md`, "Stand na C1"). 34 daarvan hebben nog geen subeditie, dus de tijdelijke "of editievlag" in het limited-filter blijft nodig.
  - **Ronde C2 gedraaid (2026-12-12):** de 30 limited edities met twee soorten exemplaren (`datacorrectie-folio-c2-01.sql` t/m `-05.sql`, `scripts/genereer-folio-c2.mjs`). Elk werd een container met Numbered of Limited C.1 (fysieke velden en foto's) en Lettered of Roman Numeral C.2; E3666 kreeg één Limited 1000 met het hele nummer 2036. Nagekeken op de live gegevens: alle 59 subedities gelijk aan het csv, alle 403 foto's op C.1. Daarna nog **52 Folio-edities limited**: Letterpress Shakespeare 39, B3 3, FS-003 1 (E3326), apart 2 (E2743, E3127), ronde D 7 (E796, E1277, E327, E2003, E3267, E3348, E3400). Vier daarvan hebben nog geen subeditie (E796, E1277, E2889, E3423), dus de tijdelijke "of editievlag" in het limited-filter blijft nodig.
  - **Voorstellen, nog niets gegenereerd:** ronde D in `folio-ronde-47-66.md` (vijf vragen) en de Letterpress Shakespeare in `folio-letterpress-shakespeare.md` (acht vragen).
  - **Open voor Eric:** de 34 subedities met 407 (zo laten of later naar E874 laten verwijzen); E2743 Pepys (nummer 1143.1 of 1143, S6229 weg); E3127 en het portfolio 1730 (S7243 en S7286 weg, daarna Numbered 1501.1 en Lettered 1501.2); de tweede opschoning van werkopmerkingen (beoordeeld; `notes-opruimen-2-01.sql` t/m `-04.sql` klaar, niet gedraaid); de vragen bij ronde D en bij de Letterpress Shakespeare.
  - **Ook in die ronde: E4131 (FS-015 Poe, limited) en E3861 (FS-006 New Sun, limited).** Ze blijven eigen edities met alleen limited subedities; hun `is_limited_edition` moet daar false worden (container), net als bij Suntup.
  - **Derde groep: 61 limited editierijen met alleen limited subedities** (gemeten 2026-12-11, los van de 47 en de 66). Ze zijn edities zonder eigen fysieke vorm zoals bij Suntup: geen First printing, wel de vlag false (patroon A). Daarbij: 57 hebben geen oplage op de editie, 3 de som van de subedities en E2939 (Luttrell Psalter) 1480 tegen een som van 1500; 6 hebben eigen foto's die naar een subeditie moeten (E3552, E3558, E3566, E3580, E4010, E4145); 5 subedities missen een soort (bij E2240, E2929, E3010, E3048, E3653). Bij 14 bestaat een gewone editie met dezelfde werken en illustrator die nooit beoordeeld is; volgens de catalogustekst zijn E4010 → E4089 (Gormenghast), E4108 → E4175 (Nineteen Eighty-Four), E4145 → E4189 (Great Gatsby) en E3939 → E4200 (Histories) waarschijnlijk patroon B, en E3920 → E3598 (Dune) en E3048 → E3803 (Four Gospels) twijfel ("based on", ander formaat). E3326 en E4131 zitten al in de aparte groepen.
  - **Beslist door Eric (2026-12-11), klaar om te draaien:** patroon B ronde 2 = FS-019 Gormenghast (E4010 → E4089) en FS-020 Nineteen Eighty-Four (E4108 → E4175), `datacorrectie-folio-ronde2-01.sql` en `-herstel.sql` (`genereer-patroon-b.mjs --ronde 2 --bestand folio-ronde2`). Gatsby en Histories blijven apart (geen "As catalogue number"-zin), Dune en The Four Gospels ook (zie `folio-apart-beoordelen.md`). De overige 58 (`ronde = A`, groepen FA-001 t/m FA-058; E3326 blijft bij FS-003) met patroon A: `datacorrectie-folio-a-01.sql` (proef FA-008, E3552 met 15 foto's) t/m `-07.sql` en `-herstel.sql` (`genereer-patroon-a.mjs --uitgever "The Folio Society" --prefix fa --bestand folio-a --ronde A --porties 10`). Nieuwe csv-kolom `fotodoel`. E2939: oplage 1480 goedgekeurd (som 1500 = 1480 genummerd + 20 lettered, Folio 78). 8 subedities met zekerheid gok (FA-002, -003, -005, -007, -012, -013) wachten op Erics oordeel vóór portie 02. **Oordeel Eric (2026-12-11):** de 6 gokken van FA-002, -003, -012 en -013 zijn goed (ook de namen Half-bound en Full-bound Edition bij E3603) en staan nu op zeker. FA-005 Holkham Bible (E3010) en FA-007 The Four Gospels (E3048) hebben elk twee subedities, Numbered en Lettered. Patroon A kan geen subeditie toevoegen, dus ze gingen uit ronde A (`ronde = lettered`, nog 56 groepen; porties 02 t/m 07 opnieuw gegenereerd, portie 01 ongewijzigd) naar `datacorrectie-folio-lettered.sql` en `-herstel.sql` (`scripts/genereer-lettered.mjs`): de bestaande subeditie wordt Numbered (1750 en 2750), er komt een Lettered bij (25, 1384.2 en 1422.2, label "25 lettered copies not for sale"), de editie wordt een container; foto's blijven op de Numbered. **Gedraaid 2026-12-11:** alle controles ok, nieuwe Lettered S8107 (1384.2) en S8108 (1422.2). **Ronde A klaar (2026-12-11):** porties 01 t/m 07 gecommit (56 groepen), alle controles ok; controle achteraf op de live data: alle 56 edities container, alle subedities met de voorgestelde naam. Daarna nog 48 Folio-edities die limited zijn mét subedities. **W258 hersteld (2026-12-11, `datacorrectie-w258.sql`):** W258 The Histories had ook Thucydides en Polybius als auteur; E2919 en E4038 hangen nu aan W995 (Thucydides), E3498 The Rise of Rome aan het nieuwe werk W2704 (Polybius, Histories); W258 heeft alleen Herodotus met E523, E1207, E2920, E3939 en E4200. Alle controles ok, titelpagina's op productie nagekeken. Na FS-020 heeft E4175 geen printing: `datacorrectie-folio-first-printing-02.sql` maakt First printing 2541.1 (pas na de commit van FS-020; vooraf stopt het script vanzelf).
- **Amaranthine**: meenemen met het script van Suntup (voorstel: ja).

## 8. Apart spoor: de first printing (nog niet uitvoeren)

Eric merkt op dat een editie die we een container noemen minstens één subeditie zou moeten hebben, namelijk de first printing, en vermoedt dat dat nu niet zo is. Dit is een tweede vraag, los van de correctie hierboven, en gaat pas door als Eric dat beslist.

- **Nu alleen meten, alleen lezen.** Tel per uitgever hoeveel edities geen enkele niet-limited subeditie hebben, hoeveel alleen limited subedities hebben en hoeveel een of meer printings. Zet dat in `docs/design/first-printing-meting.md`.
- **Waarom het een beslissing is:** nu draagt de editie zelf de fysieke gegevens (binding, formaat, pagina's, includes, isbn) en is een printing een latere herdruk. Een editie zonder printings is dan de first printing zelf. Wordt de first printing een eigen subeditie, dan wordt de editie een pure container, verhuizen de fysieke gegevens en de foto's mee en moeten editie-, titel- en foto-pagina's, de printingtabel en de redirects anders. Dat is groter dan de correctie hierboven.
- **Twee richtingen, voor later:** (A) de first printing blijft impliciet: de editie toont haar eigen gegevens en `Printings` bevat alleen latere herdrukken; (B) de first printing wordt een subeditie die bij elke editie hoort en de editie wordt een pure container. Eric beslist, bij voorkeur nadat de limited editions kloppen en de meting er ligt.
- **Eerste stap, gedraaid op 2026-12-11 (alle controles ok; nieuwe subedities S8095 t/m S8102):** de 8 gewone Folio-edities uit ronde 1 die limited editions hebben maar geen printing (E3717, E4092, E4138, E4140, E4164, E4192, E4195, E4218) krijgen elk één niet-limited subeditie "First printing: {jaar van de editie}", jaar leeg, `sequence_number` 1, catalogusnummer C.1 (2458.0 → 2458.1, 2086 → 2086.1; nergens dubbel), met binding, slipcase, dustjacket, clamshell, formaat en lettertype van de editie; de rest blijft leeg en de editie zelf verandert niet. Apart script, geen uitbreiding van de porties: `datacorrectie-folio-first-printing.sql` (droogloop, commit, logboek `datacorrectie_fs_first_printing`, back-up in `datacorrectie_fs_backup_editions`, rapport) en `-first-printing-herstel.sql`, uit `scripts/genereer-first-printing.mjs`. Daarna kan de regel voor de standard-kaart "heeft een niet-limited subeditie" worden (zie Editiepagina in DESIGN.md); nu tellen eigen foto's nog mee.

## 9. Beperkingen

- Geen enkele wijziging in de database of de gegevens zonder goedgekeurd csv van die uitgever.
- Geen uitgever tegelijk met een andere; geen volledig script voordat de proef is goedgekeurd.
- Geen automatische samenvoeging van niet-limited dubbels (`printing`): dat blijft een voorstel.
- Verwijder geen rijen zonder back-up, mapping en herstelscript.
- De first printing (§8) wordt niet aangepast zonder aparte beslissing van Eric.

Zie `DESIGN.md` §7 ("Wat is een editie?") en de About-pagina voor dezelfde definitie in gewone taal.
