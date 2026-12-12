// Genereert de scripts van Folio ronde D (de kleine groepen), besluiten van Eric van 2026-12-12:
//   docs/design/datacorrectie-folio-d-01.sql   E796, E1277, E327, E2003, E3400 (de vijf eenvoudige)
//   docs/design/datacorrectie-folio-d-02.sql   E3267 en E3348 (elk een nieuwe gewone editie voor de heruitgave)
//   en per portie een herstelscript (-01-herstel.sql, -02-herstel.sql).
//   Onderzoek en besluiten: docs/design/folio-ronde-47-66.md ("Voorstel: ronde D").
//
//   node scripts/genereer-folio-d.mjs --lees-database   (momentopname docs/design/folio-d-stand.json, alleen lezen)
//   node scripts/genereer-folio-d.mjs                   (scripts uit de momentopname)
//
// De waarden vooraf komen uit de momentopname; het script stopt als de database intussen anders is.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { herstelSql, leesClient, momentopname, portieSql } from './folio-ingrepen.mjs';

export const STAND = 'docs/design/folio-d-stand.json';
export const EDITIES = [796, 1277, 327, 2003, 3400, 3267, 3348, 3799];
export const FOLIO = 2;
const STATE = { Lettered: 1, Numbered: 2, Limited: 8 };

/** Hulp: één rij uit de momentopname, of een fout. */
function rij(lijst, id, wat) {
  const r = lijst.find((x) => x.id === id);
  if (!r) throw new Error(`${wat} ${id} staat niet in de momentopname.`);
  return r;
}
/** { veld: { voor, na } } voor de velden die echt veranderen; een veld dat al de waarde "na" heeft, valt weg. */
function velden(huidig, na) {
  const uit = {};
  for (const [k, v] of Object.entries(na)) {
    if (!(k in huidig)) throw new Error(`Veld ${k} bestaat niet.`);
    if (JSON.stringify(huidig[k]) !== JSON.stringify(v)) uit[k] = { voor: huidig[k], na: v };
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
const fotosVan = (s, editie, naar) => {
  const ids = s.photos.filter((f) => f.edition_id === editie && f.sub_edition_id === null).map((f) => f.id);
  return {
    soort: 'fotos', van: editie, naar, ids,
    hoofd: s.photos.filter((f) => ids.includes(f.id) && f.is_main).length,
    hoofdNaar: s.photos.filter((f) => f.sub_edition_id === naar && f.is_main).length,
  };
};
const lettered = (sleutel, editie, oplage, nr) => ({
  soort: 'nieuweSub', sleutel,
  velden: {
    edition_id: editie, is_limited_edition: true, limited_state_id: STATE.Lettered, name: 'Lettered Edition',
    limited_edition_count: oplage, impression_label: `${oplage} lettered copies not for sale`, catalogue_number: nr,
    sequence_number: 2, slipcase: false, dustjacket: false, clamshell: false,
  },
});
const bijdragers = (s, id) => s.contributors.filter((c) => c.edition_id === id).map(({ contributor_id, role }) => ({ contributor_id, role }));
const werken = (s, id) => s.work_editions.filter((w) => w.edition_id === id).map((w) => w.work_id);

/** Een nieuwe gewone editie voor een heruitgave: titel, uitgever, reeks en taal van de oude editie. */
function nieuweEditie(s, oud, sleutel, v) {
  const e = rij(s.editions, oud, 'Editie');
  return {
    soort: 'nieuweEditie', sleutel,
    velden: {
      title: e.title, publisher_id: e.publisher_id, series_id: e.series_id, language: e.language,
      publication_year: v.publication_year, catalogue_number: null, sequence_number: null, isbn: null, folio_number: null,
      is_limited_edition: false, limited_edition_count: null,
      size_dimensions: v.size_dimensions, pages_description: v.pages_description ?? null, binding_type: v.binding_type,
      typeface: v.typeface ?? null, printer: v.printer, binder: v.binder, details: null, publisher_url: null,
      slipcase: v.slipcase, dustjacket: false, clamshell: false, notes: v.notes,
    },
    werken: werken(s, oud),
    bijdragers: bijdragers(s, oud),
  };
}

export function portiesD(s) {
  const p1 = [
    { groep: 'E796', ingrepen: [editieIngreep(s, 796, { is_limited_edition: false }, { limited_edition_count: null })] },
    { groep: 'E1277', ingrepen: [editieIngreep(s, 1277, { is_limited_edition: false, limited_edition_count: null })] },
    {
      groep: 'E327',
      ingrepen: [
        editieIngreep(s, 327, { is_limited_edition: false, limited_edition_count: null }),
        subIngreep(s, 95, { name: 'Limited Edition' }, { is_limited_edition: true, limited_state_id: STATE.Limited, limited_edition_count: 100 }),
      ],
    },
    {
      groep: 'E2003',
      ingrepen: [
        editieIngreep(s, 2003, { is_limited_edition: false }, { limited_edition_count: null }),
        subIngreep(s, 4361, { limited_state_id: STATE.Limited, name: 'Limited Edition' }, { is_limited_edition: true, limited_edition_count: null }),
      ],
    },
    {
      groep: 'E3400',
      ingrepen: [
        editieIngreep(s, 3400, { is_limited_edition: false, limited_edition_count: null }),
        subIngreep(s, 7328, { name: 'Limited Edition', impression_label: 'Limited to 1000 copies' }, { is_limited_edition: true, limited_state_id: STATE.Limited, limited_edition_count: 1000 }),
        { soort: 'weg', id: 7329, verwacht: { edition_id: 3400, catalogue_number: '2168.0', is_limited_edition: false } },
      ],
    },
  ];

  const e3348 = rij(s.editions, 3348, 'Editie');
  const p2 = [
    {
      groep: 'E3267',
      ingrepen: [
        nieuweEditie(s, 3267, 'E3267-2014', {
          publication_year: 2014,
          size_dimensions: '377 × 277 × 34–36 mm',
          pages_description: '2 vols: [i–vi], [1] 2–284 [285–290]; [i–vi], [1] 2–258 [259–266]',
          binding_type: 'Full canvas', slipcase: true, printer: 'PiginiGroup', binder: 'PiginiGroup',
          notes: 'First printing reissued [i.e. second impression]: 2014. Now measuring 377 × 277 × 34–36 mm with pagination '
            + '[i–vi], [1] 2–284 [285–290] for the first volume and [i–vi], [1] 2–258 [259–266] for the second. Printed and '
            + 'bound by PiginiGroup. Red slip cases. Printed without limitation in a further reduced format (Folio 78, under '
            + 'catalogue number 1637).',
        }),
        editieIngreep(s, 3267, { is_limited_edition: false }, { limited_edition_count: null }),
        subIngreep(s, 7185, {
          limited_state_id: STATE.Numbered, name: 'Numbered Edition', limited_edition_count: 1000,
          impression_label: 'Limited to 1000 numbered copies',
        }, { is_limited_edition: true }),
        lettered('E3267-lettered', 3267, 20, '1637.3'),
        subIngreep(s, 7186, { edition_id: { nieuw: 'E3267-2014' }, sequence_number: 1 }, { is_limited_edition: false }),
        fotosVan(s, 3267, 7185),
      ],
    },
    {
      groep: 'E3348',
      ingrepen: [
        nieuweEditie(s, 3348, 'E3348-2016', {
          publication_year: 2016,
          size_dimensions: '253 × 190 × 22 mm',
          binding_type: 'Full cloth', slipcase: true, printer: 'Memminger MedienCentrum', binder: 'Real Lachenmaier',
          notes: 'First printing reissued [second impression]: 2016, printed without limitation in a reduced format with a new '
            + 'binding: full grey cloth blocked in silver, blue and black; black endleaves; grey slip case (Folio 78, under '
            + 'catalogue number 1718). u/wcarter dates this reissue to 2015.',
        }),
        editieIngreep(s, 3348, { is_limited_edition: false }, { limited_edition_count: null }),
        subIngreep(s, 7275, {
          limited_state_id: STATE.Limited, name: 'Limited Edition', limited_edition_count: 1000,
          impression_label: 'Limited to 1000 copies, each signed by Quentin Blake',
          // de fysieke velden van de editie, zoals in C1 (leeg op de subeditie)
          binding_type: e3348.binding_type, slipcase: e3348.slipcase, dustjacket: e3348.dustjacket, clamshell: e3348.clamshell,
          size_dimensions: e3348.size_dimensions, typeface: e3348.typeface,
        }, { is_limited_edition: true }),
        lettered('E3348-lettered', 3348, 25, '1718.3'),
        subIngreep(s, 7276, { edition_id: { nieuw: 'E3348-2016' }, sequence_number: 1 }, { is_limited_edition: false }),
      ],
    },
  ];
  const limitedStates = Object.fromEntries(s.limited_states.map((l) => [l.id, l.name]));
  return [
    { ronde: 'd', portie: '01', groepen: p1, limitedStates },
    { ronde: 'd', portie: '02', groepen: p2, limitedStates },
  ];
}

const KOPTEKST = {
  '01': [
    'Datacorrectie The Folio Society, ronde D, portie 01 van 02: de vijf eenvoudige (E796, E1277, E327, E2003, E3400).',
    'Gegenereerd door scripts/genereer-folio-d.mjs uit de momentopname folio-d-stand.json. Niet met de hand aanpassen;',
    'lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, ronde D.',
    '',
    'E796 en E1277: vlag false (E1277 ook de oplage 1000 leeg), geen subeditie. E327: vlag false, oplage 1100 leeg, S95',
    'krijgt de naam "Limited Edition" (S94 en het label van S95 blijven). E2003: vlag false, S4361 wordt Limited "Limited',
    'Edition" zonder oplage. E3400: vlag false, oplage leeg, S7328 "Limited Edition" met label "Limited to 1000 copies";',
    'S7329 (2168.0, dubbel van E3799) verdwijnt.',
  ],
  '02': [
    'Datacorrectie The Folio Society, ronde D, portie 02 van 02: de heruitgaven van E3267 (2014) en E3348 (2016).',
    'Gegenereerd door scripts/genereer-folio-d.mjs uit de momentopname folio-d-stand.json. Niet met de hand aanpassen;',
    'lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, ronde D.',
    '',
    'Per editie: een nieuwe gewone editie zonder catalogusnummer (velden van de heruitgave, werk en bijdragers van de',
    'oude editie); de printing (S7186, S7276) verhuist ernaar en houdt haar nummer; de oude editie wordt een container',
    '(vlag false) met de limited (E3267: Numbered 1000 en de 14 foto\'s van de editie; E3348: Limited 1000 met de fysieke',
    'velden van de editie) en een nieuwe Lettered (1637.3, 20; 1718.3, 25).',
  ],
};
const NAKIJKEN = {
  '01': '/edition/327 en /edition/2003 (Standard-kaart en Limited Edition), /edition/3400 (één Limited Edition, geen standard-kaart), /edition/796 en /edition/1277 (gewone edities)',
  '02': '/edition/3267 en /edition/3348 (Numbered of Limited en Lettered, geen standard-kaart); de nieuwe edities via de titelpagina (één printing)',
};

/** Alle bestanden: naam → inhoud. @returns {Record<string, string>} */
export function bestandenD(s) {
  /** @type {Record<string, string>} */
  const uit = {};
  for (const p of portiesD(s)) {
    const herstel = `datacorrectie-folio-d-${p.portie}-herstel.sql`;
    uit[`datacorrectie-folio-d-${p.portie}.sql`] = portieSql(p, { kopTekst: KOPTEKST[p.portie], nakijken: NAKIJKEN[p.portie], herstelBestand: herstel });
    uit[herstel] = herstelSql(p, {
      kopTekst: [`Herstel van ronde D, portie ${p.portie} (datacorrectie-folio-d-${p.portie}.sql). Gegenereerd door scripts/genereer-folio-d.mjs.`,
        'Zet elke gewijzigde rij terug uit de back-up (datacorrectie_fs_d_backup_*), zet weggehaalde subedities terug met hun',
        'id, en verwijdert wat de portie nieuw maakte (subedities, edities met hun werk- en bijdragerkoppelingen).'],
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
  const uit = bestandenD(s);
  for (const [n, inhoud] of Object.entries(uit)) fs.writeFileSync(path.join(a.map, n), inhoud);
  console.log(`Folio ronde D: geschreven\n${Object.keys(uit).map((n) => `  ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => { console.error(e.message); process.exit(1); });
}
