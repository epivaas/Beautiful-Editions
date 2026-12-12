// Genereert de scripts van de Letterpress Shakespeare (Folio, 38 edities zonder E3085), besluiten van Eric van
// 2026-12-12 (docs/design/folio-letterpress-shakespeare.md):
//   docs/design/datacorrectie-folio-ls-01.sql (proef E3052 The Tempest), -02.sql ... (porties van hoogstens 10),
//   en per portie een herstelscript (-NN-herstel.sql).
//
//   node scripts/genereer-folio-ls.mjs --lees-database   (momentopname docs/design/folio-ls-stand.json, alleen lezen)
//   node scripts/genereer-folio-ls.mjs                   (scripts uit de momentopname)
//
// Per editie:
//   - de editie wordt een container: vlag false, oplage leeg. De vier van 2007 krijgen ook clamshell true en slipcase
//     false, en de maat van het begeleidingsdeel uit Folio 78 achteraan in hun notes;
//   - .1 (het letterpress-deel) blijft met zijn nummer: Numbered, "Numbered Edition", oplage 3750, 1980 of 1000, label
//     "Limited to N numbered copies", lege fysieke velden van de editie, notes met (groep 1000) de zin over de
//     nummering "in harmony" en de zin over het begeleidingsdeel; de eigen foto's van de editie gaan ernaar;
//   - .2 (het begeleidingsdeel) verdwijnt;
//   - een nieuwe Lettered .2 bij de edities waarvan de bron lettered noemt (3750 + 25, Sonnets 1980 + 20); niet bij
//     de 26 met "Only 1000 copies".
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { herstelSql, leesClient, momentopname, portieSql } from './folio-ingrepen.mjs';
import { heelNummer } from './genereer-folio-c1.mjs';

export const STAND = 'docs/design/folio-ls-stand.json';
export const EDITIES = [2984, 3003, 3011, 3038, 3052, 3063, 3072, 3110, 3111, 3125, 3132, 3180, 3193, 3197, 3205, 3212,
  3250, 3265, 3280, 3281, 3309, 3310, 3331, 3332, 3405, 3406, 3407, 3409, 3477, 3478, 3491, 3492, 3521, 3522, 3548,
  3549, 3550, 3551];
export const PROEF = 3052;
export const MAX_PER_PORTIE = 10;
export const FOLIO = 2;
const STATE = { Lettered: 1, Numbered: 2 };
/** De vier van 2007: de maat van het begeleidingsdeel uit Folio 78 (Eric, 2026-12-12). */
export const MAAT_2007 = { 2984: '222 × 142 × 30 mm', 3003: '222 × 143 × 31 mm', 3011: '222 × 143 × 26 mm', 3038: '222 × 142 × 31 mm' };
export const BEGELEIDING = 'Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text '
  + 'in a special Folio binding, which was available to purchase separately in 2016.';

/** Groep per editie uit de bron: 3750 (+ 25 lettered), 1980 (+ 20 lettered) of 1000 ("numbered in harmony"). */
export function groepVan(e, s1) {
  const n = e.notes ?? '';
  if (/numbered in harmony/.test(n)) return { oplage: 1000, lettered: null };
  if (/3750 numbered copies/.test(n + ' ' + (s1.impression_label ?? ''))) return { oplage: 3750, lettered: 25 };
  if (/1980 numbered copies/.test(n)) return { oplage: 1980, lettered: 20 };
  throw new Error(`E${e.id}: geen limitatie gevonden in de notes of het label.`);
}

/** De zin over de nummering "in harmony" uit de notes (letterlijk). */
export function harmonie(e) {
  const n = e.notes ?? '';
  const citaat = n.match(/‘(Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number)’/);
  if (citaat) return `The leaf following the title-page reads in part ‘${citaat[1]}’.`;
  const zin = n.match(/Only 1000 copies printed, numbered in harmony with earlier volumes in the series\./);
  if (zin) return zin[0];
  throw new Error(`E${e.id}: de zin over de nummering staat niet in de notes.`);
}

function velden(huidig, na) {
  const uit = {};
  for (const [k, v] of Object.entries(na)) {
    if (!(k in huidig)) throw new Error(`Veld ${k} bestaat niet.`);
    if (JSON.stringify(huidig[k]) !== JSON.stringify(v)) uit[k] = { voor: huidig[k], na: v };
  }
  return uit;
}

/** Eén editie als groep ingrepen. */
export function groepLs(s, id) {
  const e = s.editions.find((x) => x.id === id);
  if (!e) throw new Error(`E${id} staat niet in de momentopname.`);
  if (e.publisher_id !== FOLIO || e.is_limited_edition !== true) throw new Error(`E${id}: niet Folio of niet limited.`);
  const basis = heelNummer(e.catalogue_number);
  const subs = s.subs.filter((x) => x.edition_id === id);
  const s1 = subs.find((x) => x.is_limited_edition);
  const s2 = subs.find((x) => !x.is_limited_edition);
  if (subs.length !== 2 || !s1 || !s2) throw new Error(`E${id}: verwacht één limited en één niet-limited subeditie.`);
  if (String(s1.catalogue_number) !== `${basis}.1` || String(s2.catalogue_number) !== `${basis}.2`) {
    throw new Error(`E${id}: nummers ${s1.catalogue_number} en ${s2.catalogue_number} zijn niet ${basis}.1 en ${basis}.2.`);
  }
  if (s1.notes !== null) throw new Error(`E${id}: S${s1.id} heeft al notes.`);
  if (s.photos.some((f) => f.sub_edition_id === s2.id)) throw new Error(`E${id}: het begeleidingsdeel S${s2.id} heeft foto's.`);
  const g = groepVan(e, s1);
  const van2007 = id in MAAT_2007;

  const naE = { is_limited_edition: false, limited_edition_count: null };
  if (van2007) {
    naE.slipcase = false;
    naE.clamshell = true;
    if (!/available to purchase separately from 2016\.$/.test(e.notes ?? '')) throw new Error(`E${id}: de notes eindigen anders dan verwacht.`);
    naE.notes = `${e.notes} Vol. [2] measures ${MAAT_2007[id]} (Folio 78).`;
  }
  const doos = van2007 ? { slipcase: false, clamshell: true } : { slipcase: e.slipcase, clamshell: e.clamshell };
  const maatE = (e.size_dimensions ?? '').replace(/\s*\(vol\. \[1\]\)\s*$/, '');
  if (s1.size_dimensions === null && (!maatE || /Vol\. \[2\]/.test(maatE))) throw new Error(`E${id}: geen bruikbare maat van deel [1].`);
  const na1 = {
    limited_state_id: STATE.Numbered,
    name: 'Numbered Edition',
    limited_edition_count: g.oplage,
    impression_label: `Limited to ${g.oplage} numbered copies`,
    notes: g.oplage === 1000 ? `${harmonie(e)} ${BEGELEIDING}` : BEGELEIDING,
    size_dimensions: s1.size_dimensions ?? maatE,
    binding_type: s1.binding_type ?? e.binding_type,
    typeface: s1.typeface ?? e.typeface,
    dustjacket: e.dustjacket,
    ...doos,
  };
  const ingrepen = [
    { soort: 'editie', id, velden: velden(e, naE), verwacht: { publisher_id: FOLIO, catalogue_number: e.catalogue_number } },
    { soort: 'sub', id: s1.id, velden: velden(s1, na1), verwacht: { edition_id: id, catalogue_number: s1.catalogue_number, is_limited_edition: true } },
    { soort: 'weg', id: s2.id, verwacht: { edition_id: id, catalogue_number: s2.catalogue_number, is_limited_edition: false } },
  ];
  if (g.lettered) {
    ingrepen.push({
      soort: 'nieuweSub', sleutel: `E${id}-lettered`,
      velden: {
        edition_id: id, is_limited_edition: true, limited_state_id: STATE.Lettered, name: 'Lettered Edition',
        limited_edition_count: g.lettered, impression_label: `${g.lettered} lettered copies not for sale`,
        catalogue_number: `${basis}.2`, sequence_number: 2, slipcase: false, dustjacket: false, clamshell: false,
      },
    });
  }
  const eigen = s.photos.filter((f) => f.edition_id === id && f.sub_edition_id === null);
  if (eigen.length) {
    ingrepen.push({
      soort: 'fotos', van: id, naar: s1.id, ids: eigen.map((f) => f.id),
      hoofd: eigen.filter((f) => f.is_main).length,
      hoofdNaar: s.photos.filter((f) => f.sub_edition_id === s1.id && f.is_main).length,
    });
  }
  return { groep: `E${id}`, titel: e.title, oplage: g.oplage, lettered: g.lettered, ingrepen };
}

/** Proef apart, dan de rest in porties van hoogstens 10 (even groot). */
export function portiesLs(s) {
  const groepen = EDITIES.map((id) => groepLs(s, id));
  const proef = groepen.find((g) => g.groep === `E${PROEF}`);
  const rest = groepen.filter((g) => g !== proef);
  const delen = [[proef]];
  const aantal = Math.ceil(rest.length / MAX_PER_PORTIE);
  let i = 0;
  for (let k = 0; k < aantal; k++) {
    const n = Math.ceil((rest.length - i) / (aantal - k));
    delen.push(rest.slice(i, i + n));
    i += n;
  }
  const limitedStates = Object.fromEntries(s.limited_states.map((l) => [l.id, l.name]));
  return delen.map((groepenP, k) => ({ ronde: 'ls', portie: String(k + 1).padStart(2, '0'), groepen: groepenP, limitedStates }));
}

/** Alle bestanden: naam → inhoud. @returns {Record<string, string>} */
export function bestandenLs(s) {
  const delen = portiesLs(s);
  /** @type {Record<string, string>} */
  const uit = {};
  for (const p of delen) {
    const herstel = `datacorrectie-folio-ls-${p.portie}-herstel.sql`;
    const titels = p.groepen.map((g) => `${g.groep} ${g.titel.replace(/^The Letterpress Shakespeare[,:]\s*/i, '').replace(/\s+/g, ' ').slice(0, 40)}`);
    const nLettered = p.groepen.filter((g) => g.lettered).length;
    const kopTekst = [
      `Datacorrectie The Folio Society, Letterpress Shakespeare, portie ${p.portie} van ${String(delen.length).padStart(2, '0')}${p.portie === '01' ? ' (proef)' : ''}: ${p.groepen.length} ${p.groepen.length === 1 ? 'editie' : 'edities'}, ${nLettered} nieuwe Lettered.`,
      'Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;',
      'lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.',
      '',
      'Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase',
      'false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",',
      'lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het',
      'begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.',
      '',
      ...titels.map((t) => `  ${t}`),
    ];
    uit[`datacorrectie-folio-ls-${p.portie}.sql`] = portieSql(p, {
      kopTekst,
      nakijken: `/edition/${p.groepen[0].groep.slice(1)} (${p.groepen[0].lettered ? 'Numbered Edition en Lettered Edition' : 'alleen de Numbered Edition'}, geen standard-kaart, geen printings)`,
      herstelBestand: herstel,
    });
    uit[herstel] = herstelSql(p, {
      kopTekst: [`Herstel van de Letterpress Shakespeare, portie ${p.portie} (datacorrectie-folio-ls-${p.portie}.sql). Gegenereerd door`,
        'scripts/genereer-folio-ls.mjs. Zet elke gewijzigde rij terug uit de back-up (datacorrectie_fs_ls_backup_*), zet de',
        'begeleidingsdelen terug met hun id en verwijdert de nieuwe Lettered.'],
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
  const uit = bestandenLs(s);
  for (const [n, inhoud] of Object.entries(uit)) fs.writeFileSync(path.join(a.map, n), inhoud);
  const delen = portiesLs(s);
  console.log(`Letterpress Shakespeare: ${delen.reduce((t, p) => t + p.groepen.length, 0)} edities in ${delen.length} porties (${delen.map((p) => p.groepen.length).join(', ')}), geschreven:\n${Object.keys(uit).map((n) => `  ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => { console.error(e.message); process.exit(1); });
}
