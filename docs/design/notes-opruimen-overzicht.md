# Notes opruimen: overzicht van het voorstel (herzien)

Bij `notes-opruimen-voorstel.csv` (alleen rijen die veranderen). Deze versie vervangt de eerste. De opdracht is nu smaller: alleen werknotities over de database of het onderzoek gaan weg, plus de medische gegevens. Gebaseerd op de database van 10 december 2026, uitsluitend gelezen (GET's); er is niets gewijzigd. De SQL volgt pas na goedkeuring van het csv.

## Regels van deze versie

**Blijft ongewijzigd staan:**

- alle bronvermeldingen en bronvoorvoegsels: u/…, LibraryThing wiki, TheBookExaminer.com, foliosociety.com, Collectible Book Vault, Folio 78, Folio 21 en andere bibliografieën, ook tussen haakjes;
- citaten uit bibliografieën en van forumgebruikers;
- publicatiedatums van foliosociety.com;
- de rechtenzinnen van Curious King;
- overlijdens;
- speculatie die al als zodanig is uitgedrukt ("possibly", "probably", "likely");
- opmerkingen over een DISCREPANCY tussen bronnen;
- de printings S724 t/m S728 (Dickens' London, editie 658).

**Gaat weg** (hele zin, deelzin, staart na een gedachtestreep, tekst tussen haakjes of voorvoegsel):

- verwijzingen naar het brongegevensbestand;
- het voorvoegsel "Reference/main tier, added as an explicit Subedition_1 …" (wat erna komt blijft staan);
- "Count of N back-calculated …";
- de datumstempel "CONFIRMED 2026-08-17": alleen die woorden, het feit en de bron erna blijven staan;
- andere werknotities over de database of het onderzoek;
- de drie medische gegevens.

**Controles:**

- Een script controleert bij elke rij dat de voorgestelde tekst alleen woorden van de huidige tekst bevat, in dezelfde volgorde.
- De enige toevoeging is een hoofdletter wanneer het begin van een zin wegvalt.
- Eén uitzondering, editie 372. Daar stond "Subeditions 2-5Reissued" aan elkaar geplakt. Na het weghalen van "all four now recorded as Subeditions 2-5" staat er "(not seen) Reissued", met één spatie ertussen.
- Vier rijen zijn met de hand begrensd, omdat een werknotitie zonder punt vastplakte aan een feit of bronvermelding: 741, 982, 1028 en 1185. Bij 370 en 372 gaat alleen "all four now recorded as Subeditions 2-5" weg.

## Aantallen

| Uitgever | Rijen | a werknotities | d medisch | twijfel |
|---|---:|---:|---:|---:|
| The Folio Society | 217 | 217 | 0 | 53 |
| Curious King | 33 | 32 | 3 | 6 |
| Amaranthine Books | 10 | 10 | 0 | 2 |
| Suntup Editions | 0 | 0 | 0 | 0 |
| **Totaal** | **260** | **259** | **3** | **61** |

- Geen enkel veld wordt leeg.
- "Twijfel" betekent: het weggesneden stuk bevat naast de werknotitie ook een bronvermelding of een feit, of het veld verliest meer dan 60 % van zijn tekst.

Per veld:

| Uitgever | editions.notes | editions.details | sub_editions.impression_label |
|---|---:|---:|---:|
| The Folio Society | 152 | 0 | 65 |
| Curious King | 6 | 8 | 19 |
| Amaranthine Books | 9 | 0 | 1 |

## Per soort fragment

Aantal weggesneden stukken. Een rij kan er meer dan één bevatten.

| Soort fragment | Folio | CK | Amaranthine | Totaal |
|---|---:|---:|---:|---:|
| "not treated as a subedition", "no subedition created" en andere keuzes over subedities | 54 | 7 | 3 | 64 |
| Plaatsing in Folio 78 en databasevelden ("structurally placed", publication_year, Original_language, authorative_source, row, column) | 53 | 2 | 4 | 59 |
| Verwijzing naar het brongegevensbestand (Folio_NNNN.xlsx, Edition_sequence, "sequence N", Edition_catalogue) | 51 | 0 | 0 | 51 |
| "not yet built", "not yet catalogued" (vooruitverwijzingen naar nog niet ingevoerde jaren) | 36 | 0 | 0 | 36 |
| "Production tracker (checked …)", "worth tracking", "for this record", "not otherwise explored" en overige werknotities | 13 | 17 | 5 | 35 |
| "recorded here", "noted here", "kept here", "assigned here" | 23 | 2 | 2 | 27 |
| Onderzoeksgaten ("left blank rather than guessed", "not stated in currently available site text", "any source found", "not individually verified") | 7 | 9 | 6 | 22 |
| Voorvoegsel "Reference/main tier, added as an explicit Subedition_1 …" | 0 | 14 | 0 | 14 |
| "Count of N back-calculated from the catalogue-level limited_edition_count …" | 0 | 12 | 0 | 12 |
| Datumstempel "CONFIRMED 2026-08-17" | 0 | 4 | 0 | 4 |
| Medisch gegeven | 0 | 3 | 0 | 3 |

## Medische gegevens (beslist: gaan weg, zekerheid "zeker")

- **605 (The Blade Itself)**, de hele zin: "Illustrator Tommy Arnold reportedly had health issues that delayed later series artwork (per the book's own page text)."
- **609 (Legend)**, de hele zin over de kankerdiagnose van David Gemmell, inclusief "the fortress's fate mirrors his own (negative) result".
- **611 (The Hitchhiker's Guide)**, alleen "due to ill health". "Marbler change: Freya Scott of Paperwilds became unable to continue the marbling work." blijft staan.

**Andere medische vermeldingen** (gezocht in alle uitgevers op health, ill, illness, cancer, diagnosis, surgery, disease, hospital enz.). Alleen gemeld, niets gewijzigd. Er is maar één echte vermelding over een met naam genoemde persoon:

| Editie | Tekst | Beoordeling |
|---|---|---|
| Folio 1543 | "Blake's illustrations, despite being made during his final years when his health was failing, are vigorous and profound; …" | Historisch gegeven over William Blake (†1827), uit de bibliografie. |

De andere treffers zijn geen persoonsgegevens:

- 1217: Great Ormond Street Hospital, als begunstigde van Barrie;
- 2100 en 3683: het onderwerp van het boek (ziekte, medische geschiedenis);
- 3662: Latijnse titel.

"blind" komt veel voor, maar als bindersterm ("blind stamped").

## Velden die meer dan 60 % verliezen (twijfel)

| Rij | Verlies | Wat er overblijft |
|---|---:|---|
| CK editie 604 details | 74 % | De rebind-uitleg en "Announced Jan 2021 (…)". Weg zijn de werknotities over ontbrekende prijzen, de 26-exemplarenstructuur en URL's. |
| CK editie 607 details | 66 % | De citaten van de uitgeverspagina en de prijzen. Weg zijn "Treated here as …", "SITE-WIDE NAMING QUIRK …" en "This catalogue keeps …". |
| CK editie 618 details | 61 % | "All editions signed by the artist …". Weg is "'Introduction' column used for the afterword contributor …". |
| Folio subeditie 152 | 72 % | "Second edition (1960, Folio 78 item 148.5): gilt central panel omitted from the blocking, reset throughout." |
| Folio subeditie 982 | 76 % | "Third edition: 1972, item 318." |
| Folio subeditie 1417 | 62 % | Het label en het Folio 78-citaat. Weg is de notitie "[2026-08-25, cross-reference completed:] …". |

## Te beslissen: zinnen van het type "Folio 78 itself omits …"

184 zinnen die vergelijken wat Folio 78 wel of niet vermeldt ("not stated by Folio 78", "Folio 78 itself omits", "Folio 78's own …", "Folio 78 does not …"). Ze kunnen een werknotitie zijn, of een waardevolle opmerking over de bibliografie. Ze staan **niet** in het csv en zijn ongewijzigd. De volledige lijst staat in bijlage A.

## Te melden: beweringen of beoordelingen zonder herkenbare bron

Zinnen met een beoordeling of aanvullende bewering van derden zonder bron erbij ("collectors report", "reportedly", "this reviewer", "it is said", "regarded as"). Ze staan **niet** in het csv en zijn ongewijzigd; Eric wil dat elke aanvulling een referentie heeft.

| Uitgever | Rij | Veld | Zin |
|---|---|---|---|
| Folio Society | editie 273 | notes | The Cruikshank etchings were reproduced lithographically in monochrome and hand-coloured by Maud Johnson, using as models a series of watercolours thought to be by the artist. |
| Folio Society | editie 414 | notes | The Itinerarium is itself a prose translation of the 'Carmen Ambrosii', a Norman French verse chronicle attributed to 'Ambroise', thought to have accompanied Richard on the third crusade. |
| Suntup | editie 495 | notes | Suntup's edition of Dante Alighieri's Divina Commedia (The Divine Comedy), using the acclaimed English verse translation and extensive commentary by Robert and Jean Hollander, is limited to 281 copies total across three states — N… |
| Amaranthine | editie 699 | notes | Collectors report the Jekyll Edition's slipcase fit varies noticeably between copies (loose on some, snug on others); the slipcase interior on at least some copies hides a small printed visual joke noticed only once the book is re… |
| Amaranthine | editie 701 | notes | Current Amaranthine patrons reportedly got only a one-day head start on ordering over the general public. |
| Amaranthine | editie 701 | details | Signed by two people: Marko Matijašević (creative concept) and Damir Mazinjanin (illustrations) — this credit was reportedly added to the product page only after early buyers complained the site didn't disclose signers/illustrator… |
| Amaranthine | editie 703 | notes | Collector sentiment in that thread rates the binding/design highly (one poster ranks it above several Arion Press titles he owns) but views the illustration quality as not fully surpassing rival editions (Pennyroyal Press/Barry Mo… |
| Folio Society | editie 723 | notes | Limited to 75 copies; this reviewer's copy is numbered 30. |
| Folio Society | editie 731 | notes | The page-numbering hiatus (no chapter 24, only a blank page) follows Sterne's own intention; some Folio members reportedly returned their copies over this. |
| Folio Society | editie 751 | notes | Many of the woodcuts in the book are now thought to be the work of the young Albrecht Dürer. |
| Folio Society | editie 863 | notes | Despite the French title, the Folio text itself is in English — Folio evidently judged the French title more striking than a literal English rendering. |
| Folio Society | editie 888 | notes | The Queen's designs were redrawn by Fraser — it is said, to their considerable improvement. |
| Folio Society | editie 3177 | notes | Probably drawn in 1536, Angliae Figura is regarded as one of the earliest accurately drawn maps of the British Isles. |
| Folio Society | editie 3485 | notes | Folio chose to start with one of the later Albert Campion detective stories but it is considered one of Allingham’s best works. |
| Folio Society | editie 3659 | notes | Originally written in the eleventh century, the colour illustrations come from the earliest complete depiction of what is widely regarded as the world’s first novel. |
| Folio Society | editie 3906 | notes | Wagner’s ring of the Nibelung, a companion, the full German text with the acclaimed English translation by Stewart Spencer, and commentaries by Barry Millington, Elizabeth Magee, Roger Hollinrake and Warren Darcy, edited by Stewar… |

Twee soorten:

- **Algemene reputatie of toeschrijving in de Folio-bibliografie zelf:** 273, 414, 751, 888, 3177, 3485, 3659, 3906 en Suntup 495. Die tekst komt waarschijnlijk uit Folio 78 of van de uitgever, maar de bron staat er niet bij.
- **Waarnemingen van verzamelaars of kopers zonder naam of topic:**
  - Amaranthine 699, 701 (twee keer) en 703 ("that thread" verwijst naar een eerder genoemd topic);
  - Folio 723 ("this reviewer's copy");
  - Folio 731 ("some Folio members reportedly returned their copies");
  - Folio 863 ("Folio evidently judged …").

## Volgende stap

Na goedkeuring van het csv volgt een SQL-script in de stijl van de Curious King-scripts:

- een back-uptabel;
- per rij een update op id, die alleen doorgaat als de huidige tekst nog exact gelijk is aan `huidige_tekst`;
- een droogloop met rapport, daarna commit;
- een herstelscript.

## Bijlage A: zinnen van het type "Folio 78 itself omits …" (ongewijzigd)

| Uitgever | Rij | Veld | Zin |
|---|---|---|---|
| Folio Society | editie 279 | notes | This reset second edition is dated and catalogued by Folio 78 itself as a separate 1960 item, 140.5. |
| Folio Society | editie 279 | notes | This reset second edition is dated and catalogued by Folio 78 itself as a separate 1960 item, catalogue number 140.5. |
| Folio Society | editie 310 | notes | The review's description of a 'dark green pictorial' dust-jacket is consistent with Folio 78's own description ('white dust-jacket printed in green and pink') — the pictorial front is printed in green and pink, the rear plain whit… |
| Folio Society | editie 372 | notes | Bound in brown buckram with a design in red and green; white dust-jacket printed in red and green (per LibraryThing wiki — Folio 78 itself only says 'binding and dust-jacket as catalogue number 74'). |
| Folio Society | editie 381 | notes | Related but bibliographically distinct edition: Folio published a second Rubáiyát edition in 1970 (catalobue number 287), same FitzGerald first-version text but described by Folio 78 itself as 'a very different format' — new drawi… |
| Folio Society | editie 414 | notes | Second edition catalogued by Folio 78 as a separate 1960 catalogue number, 148.7 — reset throughout, text slightly revised and rearranged; LibraryThing wiki adds fysical detail Folio 78 itself omits for this reprint (cream vegetab… |
| Folio Society | editie 423 | notes | Dimensions/page count taken from LibraryThing wiki, since Folio 78 gives none for this item. |
| Folio Society | editie 424 | notes | Not in Folio 78's own numbered catalogue — found only in the LibraryThing wiki's 'Miscellaneous' section for 1958, listed as an official Folio Society 'Extra'. |
| Folio Society | editie 522 | notes | Folio 78 itself states green for 1959, with no colour detail for the Second impression 1960. |
| Folio Society | editie 526 | notes | The same review notes the 1959 binding as 'purple cloth with black slipcase', which differs from Folio 78's own specifications (lilac cloth, dark green slipcase for 1959). |
| Folio Society | editie 534 | notes | Only mentioned on the LibraryThing wiki under 'Miscellaneous' for 1959 ('Total books this year 14'), not in Folio 78 itself — comparable extra to the Original Cruikshank Etchings from 1958 (124.6) |
| Folio Society | editie 551 | notes | Folio 78 gives no binding detail for this reprint; LibraryThing wiki fills the gap and matches the 1958 original: 'Edited and with an introduction by Kenneth Fenwick. |
| Folio Society | editie 568 | notes | Listed in the LibraryThing wiki 'Miscellaneous' section for 1961; not found in Folio 78 itself. |
| Folio Society | editie 569 | notes | Listed in the LibraryThing wiki 'Miscellaneous' section for 1961; not found in Folio 78 itself. |
| Folio Society | editie 572 | notes | The text is selected from the fourth edition (1726) of 'A General History of the Robberies and Murders of the Most Notorious Pyrates' by A.L. Hayward, itself an edited text of the original 1724 work attributed on its title-page to… |
| Folio Society | editie 574 | notes | Printer, binder and typeface are not restated by Folio 78 for this reprint. |
| Folio Society | editie 585 | notes | Slip case not restated by Folio 78 for this reprint; carried over from catalogue number 160 (grey slip case). |
| Folio Society | editie 593 | notes | LibraryThing wiki adds: page tops stained green (a detail Folio 78 omits). |
| Folio Society | editie 601 | notes | Folio 78 does not restate size, printer, binder or typeface for this reprint; LibraryThing wiki confirms: purple cloth binding with a black-and-gold quill design on the cover, mottled grey slipcase, 8 colour costume-design plates … |
| Folio Society | editie 602 | notes | Red slipcase’ — the binding-material detail is new information (Folio 78 gives none) and is used here, but the wiki’s slipcase colour (red) conflicts with Folio 78’s explicit ‘Brown slip case’. |
| Folio Society | editie 635 | notes | LibraryThing wiki miscredits the second author as 'Hugh Walpole' (the 20th-century novelist) -- this is a wiki data error; Folio 78 itself is unambiguous that it is Horace Walpole (1717-1797), and that is followed here. |
| Folio Society | editie 641 | notes | Typeface not restated by Folio 78 for this printing. |
| Folio Society | editie 644 | notes | Folio 78's own text calls this 'The Presentation Volume for 1966', but it is placed structurally within the 1965 section of Folio 78. |
| Folio Society | editie 650 | notes | Second impression: 1967 (Folio 78 gives no further distinguishing detail for this impression). |
| Folio Society | editie 651 | notes | Third impression: 1970 (Folio 78 gives no further distinguishing detail for either). |
| Folio Society | editie 652 | notes | Introduction credited to 'R.M.' (not otherwise identified) Folio 78's own text does not name this credit. |
| Folio Society | editie 653 | notes | The etching used on the binding shows Fort Saint George at Madras, and was made at around the time Corneille was in India — a Folio Archives review (u/wcarter, topic 301828) adds that the spine title is gilt on green, and that a g… |
| Folio Society | editie 654 | notes | Second impression: 1967 (Folio 78 gives no further distinguishing detail for this impression). |
| Folio Society | editie 656 | notes | Third impression: 1969 (marked 'not seen' by Folio 78's own bibliographer, so unverified). |
| Folio Society | editie 657 | notes | Fourth impression [i.e. second edition, third? impression]: 1970 (Folio 78's own numbering here is uncertain — see the '?' in its text — no further distinguishing detail given for either). |
| Folio Society | editie 659 | notes | Second impression: 1969 (Folio 78 gives no further distinguishing detail). |
| Folio Society | editie 660 | notes | The Presentation Volume for 1967 (Folio 78's own wording; per u/wcarter, 'effectively a free book for the then members of the Folio Society who agreed to purchase at least four books in the following year') The entire work was pri… |
| Folio Society | editie 660 | notes | Third impression: 1967 (Folio 78 gives no further distinguishing detail for either). |
| Folio Society | editie 661 | notes | A Folio Archives review (u/wcarter, topic 299117) calls this 'one of the smallest formats used by the Folio Society' and gives the size as 21.2×14.5cm (Folio 78's own 210×143mm/21.0×14.3cm is kept). |
| Folio Society | editie 667 | notes | LibraryThing wiki catalogue adds: page tops stained green (not stated in Folio 78). |
| Folio Society | editie 670 | notes | Notes the design is 'blocked in brown', which conflicts with Folio 78's own 'design in black'. |
| Folio Society | editie 672 | notes | LibraryThing wiki catalogue adds concrete detail not given by Folio 78 itself: '16 vignette wood engravings', bound in 'red-brown cloth blocked with a white pattern', calls it the '2nd edition, reset'. |
| Folio Society | editie 677 | notes | LibraryThing wiki catalogue: gives 'olive or orange' endleaves for the original binding (Folio 78 says only 'orange') and confirms 'later impressions had grey, cream or brown slipcases', consistent with Folio 78's own impression-b… |
| Folio Society | editie 679 | notes | Not mentioned in Folio 78 itself. |
| Folio Society | editie 681 | notes | u/LibraryThing wiki: page tops are maroon-coloured (not stated by Folio 78). |
| Folio Society | editie 683 | notes | LibraryThing wiki: issued in individual glassine dust-jackets within the shared black seven-volume slip case (detail not in Folio 78). |
| Folio Society | editie 685 | notes | u/wcarter (LibraryThing Folio Archives, topic 306603): the 1968 first impression itself exists with two distinct spine treatments — flames blocked in silver (the standard version) or in red — a binding variant not mentioned by Fol… |
| Folio Society | editie 686 | notes | u/wcarter (LibraryThing Folio Archives, topic 345429): the page tops are stained light blue (detail not in Folio 78). |
| Folio Society | editie 723 | notes | Not in Folio 78 itself — sourced from the Folio Archives review (u/wcarter, LibraryThing topic 285992, 'Folio Archives 43'), discovered via the cross-reference list in the 1970 Bewick-portfolio review (topic 347461, 'seven limited… |
| Folio Society | editie 734 | notes | u/wcarter (Folio Archives, LibraryThing topic 331270): this was the presentation volume given free to members who ordered four or more books that year — a detail on the presentation-volume mechanism not given by Folio 78 itself. |
| Folio Society | editie 735 | notes | u/wcarter (Folio Archives, LibraryThing topic 363149): page tops are stained blue (a detail Folio 78 itself omits); spine title runs bottom-to-top, as in many Folio books of this era. |
| Folio Society | editie 740 | notes | Not in Folio 78 itself Limited to 50 sets, numbered. |
| Folio Society | editie 751 | notes | u/wcarter: the Folio Archives review (topic 377580) describes the book as first published in Strasbourg in 1494, and its author Sebastian Brant as a senior Strasbourg city official; this conflicts with Folio 78's own statement tha… |
| Folio Society | editie 752 | notes | The LibraryThing wiki catalogue describes the series binding as issued in brown OR green cloth, blocked with a feather design in black and silver — a concrete binding-colour variant not mentioned in Folio 78 itself. |
| Folio Society | editie 755 | notes | Folio's own title-page credits the author as 'Bibhutibhushan Banerji'; Wikipedia's article uses 'Bibhutibhushan Bandyopadhyay' u/wcarter (Folio Archives, topic 331431): the novel was written in 1928, though not published in book f… |
| Folio Society | editie 756 | notes | The LibraryThing wiki catalogue describes the slipcase as 'mid-brown or green textured' and the page tops as stained green — a concrete slipcase-colour variant not mentioned in Folio 78 itself. |
| Folio Society | editie 757 | notes | LibraryThing wiki describes the binding as 'quarter-bound in pattern printed fawn cloth with red paper covers', which differs from Folio 78's own 'quarter vegetable parchment, red cloth boards'. |
| Folio Society | editie 758 | notes | Introduction signed 'R.M. [i.e. John Hampden]' — Folio 78 itself resolves the 'R.M.' pseudonym to John Hampden here, which may be useful if the same unresolved 'R.M.' initials on other Folio items (e.g. 1966/219, 1967/236) are eve… |
| Folio Society | editie 762 | notes | LibraryThing wiki independently describes a much later copy as 'three-quarter bound in violet buckram with a grey buckram cover... grey, pale green or dark violet slipcase' — a striking colour discrepancy against Folio 78's own 'r… |
| Folio Society | editie 770 | notes | u/wcarter independently describes the binding as 'quarter-bound in dark green cloth with a gilt spine title... slipcase plain light green', which conflicts with both Folio 78's own 'quarter black cloth... green slip case' and the … |
| Folio Society | editie 771 | notes | LibraryThing wiki adds that the binding is 'blocked with a gilt quill design and spine title', a detail not spelled out by Folio 78's own text. |
| Folio Society | editie 773 | notes | Type/Title Type not restated by Folio 78 for this reset edition — see catalogue number 235. |
| Folio Society | editie 773 | notes | LibraryThing wiki: 6 copper engravings by Ru van Rossem; 'some copies were bound in pink and green "shot silk"'; slipcase given ambiguously as 'grey or lilac' (Folio 78's own 'lilac' followed for the standard binding). |
| Folio Society | editie 774 | notes | Not listed in Folio 78 itself — recorded only on the LibraryThing wiki's 1972 'Miscellaneous' section: 'Ten woodcut prints in a portfolio, four by Thomas Bewick, three by John Bewick and three by Charlton Nesbit. |
| Folio Society | editie 782 | notes | Folio 78 gives no detail beyond "Third impression. |
| Folio Society | editie 798 | notes | Folio 78's own text for 344 gives almost no independent description ('Third impression 1973... |
| Folio Society | editie 810 | notes | The Presentation Volume for 1975 (Folio 78's own wording; the item sits within Folio 78's 1974 list). |
| Folio Society | editie 814 | notes | Folio 78 itself assigns this reprint its own catalogue number, 360, in the 1974 section. |
| Folio Society | editie 821 | notes | That 1973 offering was not separately catalogued/numbered by Folio 78 itself |
| Folio Society | editie 829 | notes | u/wcarter (Folio Archives, topic 308031): the book is printed on Dalmore laid paper; there is a six-page introduction by Barbara Bray (in addition to her translation) — not credited as such in Folio 78 itself, added here to the In… |
| Folio Society | editie 853 | notes | Folio 78 itself points forward to the rest of the series: Barchester Towers (1977, catalogue number 410), Doctor Thorne (1978, catalogue number 426), Framley Parsonage (1979, catalogue number 440), The Small House at Allington (19… |
| Folio Society | editie 859 | notes | Folio 78 itself does not identify the typeface with certainty ('an unidentified Monophoto face, resembling Garamond'). |
| Folio Society | editie 863 | notes | u/Jayked (same thread): a second impression exists from 1979 identical to the first except that the cover blocking is royal blue rather than black which is NOT recorded anywhere in Folio 78 itself; |
| Folio Society | editie 866 | notes | No English-language Wikipedia article for the work was found; The illustrator's name is spelled 'Augustin Blancovaras' in Folio 78 itself but 'Augustin Blancoveras' on the LibraryThing wiki catalogue page |
| Folio Society | editie 874 | notes | Folio 78 itself notes that sufficient unsold sheet stocks from the 1950s and 60s survived to make this possible, that the production partly served to use up those remaining stocks, and that it cleared the way for a wholly new Foli… |
| Folio Society | editie 877 | notes | Folio 78 itself states the Russian original was 'first published ... in 1846', but external sources (Encyclopædia Britannica; Shapero Rare Books) agree the Family Chronicle was first published in 1856. |
| Folio Society | editie 887 | notes | Authorship of the 1818 pamphlet is itself uncertain (Folio 78's own '(?)'). |
| Folio Society | editie 907 | notes | Light grey slipcase (LibraryThing wiki catalogue detail; not stated in Folio 78 itself). |
| Folio Society | editie 927 | notes | LibraryThing wiki: the slipcase is printed in dark brown with a design replicating that on the covers (not stated by Folio 78 itself). |
| Folio Society | editie 932 | notes | The LibraryThing wiki catalogue lists the slipcase as 'Blue OR red', a possible colour variant not mentioned by Folio 78 and not corroborated by any Folio Archives review. |
| Folio Society | editie 935 | notes | The LibraryThing wiki catalogue lists the slipcase as 'Pale lilac OR black', a possible colour variant not mentioned by Folio 78 and not corroborated by any Folio Archives review. |
| Folio Society | editie 944 | notes | The twelve tales themselves survive complete in the White Book of Rhydderch (c. 1350) and the Red Book of Hergest (c. 1382–1410), drawing on much older oral tradition u/wcarter (LibraryThing Folio Archives, topic 371897): page top… |
| Folio Society | editie 977 | notes | The LibraryThing wiki catalogue describes the page tops as stained green; a Folio Archives review (u/wcarter) describes them as stained black — Folio 78 itself does not mention page-top staining for this item. |
| Folio Society | editie 986 | notes | The translator credited on the title page as 'N. Danvers' is, per Folio 78 itself, the pseudonym of Nancy R.E. Bell. |
| Folio Society | editie 1010 | notes | The LibraryThing wiki catalogue independently states that some copies with the Folio Society imprint were issued in a variant binding of quarter red cloth, blue cloth boards, in the dust-jacket of the University of Chicago Press —… |
| Folio Society | editie 1014 | notes | Bound by the Pitman Press in series binding (see catalogue number 510): full dark red-brown buckram decorated in gold; cream endleaves with a map in dark red (the endleaf map colour differs in each volume; Folio 78 does not separa… |
| Folio Society | editie 1033 | notes | The LibraryThing wiki describes this series binding as dark red-brown buckram decorated in gold, with map endleaves (Folio 78 itself does not repeat the series binding's colour here, only cross-referencing catalogue number 510). |
| Folio Society | editie 1037 | notes | The LibraryThing wiki independently adds that page tops are stained dark brown, a detail Folio 78 omits. |
| Folio Society | editie 1038 | notes | The LibraryThing wiki independently adds that page tops are stained red, a detail Folio 78 omits. |
| Folio Society | editie 1041 | notes | The LibraryThing wiki independently adds that the page tops are stained dark brown, a detail Folio 78 omits. |
| Folio Society | editie 1045 | notes | A Folio Archives review (u/wcarter, LibraryThing topic 296977) confirms the maroon/dark red silver-blocked cloth and adds that the paper stock is Huntsman Blade Cartridge, thicker than the Folio average - a detail Folio 78 omits. |
| Folio Society | editie 1051 | notes | Pale green slip case printed in black (the LibraryThing wiki notes an alternate brown slipcase variant without specifying which printing - too ambiguous against Folio 78's own concrete pale green description to act on, so only men… |
| Folio Society | editie 1102 | notes | u/wcarter (Folio Archives, LibraryThing Folio Society Devotees, topic 373395): the original 1986 trade edition is named as 'Opus Books' in this source, differing from Folio 78's own attribution to Macdonald Orbis. |
| Folio Society | editie 1104 | notes | The LibraryThing wiki's structured data lists both a pale green and a pale brown slipcase for this item; this is consistent with, not contrary to, Folio 78's own printing history (green for the first impressions, brown from the th… |
| Folio Society | editie 1135 | notes | Folio 78's own wording ('1786') is preserved above for transparency. |
| Folio Society | editie 1137 | notes | Folio 78 does not state the diaries' original publication year; 1907 (the first published edition, edited by H. Allingham and D. Radford) is used here from outside verification for the user's attention. |
| Folio Society | editie 1159 | notes | Discrepancy: the LibraryThing wiki and a Folio Archives review (u/wcarter, topic 326930) both independently describe this binding as full BLACK cloth with a pattern in RED, the reverse of Folio 78's own wording (full red cloth wit… |
| Folio Society | editie 1167 | notes | Not a limited edition: limited-edition status requires a print run that is both capped and announced as such, and Folio 78 does not describe this series as numbered or announced-limited. |
| Folio Society | editie 1173 | notes | Only volume [1] (Jamaica Inn) carries its own Introduction credit (Raleigh Trevelyan) in Folio 78's own text -- entered on that row only as a deliberate exception to the usual edition-wide-identical rule for Introduction, since it… |
| Folio Society | editie 1185 | notes | The LibraryThing wiki independently lists the Jane Eyre engraving count as 39 by Simon Brett, against Folio 78's own 29 (Brett) + 1 (Bewick) = 30; Folio 78 retained, discrepancy. |
| Folio Society | editie 1185 | notes | A Folio Archives review of a later (2006) reprint of the standalone Wuthering Heights volume (u/wcarter, topic 319051) confirms this 1991 seven-volume set as the origin of the green-moire-silk edition and independently corroborate… |
| Folio Society | editie 1187 | notes | u/wcarter (Folio Archives, topic 339282): the page tops are stained red (a detail not given in Folio 78's own text); ten years later, in 2001, the Folio Society published The Life of Beethoven in the same style. |
| Folio Society | editie 1291 | notes | Page tops stained brown (per the LibraryThing wiki; not stated by Folio 78). |
| Folio Society | editie 1295 | notes | Red-stained page tops (per the LibraryThing wiki and a Folio Archives review; not stated by Folio 78). |
| Folio Society | editie 1305 | notes | The LibraryThing wiki catalogue describes this reissue as ‘quarter bound in cloth with illustrated paper covers’, differing from Folio 78's own description of a full cloth binding with a cover-label. |
| Folio Society | editie 1445 | notes | Source: LibraryThing wiki catalogue (Folio 78 itself only records the bare fact “Second printing: 2004” with no distinguishing detail). |
| Folio Society | editie 1569 | notes | The collection reprinted here was first published by Pan Books in 1975 Folio 78's own stated date. |
| Folio Society | editie 1653 | notes | NOTE: Folio 78's own printed dimensions for this item read '227 x 15 x 41-53 mm'; '15 mm' width is almost certainly a typographical slip for '153 mm' (a book narrower than its own thickness is not physically plausible) corrected h… |
| Folio Society | editie 1668 | notes | Prior to this, LEs were produced randomly rather than as part of a regular schedule" -- which explains its absence from Folio 78's own numbered sequence. |
| Folio Society | editie 2153 | notes | [printer/binder not restated by Folio 78 for this reissue; inherited from catalogue number 900.] |
| Folio Society | editie 2159 | notes | [Revised-edition year (1892) used for this specific volume’s text, per Folio 78’s own note that the Folio editions follow the revised texts of volumes I and II (1892)] |
| Folio Society | editie 2293 | notes | Folio 78's own text here reads 'a reduced reprint of the first edition of 2001', but catalogue number 954 (1998 section of Folio 78) is the true first edition, published 1998 — catalogue number 954's own entry states 'a cheaper, t… |
| Folio Society | editie 2438 | notes | u/wcarter's review describes the endpapers as a glittering brown, where Folio 78's own text records metallic red endleaves |
| Folio Society | editie 2639 | notes | Folio 78's own retrospective printing history for THIS item (1258) lists only a regular fifth printing in 2008 (A Children's Treasury series, not limited) Left unconfirmed/ rather than added as fact may be a distinct, separately-c… |
| Folio Society | editie 2718 | notes | u/wcarter: the volume is square-backed (the review describes the wallpaper design as "Victorian era" and the silk as grey, which differs from Folio 78's own "eighteenth-century" design description in red/yellow/blue/black/gold). |
| Folio Society | editie 2742 | notes | The plates reproduce contemporary paintings, documents, prints and artefacts (some print media wrongly identified in the captions per Folio 78's own note). |
| Folio Society | editie 2759 | notes | u/wcarter (Folio Archives review, corroborated by commenters boldface and folio_books, both first-printing owners): the second printing's endleaves/maps were changed from the first printing's pale blue to dark green, and the maps … |
| Folio Society | editie 2769 | notes | 'Thin stub' catalogue entry: physical description as the corresponding volume of catalogue number 1141 (own pagination/plates not restated by Folio 78); preface by A.C. Grayling; frontispiece wood-engraving by Simon Brett as in ca… |
| Folio Society | editie 2770 | notes | 'Thin stub' catalogue entry: physical description as the corresponding volume of catalogue number 1141 (own pagination/plates not restated by Folio 78); preface by A.C. Grayling; frontispiece wood-engraving by Simon Brett as in ca… |
| Folio Society | editie 2772 | notes | 'Thin stub' catalogue entry: physical description as the corresponding volume of catalogue number 1141 (own pagination/plates not restated by Folio 78); preface by A.C. Grayling; frontispiece wood-engraving by Simon Brett as in ca… |
| Folio Society | editie 2773 | notes | 'Thin stub' catalogue entry: physical description as the corresponding volume of catalogue number 1141 (own pagination/plates not restated by Folio 78); preface by A.C. Grayling; frontispiece wood-engraving by Simon Brett as in ca… |
| Folio Society | editie 2784 | notes | u/wcarter's review describes the endpapers as a deep unadorned purple, where Folio 78's own text records dark red endleaves Folio published two further editions after this one: a 2016 collectable reissue (same content, smaller for… |
| Folio Society | editie 2832 | notes | The review also notes the page tops are stained dark green (not stated in Folio 78's own text). |
| Folio Society | editie 3045 | notes | Folio 78's own text does not credit an introducer, but both the LibraryThing wiki catalogue and a Folio Archives review (u/wcarter) independently confirm the book is introduced by E.L. Doctorow. |
| Folio Society | editie 3149 | notes | The 264-page edition has 83 illustrations, 33 in colour, by Charles van Sandwyk and an introduction by Alan Bennett (not mentioned in Folio 78; the LibraryThing wiki agrees). |
| Folio Society | editie 3174 | notes | The LibraryThing wiki lists a dark blue slipcase for this separate issue, which Folio 78 does not record. |
| Folio Society | editie 3175 | notes | The LibraryThing wiki lists a dark blue slipcase for this separate issue, which Folio 78 does not record. |
| Folio Society | editie 3666 | notes | The figure of 980 in the review raises the question whether the limitation of 1000 comprises 980 numbered copies and 20 lettered copies; Folio 78 does not mention lettered copies. |
| Folio Society | editie 3673 | notes | The introduction by P.D. James is recorded by the LibraryThing wiki; Folio 78 does not name an introducer. |
| Folio Society | editie 3864 | notes | The LibraryThing wiki names Lawrence Donegan as introducer; Folio 78 gives no introducer. |
| Folio Society | editie 3902 | notes | Hornblower in the West Indies: Folio 78 does not date the novel; Wikipedia gives 1957. |
| Folio Society | editie 3939 | notes | foliosociety.com lists a later three-quarter cloth edition with Hayes’s illustrations (publication date 5 May 2026), not in Folio 78. |
| Folio Society | editie 4182 | notes | Folio 78 does not mention a signed issue; the LibraryThing wiki and foliosociety.com both state that 150 copies were signed by Maggie O'Farrell. |
| Folio Society | editie 4185 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4186 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4187 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4188 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4189 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4190 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4191 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4192 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4193 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4194 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4195 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4196 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4197 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4198 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4199 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4200 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4201 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4202 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4203 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4204 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4205 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4206 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4207 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4208 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4209 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4210 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4211 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4212 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4213 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4214 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4215 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4216 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4217 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4218 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | editie 4219 | notes | Not listed in Folio 78, whose coverage ends with the November 2025 publications. |
| Folio Society | subeditie 660 | impression_label | The earlier 'with J.M. Dent' detail in this slot was a stray error and has been removed; Folio 78 does not credit J.M. Dent for this item. |
| Folio Society | subeditie 721 | impression_label | Third impression [i.e. second edition, second? impression]: 1968 (per Folio 78's own uncertain numbering, no further detail given) |
| Folio Society | subeditie 722 | impression_label | Fourth impression [i.e. second edition, third? impression]: 1970 (per Folio 78's own uncertain numbering, no further detail given) |
| Folio Society | subeditie 1052 | impression_label | 1974 Folio Press reissue, bound in one volume (item 366.5): as item 223.5 but paginated [1–4] 5–587 [588], yellow endleaves printed with a brown pattern, pale brown slipcase — the impression numbering restarts here per Folio 78's … |
| Folio Society | subeditie 1116 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1138 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1160 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1181 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1202 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1223 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1244 | impression_label | u/wcarter (Folio Archives, topic 373258, reviewing a copy of this set): quarter red buckram with gold-stamped spine, cream paper covers printed in maroon with a fern pattern, red-brown seven-volume slip case (23.9 × 15.7 × 19.5 cm… |
| Folio Society | subeditie 1333 | impression_label | Second impression: 1979 (u/Jayked, Folio Archives) — identical to the first, except the cover blocking is royal blue rather than black; not recorded in Folio 78 itself |
| Folio Society | subeditie 1498 | impression_label | Reissued 1993 (item 748), issued together with The Newgate Calendar (item 40); Folio 78 itself marks this impression number with a query ('[Second? impression]') |
| Folio Society | subeditie 1665 | impression_label | Folio 78 itself gives no catalogue number for this facsimile; catalogued here as 221.3 per the standard Sub_cat pattern (the import/database requires a Sub_cat on every subedition), even though there is no real external Folio cata… |
| Folio Society | subeditie 2126 | impression_label | Reissued 1993 (item 748), issued together with The New Newgate Calendar (item 138); Folio 78 itself marks this impression number with a query ('[Fourth? impression]'). |
| Folio Society | subeditie 2127 | impression_label | Folio 78 does not restate the page size for item 747. |
| Folio Society | subeditie 2643 | impression_label | (Fourth [i.e. fifth] to twenty-first printing: 1998–2006, all under the two-volume format, item 924 -- individual years not given by Folio 78.) |
| Folio Society | subeditie 2774 | impression_label | Printing (Folio 78 labels this the 'second', corrected in the text to the third): 1997 [i.e. 1998] -- Folio 78's own printing-count for this item is irregular here, see notes. |
| Folio Society | subeditie 3052 | impression_label | Second printing: 1998 (Folio 78's own numbering of the 1998–1999 impressions of this two-volume form is admittedly confused -- see notes; ordered here by date). |
| Folio Society | subeditie 3058 | impression_label | Sixth printing: 1999 (Folio 78's own count of the sixth impression of the two-volume form). |
| Folio Society | subeditie 6229 | impression_label | Some copies bound later by Smith Settle (undated; binder-only variant, per Folio 78's own note). |
