// Genereert de scripts van Folio B3 (patroon B, ronde 3), besluiten van Eric van 2026-12-11 en 2026-12-12:
//   docs/design/datacorrectie-folio-b3-01.sql   E2889 Don Quixote (onder E2506) en FS-004 Moby-Dick (E3763 onder E3179)
//   docs/design/datacorrectie-folio-b3-02.sql   FS-003 The Bible (E3423 onder E3326) en E3085 Twelfth Night (onder E3708,
//                                               met de first printing 2077.1)
//   en per portie een herstelscript (-01-herstel.sql, -02-herstel.sql).
//   Voorstel en besluiten: docs/design/folio-ronde-47-66.md ("Voorstel: B3") en folio-apart-beoordelen.md (FS-003, FS-004).
//
//   node scripts/genereer-folio-b3.mjs --lees-database   (momentopname docs/design/folio-b3-stand.json, alleen lezen)
//   node scripts/genereer-folio-b3.mjs                   (scripts uit de momentopname)
//
// De waarden vooraf komen uit de momentopname; het script stopt als de database intussen anders is.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { herstelSql, leesClient, momentopname, portieSql } from './folio-ingrepen.mjs';

export const STAND = 'docs/design/folio-b3-stand.json';
export const EDITIES = [2506, 2889, 3077, 3326, 3423, 3179, 3763, 3085, 3708];
export const FOLIO = 2;
const STATE = { Lettered: 1, Numbered: 2, Limited: 8, Named: 10 };
const REEKS_LETTERPRESS = 63;

function rij(lijst, id, wat) {
  const r = lijst.find((x) => x.id === id);
  if (!r) throw new Error(`${wat} ${id} staat niet in de momentopname.`);
  return r;
}
/** { veld: { voor, na } } voor de velden die echt veranderen. */
function velden(huidig, na) {
  const uit = {};
  for (const [k, v] of Object.entries(na)) {
    if (!(k in huidig)) throw new Error(`Veld ${k} bestaat niet.`);
    if (JSON.stringify(huidig[k]) !== JSON.stringify(v)) uit[k] = { voor: huidig[k], na: v };
  }
  return uit;
}
/** Neemt een veld alleen over als het doel leeg is (regel van patroon B); anders een fout, want dat is niet besproken. */
function alsLeeg(doel, bron, lijst) {
  const uit = {};
  for (const k of lijst) {
    if (doel[k] !== null && doel[k] !== undefined && doel[k] !== '') throw new Error(`${k} van ${doel.id} is niet leeg.`);
    uit[k] = bron[k];
  }
  return uit;
}
const editieIngreep = (s, id, na, verwacht = {}) => {
  const e = rij(s.editions, id, 'Editie');
  return { soort: 'editie', id, velden: velden(e, na), verwacht: { publisher_id: FOLIO, catalogue_number: e.catalogue_number, ...verwacht } };
};
const subIngreep = (s, id, na, verwacht = {}) => {
  const r = rij(s.subs, id, 'Subeditie');
  return { soort: 'sub', id, velden: velden(r, na), verwacht: { edition_id: r.edition_id, catalogue_number: r.catalogue_number, ...verwacht } };
};
const fotos = (s, van, naar, { vanSub = false, zonderWoord } = {}) => {
  const ids = s.photos.filter((f) => (vanSub ? f.sub_edition_id === van : f.edition_id === van && f.sub_edition_id === null)).map((f) => f.id);
  if (!ids.length) throw new Error(`Geen foto's op ${vanSub ? 'S' : 'E'}${van}.`);
  return {
    soort: 'fotos', van, naar, ids, ...(vanSub ? { vanSub } : {}), ...(zonderWoord ? { zonderWoord } : {}),
    hoofd: s.photos.filter((f) => ids.includes(f.id) && f.is_main).length,
    hoofdNaar: s.photos.filter((f) => f.sub_edition_id === naar && f.is_main).length,
  };
};
/** Patroon B: de editie verdwijnt; werken en bijdragers uit de momentopname, doorverwijzing met het oude nummer. */
const wegEditie = (s, id, naar, groep) => {
  const e = rij(s.editions, id, 'Editie');
  return {
    soort: 'wegEditie', id, naar, oudNummer: e.catalogue_number, reden: `Folio patroon B ronde 3: ${groep}`,
    verwacht: { publisher_id: FOLIO, catalogue_number: e.catalogue_number, is_limited_edition: e.is_limited_edition, publication_year: e.publication_year },
    werken: s.work_editions.filter((w) => w.edition_id === id).map((w) => w.work_id),
    bijdragers: s.contributors.filter((c) => c.edition_id === id).map(({ contributor_id, role }) => ({ contributor_id, role })),
  };
};
/** Bijdragers van L die niet al op C staan (patroon B voegt alleen toe wie aan beide meewerkte: hier niemand). */
function nieuweBijdragers(s, l, c) {
  return s.contributors.filter((x) => x.edition_id === l && !s.contributors.some((y) => y.edition_id === c && y.contributor_id === x.contributor_id));
}

export function portiesB3(s) {
  // --- E2889 Don Quixote: S5593 (1259.0, "Fourth printing: 2005") wordt de Limited Edition 1250
  const e2889 = rij(s.editions, 2889, 'Editie');
  const s5593 = rij(s.subs, 5593, 'Subeditie');
  const g2889 = {
    groep: 'E2889',
    ingrepen: [
      subIngreep(s, 5593, {
        is_limited_edition: true, limited_state_id: STATE.Limited, name: 'Limited Edition', limited_edition_count: 1250,
        impression_label: 'Limited to 1250 copies', publication_year: e2889.publication_year,
        slipcase: e2889.slipcase, dustjacket: e2889.dustjacket, clamshell: e2889.clamshell,
        ...alsLeeg(s5593, e2889, ['size_dimensions', 'binding_type', 'typeface', 'pages_description', 'printer', 'binder', 'notes']),
      }, { is_limited_edition: false }),
      fotos(s, 2889, 5593),
      wegEditie(s, 2889, 2506, 'E2889'),
    ],
  };

  // --- FS-004 Moby-Dick: E3763 wordt printing S7052 van E3179
  const e3763 = rij(s.editions, 3763, 'Editie');
  const s7052 = rij(s.subs, 7052, 'Subeditie');
  const gFs004 = {
    groep: 'FS-004',
    ingrepen: [
      editieIngreep(s, 3179, { is_limited_edition: false, limited_edition_count: null }),
      subIngreep(s, 7051, {
        name: 'Numbered Edition',
        notes: 'Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; '
          + '[2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310].',
      }, { is_limited_edition: true, limited_state_id: STATE.Numbered, limited_edition_count: 1750 }),
      subIngreep(s, 7052, {
        publication_year: e3763.publication_year,
        ...alsLeeg(s7052, e3763, ['printer', 'binder', 'notes', 'publisher_url']),
      }, { is_limited_edition: false }),
      fotos(s, 3763, 7052),
      wegEditie(s, 3763, 3179, 'FS-004'),
    ],
  };

  // --- FS-003 The Bible: S7242 wordt de Numbered van E3326, S7319 de Lettered, S7320 The Jubilee Bible; E3423 weg
  const s7319 = rij(s.subs, 7319, 'Subeditie');
  const s7320 = rij(s.subs, 7320, 'Subeditie');
  const e3423 = rij(s.editions, 3423, 'Editie');
  const gFs003 = {
    groep: 'FS-003',
    ingrepen: [
      editieIngreep(s, 3326, { is_limited_edition: false }, { limited_edition_count: null }),
      subIngreep(s, 7242, {
        edition_id: 3326, limited_state_id: STATE.Numbered, name: 'Numbered Edition', limited_edition_count: 1000,
        impression_label: s7319.impression_label,
        slipcase: s7319.slipcase, dustjacket: s7319.dustjacket, clamshell: s7319.clamshell,
        size_dimensions: s7319.size_dimensions, binding_type: s7319.binding_type, typeface: s7319.typeface,
      }, { is_limited_edition: true }),
      // de Lettered: oplage en label; de fysieke velden leeg, zoals de Lettered in C2 (ze staan nu op S7242)
      subIngreep(s, 7319, {
        name: 'Lettered Edition', limited_edition_count: 20, impression_label: '20 lettered copies, not for sale',
        slipcase: false, dustjacket: false, clamshell: false, size_dimensions: null, binding_type: null, typeface: null,
      }, { is_limited_edition: true, limited_state_id: STATE.Lettered }),
      fotos(s, 7319, 7242, { vanSub: true, zonderWoord: 'lettered' }),
      subIngreep(s, 7320, {
        limited_state_id: STATE.Named, name: 'The Jubilee Bible', publication_year: e3423.publication_year,
        ...alsLeeg(s7320, e3423, ['binder', 'pages_description', 'notes']),
      }, { is_limited_edition: true, limited_edition_count: 60 }),
      { soort: 'bijdrager', edition_id: 3326, contributor_id: 1543, role: 'Editor' },
      wegEditie(s, 3423, 3326, 'FS-003'),
    ],
  };

  // --- E3085 Twelfth Night onder E3708: Numbered 1459.1, Lettered 1459.2, First printing 2077.1; reeks 63 naar E3708
  const e3085 = rij(s.editions, 3085, 'Editie');
  const e3708 = rij(s.editions, 3708, 'Editie');
  const s6899 = rij(s.subs, 6899, 'Subeditie');
  const g3085 = {
    groep: 'E3085',
    ingrepen: [
      editieIngreep(s, 3708, { series_id: e3085.series_id }, { is_limited_edition: false }),
      subIngreep(s, 6899, {
        edition_id: 3708, limited_state_id: STATE.Numbered, name: 'Numbered Edition',
        impression_label: 'Limited to 3750 numbered copies', publication_year: e3085.publication_year,
        ...alsLeeg(s6899, e3085, ['pages_description', 'printer', 'binder', 'notes']),
      }, { is_limited_edition: true, limited_edition_count: 3750 }),
      { soort: 'weg', id: 6900, verwacht: { edition_id: 3085, catalogue_number: '1459.2', is_limited_edition: false } },
      { soort: 'weg', id: 7566, verwacht: { edition_id: 3085, catalogue_number: '2077.0', is_limited_edition: false } },
      {
        soort: 'nieuweSub', sleutel: 'E3708-lettered',
        velden: {
          edition_id: 3708, is_limited_edition: true, limited_state_id: STATE.Lettered, name: 'Lettered Edition',
          limited_edition_count: 25, impression_label: '25 lettered copies not for sale', catalogue_number: '1459.2',
          sequence_number: 2, publication_year: e3085.publication_year, slipcase: false, dustjacket: false, clamshell: false,
        },
      },
      {
        // zoals de first printings van 2026-12-11 (genereer-first-printing.mjs): jaar in het label, velden van de editie
        soort: 'nieuweSub', sleutel: 'E3708-first-printing',
        velden: {
          edition_id: 3708, is_limited_edition: false, impression_label: `First printing: ${e3708.publication_year}`,
          catalogue_number: '2077.1', sequence_number: 1, publication_year: null,
          binding_type: e3708.binding_type, slipcase: e3708.slipcase, dustjacket: e3708.dustjacket, clamshell: e3708.clamshell,
          size_dimensions: e3708.size_dimensions, typeface: e3708.typeface,
        },
      },
      wegEditie(s, 3085, 3708, 'E3085'),
    ],
  };

  for (const [l, c] of [[2889, 2506], [3763, 3179], [3423, 3326], [3085, 3708]]) {
    if (nieuweBijdragers(s, l, c).length) throw new Error(`E${l} heeft bijdragers die niet op E${c} staan: eerst bespreken.`);
  }
  if (e3085.series_id !== REEKS_LETTERPRESS || e3708.series_id !== null) throw new Error('Reeks van E3085 of E3708 is anders dan besproken.');

  const limitedStates = Object.fromEntries(s.limited_states.map((l) => [l.id, l.name]));
  return [
    { ronde: 'b3', portie: '01', groepen: [g2889, gFs004], limitedStates },
    { ronde: 'b3', portie: '02', groepen: [gFs003, g3085], limitedStates },
  ];
}

const VOORAF = 'Vooraf nodig: datacorrectie-schema-folio.sql (edition_redirects) en de code met de doorverwijzing live (al zo sinds ronde 1).';
const KOPTEKST = {
  '01': [
    'Datacorrectie The Folio Society, B3 (patroon B, ronde 3), portie 01 van 02: E2889 Don Quixote en FS-004 Moby-Dick.',
    'Gegenereerd door scripts/genereer-folio-b3.mjs uit de momentopname folio-b3-stand.json. Niet met de hand aanpassen;',
    'lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, B3.',
    VOORAF,
    '',
    'E2889: S5593 (1259.0, de vierde printing van E2506) wordt de Limited Edition 1250 met de velden en de 26 foto\'s van',
    'E2889; E2889 verdwijnt, /edition/2889 verwijst door naar E2506. FS-004: E3179 wordt een container (vlag false, oplage',
    'leeg); S7051 krijgt de naam "Numbered Edition" en notes; S7052 krijgt jaar 2017, printer, binder, notes en',
    'publisher_url van E3763 en haar 14 foto\'s; E3763 verdwijnt, /edition/3763 verwijst door naar E3179.',
  ],
  '02': [
    'Datacorrectie The Folio Society, B3 (patroon B, ronde 3), portie 02 van 02: FS-003 The Bible en E3085 Twelfth Night.',
    'Gegenereerd door scripts/genereer-folio-b3.mjs uit de momentopname folio-b3-stand.json. Niet met de hand aanpassen;',
    'lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, B3, en',
    'folio-apart-beoordelen.md, FS-003.',
    VOORAF,
    '',
    'FS-003: S7242 (1696.0) verhuist van E3077 naar E3326 en wordt "Numbered Edition" 1000 met label en fysieke velden van',
    'S7319 en de 15 foto\'s van S7319; S7319 wordt "Lettered Edition" (20) zonder fysieke velden; S7320 wordt Named',
    'Edition "The Jubilee Bible" (2012) met binder, paginering en notes van E3423; E3326 wordt een container en krijgt Editor 1543 (Norton);',
    'E3423 verdwijnt, /edition/3423 verwijst door naar E3326.',
    'E3085: S6899 (1459.1) verhuist naar E3708 als Numbered 3750 (2008) met paginering, printer, binder en notes van E3085;',
    'S6900 (begeleidingsdeel) en S7566 (dubbel van E3708) verdwijnen; nieuwe Lettered 1459.2 (25) en First printing 2077.1;',
    'E3708 krijgt reeks 63 (Letterpress Shakespeare); E3085 verdwijnt, /edition/3085 verwijst door naar E3708.',
  ],
};
const NAKIJKEN = {
  '01': '/edition/2506 (drie printings en de Limited Edition 1250 met 26 foto\'s), /edition/3179 (Numbered 1750 en de printing van 2017 met 14 foto\'s); /edition/2889 en /edition/3763 sturen door',
  '02': '/edition/3326 (Lettered, Numbered met 15 foto\'s, The Jubilee Bible), /edition/3077 (twee printings), /edition/3708 (Standard-kaart, Numbered, Lettered), /series/63; /edition/3423 en /edition/3085 sturen door',
};

/** Alle bestanden: naam → inhoud. @returns {Record<string, string>} */
export function bestandenB3(s) {
  /** @type {Record<string, string>} */
  const uit = {};
  for (const p of portiesB3(s)) {
    const herstel = `datacorrectie-folio-b3-${p.portie}-herstel.sql`;
    uit[`datacorrectie-folio-b3-${p.portie}.sql`] = portieSql(p, { kopTekst: KOPTEKST[p.portie], nakijken: NAKIJKEN[p.portie], herstelBestand: herstel });
    uit[herstel] = herstelSql(p, {
      kopTekst: [`Herstel van B3, portie ${p.portie} (datacorrectie-folio-b3-${p.portie}.sql). Gegenereerd door scripts/genereer-folio-b3.mjs.`,
        'Zet de opgeheven edities terug met hun id, werken en bijdragers (en haalt hun doorverwijzing weg), zet elke gewijzigde',
        'rij terug uit de back-up (datacorrectie_fs_b3_backup_*), zet weggehaalde subedities terug met hun id, en verwijdert',
        'wat de portie nieuw maakte (subedities, bijdrager).'],
    });
  }
  return uit;
}

async function main() {
  const { values: a } = parseArgs({
    options: { 'lees-database': { type: 'boolean', default: false }, map: { type: 'string', default: 'docs/design' } },
  });
  if (a['lees-database']) {
    const stand = await momentopname(await leesClient(), EDITIES);
    fs.writeFileSync(STAND, JSON.stringify(stand, null, 1) + '\n');
    console.log(`Momentopname: ${stand.editions.length} edities, ${stand.subs.length} subedities, ${stand.photos.length} foto's → ${STAND}`);
    return;
  }
  const s = JSON.parse(fs.readFileSync(STAND, 'utf8'));
  const uit = bestandenB3(s);
  for (const [n, inhoud] of Object.entries(uit)) fs.writeFileSync(path.join(a.map, n), inhoud);
  console.log(`Folio B3: geschreven\n${Object.keys(uit).map((n) => `  ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => { console.error(e.message); process.exit(1); });
}
