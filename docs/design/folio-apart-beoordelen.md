# Folio: apart te beoordelen (FS-003, FS-004, FS-006, FS-015, Dune, The Four Gospels, Gatsby, Histories)

Deze groepen gaan niet mee in de eerste ronde van patroon B (zie `folio-patroon-b-ontwerp.md`). Per groep
staan hier de beslissing van Eric, de stand in de database (gelezen op 2026-12-11, alleen lezen) en een
mini-voorstel. In het csv hebben ze `ronde = apart`; FS-006 staat er niet meer in.

| Groep | Beslissing (Eric, 2026-12-11) | Wat er gebeurt |
|---|---|---|
| FS-003 Bible | 1696 is een eigen editie | eigen correctie: S7242 naar E3326, Jubilee onder E3326, E3423 opgeheven |
| FS-004 Moby-Dick | samenvoegen in E3179, editiejaar 2009 | eigen correctie: E3763 wordt printing S7052, E3763 opgeheven |
| FS-006 New Sun | twee edities | geen correctie; alleen een zin in de notes (voorstel) |
| FS-015 Poe | aparte editie | geen correctie; alleen een zin in de notes (voorstel) |

FS-003 en FS-004 lijken op patroon B (een editierij wordt opgeheven en krijgt een doorverwijzing), maar
verschillen genoeg om ze niet door de generator te laten maken. Voorstel: één handgeschreven script voor
beide, met dezelfde opbouw (controles, back-ups `datacorrectie_fs_*`, droogloop, commit, herstel), na de
eerste ronde.

---

## FS-003 The Bible (King James Version)

### Stand

| Rij | Jaar | Cat. | Wat | Foto's |
|---|---|---|---|---|
| E3077 | 2008 | 1451.0 | gewone uitgave, 1 deel; bijdrager 1543 (Editor) | 1 eigen |
| · S6893 | | 1451.1 | First printing 2008 | |
| · S6894 | | 1451.2 | Second printing 2011 | |
| · **S7242** | | 1696.0 | limited, geen soort, geen oplage, geen velden; label "Limited edition, 2011: the same text repackaged as a 1,000-copy numbered two-volume boxed leather edition, not a further printing of this single-volume edition." | 0 |
| E3326 | 2011 | 1696 | limited, 2 delen, leer, CUP; geen bijdragers; notes: "Limited to 1000 copies … and 20 lettered copies not for sale" | 0 eigen |
| · S7319 | | 1696.1 | Lettered, **geen oplage**; label beschrijft de hele uitgave ("limited to 1000 copies (+20 lettered copies not for sale)") | **15** (Sancho's, "limited edition 2011") |
| · **S7320** | | 1793.0 | soort Limited, 60 ex.; label "The Jubilee Bible (2012) …"; slipcase, formaat, band, letter | 0 |
| E3423 | 2012 | 1793 | limited 60 ex., titel "… [The Jubilee Bible]", binder Shepherds Sangorski & Sutcliffe, paginering, lange notes ("As catalogue number 1696 but with a special binding…"); geen bijdragers | 0 |

Werk 12 op alle drie de edities.

### Bevindingen

- **E3326 heeft geen eigen Numbered.** S7319 is de Lettered en S7320 de Jubilee. S7242 is dus geen dubbel,
  maar de ontbrekende Numbered (1.000). Eric had gelijk.
- **S7320 tegenover E3423:** S7320 heeft al de plaats (onder E3326), de oplage en de fysieke velden; E3423
  heeft de binder, de paginering, de notes en het jaar. Geen van beide heeft foto's of bijdragers.
  Voorstel: **S7320 blijft**, E3423 wordt opgeheven. Dat is gewoon patroon B, met E3326 als doel.
- **De 15 foto's van S7319** komen van een exemplaar te koop bij Sancho's. De lettered exemplaren waren
  "not for sale", dus het zijn vrijwel zeker foto's van een genummerd exemplaar.

### Mini-voorstel

| Rij | Wijziging |
|---|---|
| S7242 | `edition_id` 3077 → 3326; soort → Numbered; `name` → Numbered Edition; oplage → 1000; slipcase, formaat, band, letter overnemen van S7319 (allemaal leeg); label → het huidige label van S7319 (beschrijft de genummerde uitgave); catalogusnummer blijft 1696.0 |
| S7319 | oplage → 20; label → "20 lettered copies, not for sale"; catalogusnummer blijft 1696.1 |
| foto's S7319 (15) | naar S7242, behalve een foto waarvan bron of bijschrift op Lettered wijst; het rapport toont per foto de bron (zie hieronder) |
| S7320 | uit E3423 (alleen lege velden): binder, pages_description, notes; `publication_year` 2012; `name` → "The Jubilee Bible"; soort Limited → Named Edition |
| E3423 | opheffen: work_editions weg, rij weg; `edition_redirects` 3423 → 3326, oud nummer 1793 |
| E3326 | bijdrager + 1543 Norton, David (Editor), zoals op E3077 |
| E3077 | ongewijzigd (S7242 verdwijnt eronder) |

### Beslissingen (Eric, 2026-12-11)

- Geen omnummering: S7242 houdt 1696.0, S7319 houdt 1696.1.
- De foto's van S7319 gaan naar S7242, tenzij bron of bijschrift op Lettered wijst. Gecontroleerd: geen
  enkele foto heeft een bijschrift, en geen bron noemt Lettered. Dus alle 15 gaan naar S7242; de hoofdfoto
  18540 blijft hoofdfoto (S7242 heeft er nog geen).

  | Foto's | Bron |
  |---|---|
  | 18540 (hoofdfoto), 18541–18554 behalve 18546 | sanchosrarebooks.co.uk, "…folio-society-limited-edition-2011" |
  | 18546 | islandrarebooks.org.uk, "the-king-james-bible-with-the-apocrypha-2" |

  Het script voor FS-003 zet die lijst per foto in het rapport, en laat een foto staan als de bron of het
  bijschrift dan toch "lettered" bevat.
- Jubilee: `name` "The Jubilee Bible", soort Named Edition.
- Editor 1543 is **Norton, David**: wordt toegevoegd aan E3326.

---

## FS-004 Moby-Dick

### Stand

| Rij | Jaar | Cat. | Wat | Foto's |
|---|---|---|---|---|
| E3179 | 2009 | 1551 | limited, 1.750 ex., 2 delen in clamshell (tekst + commentaar van Harold Beaver); printer Memminger, binder Real Lachenmaier | 0 eigen |
| · S7051 | | 1551.1 | Numbered 1.750 | 15 (hoofdfoto 17356) |
| · S7052 | | 2132.0 | non-limited, label "2017 reissue (item 2132) …"; slipcase, Full buckram | 0 |
| E3763 | 2017 | 2132 | gewone uitgave; printer en binder C & C Offset; publisher_url; geen formaat, pagina's, letter; notes: "As catalogue number 1551 but with a new binding and without limitation." | 14 (hoofdfoto 20636) |

Zelfde werk (517) en zelfde illustrator (1617, Rockwell Kent) op beide.

### Mini-voorstel (akkoord van Eric)

| Rij | Wijziging |
|---|---|
| E3179 | blijft de editie, jaar 2009; `is_limited_edition` true → false, `limited_edition_count` 1750 → leeg (de oplage staat op S7051), zoals bij de containers van patroon A |
| S7051 | `notes` (was leeg): "Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; [2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310]." |
| S7052 | uit E3763 (alleen lege velden): `publication_year` 2017, printer en binder C & C Offset, notes, publisher_url |
| foto's E3763 (14) | `edition_id` 3763 → 3179, `sub_edition_id` → 7052; 20636 blijft hoofdfoto (S7052 heeft er nog geen) |
| E3763 | opheffen: work_editions en edition_contributors weg, rij weg; `edition_redirects` 3763 → 3179, oud nummer 2132 |

Wat er op de site verandert: de titelpagina toont één editie (2009) in plaats van twee; de editiepagina van
E3179 toont de Numbered (1.750) als limitedkaart en de uitgave van 2017 als printing met 14 foto's;
`/edition/3763` stuurt door naar `/edition/3179`.

### Beslissingen (Eric, 2026-12-11)

- Na de correctie: E3179 `is_limited_edition` false en `limited_edition_count` leeg; S7051 houdt zijn eigen
  oplage 1750.
- De notes van E3763 gaan naar S7052 (alleen als leeg); het label blijft.

---

## FS-006 The Book of the New Sun

**Beslissing:** twee edities. Folio 78, item 2307: "As item 2227 but reset for two volumes and without
limitation." Niet in de correctielijst (de rijen zijn uit het csv gehaald).

| Rij | Jaar | Cat. | Wat |
|---|---|---|---|
| E3861 | 2019 | 2227 | limited, 4 delen, L.E.G.O.; S7748 Numbered 750, S7749 Lettered 25 |
| E3941 | 2021 | 2307 | gewone uitgave, 2 delen; drie printings (de derde 2024); 14 foto's |

**Voorstel voor de notes** (alleen voorstel; achteraan de bestaande notes, in het Engels zoals de site):

- E3941: "Reset for two volumes from the limited edition of 2019 (catalogue number 2227) and issued without
  limitation (Folio 78, item 2307)."
- E3861: "Reset for two volumes and issued without limitation in 2021 (catalogue number 2307; Folio 78)."

---

## FS-015 Tales of Mystery and Imagination (Poe)

**Beslissing:** aparte editie, net als FS-006. Folio 78, item 2539: "As item 2496.5 but in one volume with a
new binding and slip case, and without limitation." De limited heeft 2 delen, de gewone uitgave 1 deel, en
de paginering verschilt (386 tegenover 397 pagina's tekst).

| Rij | Jaar | Cat. | Wat |
|---|---|---|---|
| E4131 | 2024 | 2496.5 | limited, 2 delen in clamshell, titel "Tales of Mystery & Imagination"; S8021 Numbered 500, S8022 Lettered 20 |
| E4173 | 2025 | 2539 | gewone uitgave, 1 deel, pp. … 3–397; 13 foto's; de notes noemen 2496.5 al |

**Voorstel voor de notes:**

- E4173: niets, de notes zeggen het al ("As catalogue number 2496.5 but in one volume…").
- E4131: "Issued in one volume with a new binding and slip case, and without limitation, in 2025 (catalogue
  number 2539; Folio 78)."

**Vraag:** FS-015 ook uit het csv halen, zoals FS-006? Nu staat de groep er nog in met `ronde = apart`.

---

## Dune (E3920) en The Four Gospels (E3048): niet samenvoegen

**Beslissing (Eric, 2026-12-11):** twee edities in beide gevallen, geen patroon B. De limited editierijen krijgen
de behandeling van patroon A (vlag false, soort en naam op de subedities): groepen FA in het csv, `ronde = A`.

| Rij | Jaar | Cat. | Wat |
|---|---|---|---|
| E3920 | 2020 | 2286 | limited Dune, **2 delen** in clamshell, 289 × 204 × 13–52 mm; "Based on the 2015 edition", twee platen toegevoegd |
| E3598 | 2015 | 1968 | gewone uitgave, 1 deel, 252 × 176 × 47 mm |
| E3048 | 2007 | 1422 | limited facsimile van de Golden Cockerel-uitgave (1931), 339 × 240 × 44 mm, met begeleidend deel |
| E3803 | 2018 | 2172.0 | gewone uitgave, 298 × 226 × 32 mm, **nieuwe inleiding** (herinnering van Robert Gibbings); "Based on the limited edition of 2007" |

**Waarom apart:** Dune is als limited in twee delen en in een groter formaat uitgegeven; The Four Gospels van 2018
heeft een ander formaat en een nieuwe inleiding. "Based on" is hier geen "As item X but…": het boekontwerp verschilt.

---

## The Great Gatsby (E4145) en The Histories (E3939): apart, want geen "As catalogue number"-zin

Eric: samenvoegen alleen als de notes van de gewone uitgave een "As catalogue number …"-zin hebben. Die ontbreekt
bij beide; ze zeggen alleen:

- E4189 (Gatsby, 2026, 2556): "Standard edition of the 2025 limited edition (catalogue number 2510)."
- E4200 (Histories, 2026, 2567): "Standard edition of the 2020 limited edition (catalogue number 2305)." en "New edition."

Beide staan niet in Folio 78 (dekking tot november 2025). Hun limited editierijen krijgen patroon A (FA-055 Gatsby,
FA-037 Histories). **Vraag:** "Standard edition of the … limited edition" lijkt even sterk als "As item X but…";
wil Eric ze later toch samenvoegen (dan als patroon B, na de A-porties terug te draaien voor die twee), of blijft het
bij de regel?

