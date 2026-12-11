# Suntup: beslissingen vóór de correctie

Beslist door Eric; verwerkt in `datacorrectie-edities-voorstel.csv` (SU-001 t/m SU-096). Wijzigen: pas de rij in het csv aan en genereer opnieuw:
`node scripts/genereer-patroon-a.mjs --uitgever "Suntup Editions" --prefix su --bestand suntup --porties 10` (porties 01 t/m 07), daarna
`node scripts/genereer-patroon-a.mjs --uitgever "Suntup Editions" --prefix su --bestand suntup --porties 12 --vanaf SU-063 --eerste 8` (porties 08 t/m 10).

**Nog te beslissen: niets.** Alle 96 groepen zitten in de scripts: `datacorrectie-suntup-01.sql` (proef) t/m `-10.sql`, en `datacorrectie-suntup-herstel.sql`. Suntup heeft geen foto's in de database.

## a. Soort onbekend (5 groepen): akkoord, Roman Numeral Edition (zeker)

Kleine oplage (5 of 10), label noemt geen soort. Bij SU-039 en SU-071 zegt het label wel "numbered I-X" / "I-V", vandaar het voorstel.

| groep | titel | sub | oplage | label (eerste 100 tekens) | voorstel |
|---|---|---|---|---|---|
| SU-011 | The Time Machine | S209 | 5 | Limited to 5 copies for sale. Midnight blue goatskin binding with a hand-tooled white gold 'vortex'  | Roman Numeral / Roman Numeral Edition |
| SU-021 | Replay | S236 | 10 | Full leather binding with an original hand-dyed design using photographs of live models transferred  | Roman Numeral / Roman Numeral Edition |
| SU-028 | The Exorcist | S255 | 10 | Bound in embossed grey goatskin, three coverboard structure with middle board in purple goatskin vis | Roman Numeral / Roman Numeral Edition |
| SU-038 | Jaws | S285 | 10 | Full leather binding with a hand dyed airbrush gradient overdyed with craquelure resist technique; t | Roman Numeral / Roman Numeral Edition |
| SU-073 | American Gods | S388 | 10 | Two-volume, hand sewn, laser-cut black Katsina goatskin over hand-colored watercolor paper, genuine  | Roman Numeral / Roman Numeral Edition |

## b. Twee Artist Editions (13 groepen): akkoord, ook S353 als Artist met naam Classic Edition

Per groep staan beide kandidaten. De Artist is de editie met "only state with a dust jacket" (of de grootste oplage met stofomslag); de andere wordt Numbered. Bij SU-088 en SU-093 heeft geen enkele editie een stofomslag: de grootste oplage in linnen is als Artist voorgesteld. SU-054: S332 stond in het oude voorstel als Artist, maar noemt alleen een fold-out van de omslag; S333 heeft de stofomslag.

| groep | titel | sub | oplage | label (eerste 100 tekens) | voorstel |
|---|---|---|---|---|---|
| SU-019 | Guests | S227 | 350 | Full Japanese cloth binding with a foil stamped spine label and Hahnemühle Bugra endsheets; housed i | Numbered / Numbered Edition (database: Artist) |
| SU-019 | Guests | S228 | 750 | Full cloth, smyth-sewn binding with two-hits foil stamping; only state with a dust jacket illustrate | Artist / Artist Edition |
| SU-026 | Starship Troopers | S246 | 250 | Limited to 250 copies. Quarter cloth binding with custom-designed, letterpress-printed sides and foi | Numbered / Numbered Edition (database: Artist) |
| SU-026 | Starship Troopers | S247 | 750 | Dust jacket with wrap-around illustration by Dan Dos Santos, the only state with a dust jacket. Full | Artist / Artist Edition |
| SU-027 | Stranger in a Strange Land | S249 | 250 | Quarter cloth binding with custom designed letterpress printed sides and a foil stamped spine label; | Numbered / Numbered Edition (database: Artist) |
| SU-027 | Stranger in a Strange Land | S250 | 750 | Full cloth, smyth sewn binding with two-hits foil stamping; only state with a dust jacket (wrap-arou | Artist / Artist Edition |
| SU-049 | If You See Her | S317 | 350 | Quarter cloth binding with illustrated paper sides; die-cut Zanders Elephant Hide dust jacket; house | Numbered / Numbered Edition |
| SU-049 | If You See Her | S318 | 1000 | Smyth-sewn full cloth binding, two-hits foil stamping; only state with illustrated endsheets and wra | Artist / Artist Edition |
| SU-054 | The Magus | S332 | 250 | Quarter leather with cloth boards, gold foil stamped with inset art print, cloth clamshell with leat | Numbered / Numbered Edition |
| SU-054 | The Magus | S333 | 750 | Smyth-sewn quarter cloth (European bookcloth spine, Cot-Linen boards), double-sided dust jacket (Bur | Artist / Artist Edition |
| SU-057 | Psycho | S341 | 250 | Limited to 250 copies. Quarter goatskin binding with foil blocked Japanese cloth sides; includes a c | Numbered / Numbered Edition (database: Artist) |
| SU-057 | Psycho | S342 | 750 | Limited to 750 copies. Smyth-sewn, quarter cloth binding with Zanders Elephant Hide paper sides, foi | Artist / Artist Edition |
| SU-061 | Life of Pi | S352 | 250 | Limited to 250 copies. Full goatskin binding, tooled and foil blocked cover, leather onlay, handmade | Numbered / Numbered Edition (database: Artist) |
| SU-061 | Life of Pi | S353 | 500 | Limited to 500 copies. Smyth-sewn, quarter cloth binding with paper sides, foil blocking on cover/sp | Artist / Classic Edition |
| SU-064 | Winterset Hollow | S360 | 250 | Limited to 250 copies. Quarter cloth binding, letterpress-printed paper sides in three colors, offse | Numbered / Numbered Edition (database: Artist) |
| SU-064 | Winterset Hollow | S361 | 500 | Limited to 500 copies. Smyth-sewn, full cloth binding, foil blocking on cover/spine; only state with | Artist / Artist Edition |
| SU-080 | The Murder of Roger Ackroyd | S405 | 250 | 250 copies; Bradel style binding, goatskin spine, Japanese cloth boards, die-cut dagger with ruby-re | Numbered / Numbered Edition (database: Artist) |
| SU-080 | The Murder of Roger Ackroyd | S406 | 500 | 500 copies; full cloth binding, foil blocked front cover, dust jacket illustrated by Anna & Elena Ba | Artist / Artist Edition |
| SU-082 | Charlie and the Great Glass Elevator | S410 | 250 | 250 copies; handbound Bradel binding, goatskin spine, custom-printed cloth & paper boards, paper lab | Numbered / Numbered Edition (database: Artist) |
| SU-082 | Charlie and the Great Glass Elevator | S411 | 500 | 500 copies; full cloth binding, foil blocked front cover, dust jacket illustrated by Gris Grimly; cl | Artist / Artist Edition |
| SU-088 | Treasure Island | S424 | 250 | Handbound full leather, gold foil blocked treasure-map/compass motif; European cloth clamshell with  | Numbered / Numbered Edition |
| SU-088 | Treasure Island | S425 | 500 | Full cloth hand binding, tipped-on cover art in debossed frame, illustrated endsheets; cloth-covered | Artist / Artist Edition |
| SU-089 | Where Late the Sweet Birds Sang | S427 | 250 | 250 copies; quarter cloth binding with paper sides printed via UV-cured acrylic ink by Magnolia Edit | Numbered / Numbered Edition (database: Artist) |
| SU-089 | Where Late the Sweet Birds Sang | S428 | 500 | 500 copies; full cloth binding, foil blocked cover, dust jacket illustrated by Luke Hillestad; cloth | Artist / Artist Edition |
| SU-093 | The Colour Out of Space | S438 | 250 | 250 copies, quarter leather with hand marbled "tiger eye" paper sides by Renato Crepaldi; clamshell  | Numbered / Numbered Edition |
| SU-093 | The Colour Out of Space | S439 | 500 | 500 copies, full cloth binding printed with a Sally Hands engraving detail; cloth slipcase. Publicat | Artist / Artist Edition |

## c. Oplage klopt niet of ontbreekt

Geen: in alle 96 groepen is de oplage van de editie de som van de subedities, en elke subeditie heeft een oplage.

## d. Foto's op de editie zelf

Geen: Suntup heeft nog geen foto's in de database.

## e. Overige gokken: akkoord (steekproef ok), blijven zoals voorgesteld

**positie (74)**: Numbered Edition: geen stofomslag, oplage boven 26, label zegt niet "numbered"
SU-005 S193, SU-006 S196, SU-008 S200, SU-009 S203, SU-011 S207, SU-012 S210, SU-013 S213, SU-014 S215, SU-016 S219, SU-017 S222, SU-018 S224, SU-020 S230, SU-021 S233, SU-022 S237, SU-023 S239, SU-024 S241, SU-025 S244, SU-028 S252, SU-029 S256, SU-030 S258, SU-031 S261, SU-032 S264, SU-033 S267, SU-034 S270, SU-035 S273, SU-036 S276, SU-037 S279, SU-038 S282, SU-039 S286, SU-040 S290, SU-041 S293, SU-042 S296, SU-043 S299, SU-044 S302, SU-045 S305, SU-046 S308, SU-047 S311, SU-048 S314, SU-050 S320, SU-051 S323, SU-052 S326, SU-053 S329, SU-055 S335, SU-058 S344, SU-059 S347, SU-060 S350, SU-062 S355, SU-063 S358, SU-065 S363, SU-066 S366, SU-067 S369, SU-068 S371, SU-069 S374, SU-070 S376, SU-071 S379, SU-072 S382, SU-073 S385, SU-074 S389, SU-075 S392, SU-076 S395, SU-077 S396, SU-078 S399, SU-079 S402, SU-081 S408, SU-083 S413, SU-084 S416, SU-085 S417, SU-086 S420, SU-090 S430, SU-091 S433, SU-092 S435, SU-094 S441, SU-095 S444, SU-096 S446

**oplage 26 (64)**: Lettered Edition: 26 exemplaren, label zegt niet "lettered"
SU-007 S199, SU-008 S202, SU-009 S205, SU-011 S208, SU-012 S212, SU-013 S214, SU-014 S216, SU-015 S218, SU-016 S221, SU-017 S223, SU-018 S226, SU-020 S232, SU-021 S235, SU-022 S238, SU-023 S240, SU-024 S243, SU-025 S245, SU-028 S254, SU-029 S257, SU-030 S260, SU-031 S263, SU-032 S266, SU-033 S269, SU-034 S272, SU-037 S281, SU-038 S284, SU-039 S288, SU-041 S295, SU-044 S304, SU-045 S307, SU-046 S310, SU-047 S313, SU-048 S316, SU-053 S331, SU-055 S337, SU-056 S340, SU-058 S346, SU-059 S349, SU-060 S351, SU-062 S357, SU-063 S359, SU-065 S365, SU-066 S368, SU-067 S370, SU-068 S373, SU-069 S375, SU-070 S378, SU-071 S380, SU-072 S384, SU-073 S387, SU-074 S391, SU-075 S394, SU-077 S398, SU-078 S401, SU-079 S404, SU-083 S415, SU-085 S419, SU-086 S422, SU-090 S432, SU-091 S434, SU-092 S437, SU-094 S443, SU-095 S445, SU-096 S447

**dust jacket (56)**: Artist Edition: enige editie met stofomslag
SU-004 S191, SU-005 S194, SU-008 S201, SU-009 S204, SU-012 S211, SU-016 S220, SU-018 S225, SU-020 S231, SU-021 S234, SU-024 S242, SU-028 S253, SU-030 S259, SU-031 S262, SU-032 S265, SU-033 S268, SU-034 S271, SU-035 S274, SU-036 S277, SU-037 S280, SU-038 S283, SU-039 S287, SU-040 S291, SU-041 S294, SU-042 S297, SU-043 S300, SU-044 S303, SU-045 S306, SU-046 S309, SU-047 S312, SU-048 S315, SU-050 S321, SU-051 S324, SU-052 S327, SU-053 S330, SU-055 S336, SU-056 S339, SU-058 S345, SU-059 S348, SU-062 S356, SU-065 S364, SU-066 S367, SU-068 S372, SU-070 S377, SU-072 S383, SU-073 S386, SU-074 S390, SU-075 S393, SU-077 S397, SU-078 S400, SU-079 S403, SU-083 S414, SU-085 S418, SU-086 S421, SU-090 S431, SU-092 S436, SU-094 S442

Verder beslist:
- SU-007 S198: Numbered Edition, zeker (de database zei Artist, geen stofomslag). S199 blijft Lettered.
- SU-015 S217: Numbered Edition, zeker. De notes zeggen "The Numbered Edition (250 copies"; eerder als Artist gegokt op de stofomslag. Gevonden bij de droogloop van portie 3.
- SU-056 S338: Numbered Edition, zeker (de database zei Standard, uit "not a standard clamshell").

## Proefgroepen (portie 01)

Geen enkele Suntup-groep heeft foto's, dus een proef met foto's kan niet. Daarom twee groepen met 3+ subedities en een Artist Edition:

- **SU-002 Misery** (editie 426, 3 subedities): de labels noemen alle drie de edities zelf (Numbered, Artist met stofomslag, Lettered), dus het voorstel is zeker. Toont of het script de gewone vorm goed doet.
- **SU-039 Charlie and the Chocolate Factory** (editie 463, 4 subedities): één van elke soort gok (positie, stofomslag, oplage 26) plus een Roman Numeral (I-X). Toont de nieuwe soort en hoe gokken er op de site uitzien.

## Controle met de notes

De notes van de edities noemen bij 225 subedities soort en oplage samen ("The Numbered Edition (250 copies"). 224 kloppen met het voorstel (waarvan 201 gokken); alleen S217 sprak het tegen en is aangepast.
