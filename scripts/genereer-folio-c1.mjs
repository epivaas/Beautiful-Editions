// Genereert de scripts van ronde C1 (Folio, de limited edities zonder subeditie met één soort exemplaren):
//   docs/design/datacorrectie-folio-c1-01.sql (proef), -02.sql, ... (porties van hoogstens 10) en
//   docs/design/datacorrectie-folio-c1-herstel.sql. Onderzoek en besluiten: docs/design/folio-ronde-47-66.md.
//
//   node scripts/genereer-folio-c1.mjs [--csv docs/design/folio-ronde-47-66.csv] [--map docs/design]
//
// Bron: de rijen van het csv met ronde = C1. Rijen met zekerheid "nakijken" of "stop" blijven eruit tot Eric beslist
// (zet dan de zekerheid op "zeker" of "waarschijnlijk" en genereer opnieuw).
//
// Per editie:
//   - een nieuwe limited subeditie: soort en naam uit het csv, oplage (of count_note), het hele catalogusnummer
//     van de editie (2141 blijft 2141, 1500.0 wordt 1500; geen .1), label en notes uit het csv, sequence_number 1,
//     publication_year leeg, en de fysieke velden van de editie (zoals bij het First printing-script).
//     Uitzondering: een zelf toegekend nummer met een punt dat al door een printing elders gebruikt wordt, krijgt
//     de geneste vorm C.1 (1002.5 → 1002.5.1, zoals 2496.5.1), als het csv dat zo zegt;
//     en een nummer dat Eric uitdrukkelijk deelt met bestaande subedities (GEDEELD_NUMMER: E874 krijgt 407.0, ook
//     het nummer van 34 subedities van de toneelstukken "see item 407", die blijven onaangeroerd);
//   - de eigen foto's van de editie gaan naar die subeditie (alleen foto's; is_main blijft, want de nieuwe
//     subeditie heeft nog geen hoofdfoto: de regel van patroon A);
//   - de editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets aan.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { parseCsv } from './genereer-patroon-a.mjs';

export const CSV = 'docs/design/folio-ronde-47-66.csv';
export const PROEF = 3772; // Genesis
export const MAX_PER_PORTIE = 10;
export const SOORTEN = ['Numbered', 'Limited', 'Lettered', 'Roman Numeral'];

/**
 * Nummers die Eric uitdrukkelijk laat delen (2026-12-12): het nummer zelf (exact het nummer van de editie) en hoeveel
 * subedities van andere edities het al dragen. Het script stopt als dat aantal anders is.
 */
export const GEDEELD_NUMMER = { 874: { nummer: '407.0', anderen: 34 } };

/**
 * Edities die in een vaste portie moeten (Eric): edition_id → portienummer. Zie porties().
 * @type {Record<number, number>}
 */
export const VASTE_PORTIE = { 874: 3 };

/** Velden die de nieuwe subeditie van de editie overneemt (zoals bij de First printing). */
export const GEKOPIEERD = ['binding_type', 'slipcase', 'dustjacket', 'clamshell', 'size_dimensions', 'typeface'];

const leeg = (v) => v === undefined || v === null || String(v).trim() === '';

/** Het hele nummer: "1500.0" → "1500", "2141" → "2141", "124.6" → "124.6". */
export function heelNummer(cat) {
  const t = String(cat ?? '').trim();
  if (!/^\d+(\.\d+)?$/.test(t)) throw new Error(`Catalogusnummer "${cat}" is geen getal.`);
  return t.replace(/\.0$/, '');
}

/** Toegestane nummers voor de nieuwe subeditie: het hele nummer, of bij een nummer met een punt de geneste vorm C.1. */
export function toegestaneNummers(cat) {
  const h = heelNummer(cat);
  return h.includes('.') ? [h, `${h}.1`] : [h];
}

/** De edities van ronde C1 uit de csv-rijen (objecten met de kolommen van het csv). */
export function leesC1(rijen) {
  const c1 = rijen.filter((r) => r.ronde === 'C1');
  const perEditie = new Map();
  for (const r of c1) {
    if (perEditie.has(r.edition_id)) throw new Error(`E${r.edition_id} heeft meer dan één rij in ronde C1.`);
    perEditie.set(r.edition_id, r);
  }
  const klaar = [], wacht = [];
  for (const r of perEditie.values()) {
    const e = {
      edition_id: Number(r.edition_id),
      titel: r.titel,
      cat: r.catalogusnummer.trim(),
      jaar: Number(r.jaar),
      oplage_editie: leeg(r.oplage_editie) ? null : Number(r.oplage_editie),
      state: r.voorstel_soort,
      name: r.voorstel_naam,
      oplage: leeg(r.voorstel_oplage) ? null : Number(r.voorstel_oplage),
      count_note: leeg(r.voorstel_count_note) ? null : r.voorstel_count_note.trim(),
      notes: leeg(r.voorstel_notes_sub) ? null : r.voorstel_notes_sub.trim(),
      nieuw_nr: r.voorstel_catalogusnummer.trim(),
      label: r.voorstel_label.trim(),
      zekerheid: r.zekerheid,
      gedeeld: GEDEELD_NUMMER[Number(r.edition_id)]?.anderen ?? 0,
    };
    controleerEen(e);
    (['zeker', 'waarschijnlijk'].includes(e.zekerheid) ? klaar : wacht).push(e);
  }
  return { klaar, wacht };
}

function controleerEen(e) {
  const id = `E${e.edition_id}`;
  if (!Number.isInteger(e.edition_id) || e.edition_id <= 0) throw new Error(`Geen edition_id: ${e.edition_id}`);
  if (!Number.isInteger(e.jaar)) throw new Error(`${id}: geen jaar.`);
  if (!SOORTEN.includes(e.state)) throw new Error(`${id}: onbekende soort "${e.state}".`);
  if (e.name !== `${e.state} Edition`) throw new Error(`${id}: naam "${e.name}" past niet bij soort ${e.state}.`);
  if (e.oplage === null && e.count_note === null) throw new Error(`${id}: geen oplage en geen count_note.`);
  if (e.oplage !== null && (!Number.isInteger(e.oplage) || e.oplage <= 0)) throw new Error(`${id}: oplage ${e.oplage}?`);
  if (e.oplage_editie !== null && e.oplage !== null && e.oplage_editie !== e.oplage) {
    throw new Error(`${id}: oplage van de editie ${e.oplage_editie} is niet de voorgestelde ${e.oplage}.`);
  }
  const g = GEDEELD_NUMMER[e.edition_id];
  if (g) {
    if (e.nieuw_nr !== g.nummer || e.cat !== g.nummer || e.gedeeld !== g.anderen) {
      throw new Error(`${id}: gedeeld nummer moet ${g.nummer} zijn (het nummer van de editie, ${g.anderen} anderen).`);
    }
  } else if (e.gedeeld) {
    throw new Error(`${id}: gedeeld nummer zonder uitzondering in GEDEELD_NUMMER.`);
  } else if (!toegestaneNummers(e.cat).includes(e.nieuw_nr)) {
    throw new Error(`${id}: nummer ${e.nieuw_nr} is niet het hele nummer van ${e.cat} (of de geneste vorm).`);
  }
  if (leeg(e.label)) throw new Error(`${id}: geen label.`);
}

/**
 * Proef apart, de rest in zo weinig mogelijk porties van hoogstens MAX_PER_PORTIE, even groot (csv-volgorde).
 * Daarna gaat elke editie uit VASTE_PORTIE naar haar portie (achteraan); wordt die te groot, dan schuift de laatste
 * gewone editie van die portie naar een nieuwe portie achteraan, zodat de andere porties niet veranderen.
 */
export function porties(klaar, proef = PROEF, vast = VASTE_PORTIE) {
  const p = klaar.find((e) => e.edition_id === proef);
  if (!p) throw new Error(`Proef E${proef} staat niet bij de edities die klaar zijn.`);
  const vasteIds = Object.keys(vast).map(Number);
  const vaste = klaar.filter((e) => vasteIds.includes(e.edition_id));
  const rest = klaar.filter((e) => e !== p && !vasteIds.includes(e.edition_id));
  const aantal = Math.ceil(rest.length / MAX_PER_PORTIE);
  const uit = [[p]];
  let i = 0;
  for (let k = 0; k < aantal; k++) {
    const n = Math.ceil((rest.length - i) / (aantal - k));
    uit.push(rest.slice(i, i + n));
    i += n;
  }
  const extra = [];
  for (const e of vaste) {
    const nr = vast[e.edition_id];
    if (!Number.isInteger(nr) || nr < 2 || nr > uit.length) throw new Error(`E${e.edition_id}: portie ${nr} bestaat niet.`);
    const d = uit[nr - 1];
    d.push(e);
    if (d.length > MAX_PER_PORTIE) {
      const i = d.findLastIndex((x) => !vasteIds.includes(x.edition_id));
      extra.push(...d.splice(i, 1));
    }
  }
  for (let k = 0; k < extra.length; k += MAX_PER_PORTIE) uit.push(extra.slice(k, k + MAX_PER_PORTIE));
  return uit;
}

const q = (s) => (s === null || s === undefined ? 'null' : `'${String(s).replace(/'/g, "''")}'`);
const KOP = '-- =====================================================================================================';
const LIJN = '-- -----------------------------------------------------------------------------------------------------';

function controleerLijst(edities) {
  if (!edities.length) throw new Error('Geen edities.');
  if (edities.length > MAX_PER_PORTIE) throw new Error(`Meer dan ${MAX_PER_PORTIE} edities in één script.`);
  const ids = new Set(), nrs = new Set();
  for (const e of edities) {
    controleerEen(e);
    if (ids.has(e.edition_id)) throw new Error(`E${e.edition_id} staat twee keer in de lijst.`);
    if (nrs.has(e.nieuw_nr)) throw new Error(`Nummer ${e.nieuw_nr} staat twee keer in de lijst.`);
    ids.add(e.edition_id); nrs.add(e.nieuw_nr);
  }
}

export function c1Sql(edities, { portie = '01', totaal = 1 } = {}) {
  controleerLijst(edities);
  const kopie = GEKOPIEERD.join(', ');
  const kopieE = GEKOPIEERD.map((f) => `e.${f}`).join(', ');
  const verschil = GEKOPIEERD.map((f) => `s.${f} is distinct from e.${f}`).join(' or ');
  const proef = edities.length === 1 && edities[0].edition_id === PROEF;

  return `${KOP}
-- Datacorrectie The Folio Society, ronde C1, portie ${portie} van ${String(totaal).padStart(2, '0')}${proef ? ' (proef)' : ''}: ${edities.length} limited ${edities.length === 1 ? 'editie' : 'edities'} zonder subeditie.
-- Gegenereerd door scripts/genereer-folio-c1.mjs uit folio-ronde-47-66.csv (ronde = C1). Niet met de hand aanpassen
-- behalve blok 1; pas anders het csv aan en genereer opnieuw. Onderzoek en besluiten: folio-ronde-47-66.md.
--
-- Per editie: een nieuwe limited subeditie met soort, naam, oplage (of count_note) en label uit het csv, het hele
-- catalogusnummer van de editie (geen .1; alleen 1002.5 krijgt de geneste vorm 1002.5.1; E874 krijgt 407.0, dat
-- ook 34 subedities van de toneelstukken dragen: dat mag, die blijven onaangeroerd), notes uit het csv,
-- sequence_number 1, jaar leeg, en de fysieke velden van de editie
-- (${GEKOPIEERD.join(', ')}). De eigen foto's van de editie gaan naar die subeditie (is_main blijft).
-- De editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/${edities[0].edition_id} (één limited edition-kaart met de foto's, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-c1-herstel.sql (één herstelscript voor alle porties).
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - niet limited gemarkeerd is, al een subeditie heeft, of een ander nummer, jaar of andere oplage heeft dan hieronder;
--   - foto's heeft die ook aan een subeditie hangen;
--   - als het nieuwe nummer al gebruikt wordt door een subeditie (waar dan ook) of door een andere editie: de
--     foutmelding zegt welke rij het is (bij een gedeeld nummer: als het niet precies het verwachte aantal
--     subedities van andere edities is);
--   - of als een controle achteraf faalt (één nieuwe subeditie, velden, foto's, catalogusnummers, de editie zelf).
${KOP}

begin;

${LIJN}
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
${LIJN}
create temp table c1_param (edition_id int primary key) on commit drop;
insert into c1_param (edition_id) values
${edities.map((e, i) => `  (${e.edition_id})${i < edities.length - 1 ? ',' : ';'}    -- ${e.titel.replace(/\s+/g, ' ').slice(0, 70)}`).join('\n')}

${LIJN}
-- 2. Wat het script verwacht en maakt (niet aanpassen; pas het csv aan en genereer opnieuw)
${LIJN}
create temp table c1_editie (
  edition_id int primary key, cat text not null, jaar int not null, oplage_editie int,
  state text not null, name text not null, oplage int, count_note text, nieuw_nr text not null, label text not null,
  notes text, gedeeld int not null
) on commit drop;
insert into c1_editie values
${edities.map((e) => `  (${e.edition_id}, ${q(e.cat)}, ${e.jaar}, ${e.oplage_editie ?? 'null'}, ${q(e.state)}, ${q(e.name)}, ${e.oplage ?? 'null'}, ${q(e.count_note)}, ${q(e.nieuw_nr)},\n   ${q(e.label)},\n   ${q(e.notes)}, ${e.gedeeld})`).join(',\n')};

${LIJN}
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
${LIJN}
create table if not exists public.datacorrectie_fs_c1 (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_photos as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_c1 enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_backup_photos enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

${LIJN}
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
${LIJN}
do $$
declare
  r record;
  uitgever_id int;
  bezet text;
  n_gedeeld int;
begin
  if not exists (select 1 from c1_param) then raise exception 'Geen edities in blok 1.'; end if;
  if (select count(*) from c1_param) > ${MAX_PER_PORTIE} then raise exception 'Meer dan ${MAX_PER_PORTIE} edities in blok 1: verdeel in porties.'; end if;
  if exists (select 1 from c1_param p where not exists (select 1 from c1_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct v.state from c1_editie v join c1_param p using (edition_id)
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db, e.publication_year as jaar_db
           from c1_editie v join c1_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_c1 x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from true then raise exception 'E% is niet limited gemarkeerd.', r.edition_id; end if;
    if r.cat_db is distinct from r.cat or r.jaar_db is distinct from r.jaar then
      raise exception 'E% heeft catalogusnummer % en jaar %, verwacht % en %.', r.edition_id, r.cat_db, r.jaar_db, r.cat, r.jaar;
    end if;
    if r.limited_edition_count is distinct from r.oplage_editie then
      raise exception 'E% heeft oplage %, verwacht %.', r.edition_id, r.limited_edition_count, r.oplage_editie;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id) then
      raise exception 'E% heeft al een subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is not null) then
      raise exception 'E% heeft foto''s die ook aan een subeditie hangen.', r.edition_id;
    end if;
    -- het nieuwe nummer mag nergens anders in gebruik zijn (de editie zelf draagt het, dat is het patroon);
    -- bij een uitdrukkelijk gedeeld nummer: precies r.gedeeld subedities (van andere edities) en geen andere editie
    select string_agg(x.wat, '; '), count(*) filter (where x.soort = 's') into bezet, n_gedeeld from (
      select 's' as soort, 'subeditie S' || s.id || ' van E' || s.edition_id || ' ' || coalesce(e.title, '?') || ' ("'
             || coalesce(s.impression_label, s.name, '') || '")' as wat
      from public.sub_editions s left join public.editions e on e.id = s.edition_id
      where regexp_replace(trim(s.catalogue_number::text), '\\.0$', '') = regexp_replace(r.nieuw_nr, '\\.0$', '')
      union all
      select 'e', 'editie E' || e.id || ' ' || e.title
      from public.editions e
      where e.id <> r.edition_id
        and regexp_replace(trim(e.catalogue_number::text), '\\.0$', '') = regexp_replace(r.nieuw_nr, '\\.0$', '')
    ) x;
    if r.gedeeld > 0 then
      if n_gedeeld <> r.gedeeld or exists (select 1 from public.editions e where e.id <> r.edition_id
                 and regexp_replace(trim(e.catalogue_number::text), '\\.0$', '') = regexp_replace(r.nieuw_nr, '\\.0$', '')) then
        raise exception 'E%: nummer % mag alleen gedeeld worden met % subedities, maar het is in gebruik door %.',
          r.edition_id, r.nieuw_nr, r.gedeeld, bezet;
      end if;
    elsif bezet is not null then
      raise exception 'E%: nummer % is al in gebruik door %.', r.edition_id, r.nieuw_nr, bezet;
    end if;
  end loop;
end $$;

${LIJN}
-- 5. Back-up en stand vooraf
${LIJN}
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'c1', e from public.editions e join c1_param p on p.edition_id = e.id;

insert into public.datacorrectie_fs_backup_photos (backup_at, groep, r)
select now(), 'C1-E' || ph.edition_id, ph from public.photos ph join c1_param p on p.edition_id = ph.edition_id;

create temp table c1_voor on commit drop as
select p.edition_id,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id) as fotos,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id and ph.is_main) as hoofd
from c1_param p;

create temp table c1_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

${LIJN}
-- 6. De wijziging
${LIJN}
-- 6a. Eén nieuwe limited subeditie per editie
create temp table c1_nieuw (edition_id int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, count_note,
     catalogue_number, impression_label, notes, sequence_number, ${kopie})
  select e.id, true, ls.id, v.name, v.oplage, v.count_note, v.nieuw_nr, v.label, v.notes, 1, ${kopieE}
  from c1_editie v join c1_param p using (edition_id)
  join public.editions e on e.id = v.edition_id
  join public.limited_states ls on ls.name = v.state
  returning id, edition_id
)
insert into c1_nieuw (edition_id, sub_edition_id) select edition_id, id from nieuw;

insert into public.datacorrectie_fs_c1 (run_at, edition_id, sub_edition_id, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, v.nieuw_nr from c1_nieuw n join c1_editie v using (edition_id);

-- 6b. De eigen foto's van de editie naar de nieuwe subeditie; is_main blijft alleen als die er nog geen heeft
update public.photos ph
set sub_edition_id = n.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = n.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from c1_nieuw n
where ph.edition_id = n.edition_id
  and ph.sub_edition_id is null;

-- 6c. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from c1_param p
where e.id = p.edition_id;

${LIJN}
-- 7. Rapport en controles achteraf
${LIJN}
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c1', 'E' || v.edition_id, 1, 'nieuwe subeditie', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || ls.name || ' "' || s.name || '" '
                                   || coalesce(s.limited_edition_count::text, '-') || coalesce(' (' || s.count_note || ')', '')
                                   || ', "' || s.impression_label || '", ' || coalesce(s.binding_type, '-') || ', '
                                   || coalesce(s.size_dimensions, '-') || coalesce(', notes: ' || s.notes, ''), '; ')
                 from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                 left join public.limited_states ls on ls.id = s.limited_state_id
                 where n.edition_id = v.edition_id), 'geen'),
       true
from c1_editie v join c1_param p using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 2, 'editie (limited / oplage)',
       'true / ' || coalesce(v.oplage_editie::text, 'leeg'),
       (select e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg') from public.editions e where e.id = v.edition_id),
       true
from c1_editie v join c1_param p using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 3, 'foto''s (hoofdfoto''s): editie → subeditie',
       f.fotos || ' (' || f.hoofd || ') op de editie',
       (select count(*) || ' (' || count(*) filter (where ph.is_main) || ') op de subeditie'
        from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id),
       true
from c1_editie v join c1_voor f using (edition_id)
union all
select now(), 'c1', 'E' || v.edition_id, 101, 'CONTROLE precies één subeditie, de nieuwe', null, x.n::text,
       x.n = 1 and exists (select 1 from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                           where n.edition_id = v.edition_id and s.edition_id = v.edition_id)
from c1_editie v join c1_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = v.edition_id) x
union all
select now(), 'c1', 'E' || v.edition_id, 102, 'CONTROLE soort, naam, oplage, count_note, label, notes, volgorde; jaar en rest leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 1
from c1_editie v join c1_param p using (edition_id)
left join lateral (
  select count(*) as n from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.limited_states ls on ls.id = s.limited_state_id
  where n.edition_id = v.edition_id and s.is_limited_edition = true and ls.name = v.state and s.name = v.name
    and s.limited_edition_count is not distinct from v.oplage and s.count_note is not distinct from v.count_note
    and s.impression_label = v.label and s.sequence_number = 1 and s.publication_year is null
    and s.impression_number is null and s.limitation_number is null and s.isbn is null and s.details is null
    and s.publisher_url is null and s.pages_description is null and s.printer is null and s.binder is null
    and s.notes is not distinct from v.notes
) x on true
union all
select now(), 'c1', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden gelijk aan de editie', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from c1_editie v join c1_param p using (edition_id)
left join lateral (
  select count(*) as n from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id and (${verschil})
) x on true
union all
select now(), 'c1', 'E' || v.edition_id, 104, 'CONTROLE alle foto''s op de nieuwe subeditie, geen meer op de editie', null,
       x.op_sub || ' / ' || x.op_editie || ' / ' || x.hoofd,
       x.op_sub = f.fotos and x.op_editie = 0 and x.hoofd = f.hoofd
from c1_editie v join c1_voor f using (edition_id)
cross join lateral (
  select (select count(*) from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id) as op_sub,
         (select count(*) from public.photos ph where ph.edition_id = v.edition_id) as op_editie,
         (select count(*) from c1_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id
          where n.edition_id = v.edition_id and ph.is_main) as hoofd
) x
union all
select now(), 'c1', 'E' || v.edition_id, 105, 'CONTROLE catalogusnummers: editie ongewijzigd, subeditie = voorgesteld nummer, nergens dubbel (behalve uitdrukkelijk gedeeld)', null,
       x.cat_e || ' / ' || coalesce(x.cat_s, '-') || ' / ' || x.n,
       x.cat_e = v.cat and x.cat_s = v.nieuw_nr and x.n = 1 + v.gedeeld
from c1_editie v join c1_param p using (edition_id)
cross join lateral (
  select (select trim(e.catalogue_number::text) from public.editions e where e.id = v.edition_id) as cat_e,
         (select s.catalogue_number::text from c1_nieuw n join public.sub_editions s on s.id = n.sub_edition_id where n.edition_id = v.edition_id) as cat_s,
         (select count(*) from public.sub_editions s
          where regexp_replace(trim(s.catalogue_number::text), '\\.0$', '') = regexp_replace(v.nieuw_nr, '\\.0$', '')) as n
) x
union all
select now(), 'c1', 'E' || v.edition_id, 106, 'CONTROLE editie: alleen vlag en oplage gewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk and x.vlag
from c1_editie v join c1_param p using (edition_id)
cross join lateral (
  select (to_jsonb(b.r) - 'is_limited_edition' - 'limited_edition_count') = (to_jsonb(e) - 'is_limited_edition' - 'limited_edition_count') as gelijk,
         e.is_limited_edition = false and e.limited_edition_count is null as vlag
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'c1'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c1', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from c1_param)
from c1_totaal_voor t
union all
select now(), 'c1', 'ALLE', 901, 'CONTROLE foto''s in de hele database', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from c1_totaal_voor t
union all
select now(), 'c1', 'ALLE', 902, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten;
  end if;
end $$;

${KOP}
-- EINDE: laat precies één blok actief.
${KOP}

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || case when nr >= 100 then case when ok then '  ok' else '  FOUT' end else '' end
                    || E'\\n    voor: ' || coalesce(voor, '-') || E'\\n    na:   ' || coalesce(na, '-'),
                    E'\\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c1' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c1')
-- order by groep, nr;
`;
}

export function c1HerstelSql() {
  return `${KOP}
-- Herstel van ronde C1 (datacorrectie-folio-c1-*.sql): per editie uit het logboek datacorrectie_fs_c1 gaan de foto's
-- terug naar de editie (edition_id, sub_edition_id en is_main uit de back-up), verdwijnt de nieuwe subeditie en krijgt
-- de editie haar vlag en oplage terug. Gegenereerd door scripts/genereer-folio-c1.mjs.
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als een nieuwe subeditie intussen gewijzigd is (editie, nummer, limited),
-- andere foto's heeft dan die uit de back-up, of als een andere tabel ernaar verwijst; of als de editie intussen
-- weer limited is of een oplage heeft. Wat er dan moet gebeuren, beslist Eric eerst.
-- Standaard alle edities uit het logboek; om er één te herstellen: haal de delete-regel in blok 1 uit commentaar.
${KOP}

begin;

${LIJN}
-- 1. Welke edities
${LIJN}
create temp table herstel_param on commit drop as
select distinct edition_id from public.datacorrectie_fs_c1;
-- delete from herstel_param where edition_id <> ${PROEF};   -- alleen deze editie herstellen

create temp table herstel_c1 on commit drop as
select x.edition_id, x.sub_edition_id, x.catalogue_number
from public.datacorrectie_fs_c1 x join herstel_param p using (edition_id);

create temp table herstel_foto on commit drop as
select h.edition_id, (b.r).id as photo_id, (b.r).edition_id as edition_id_oud, (b.r).sub_edition_id as sub_oud,
       (b.r).is_main as main_oud
from herstel_c1 h join public.datacorrectie_fs_backup_photos b on b.groep = 'C1-E' || h.edition_id;

create temp table herstel_editie on commit drop as
select distinct on (h.edition_id) h.edition_id, (b.r).is_limited_edition as vlag_oud, (b.r).limited_edition_count as oplage_oud
from herstel_c1 h join public.datacorrectie_fs_backup_editions b on b.groep = 'E' || h.edition_id and b.rol = 'c1'
order by h.edition_id, b.backup_at desc;

${LIJN}
-- 2. Controles vooraf
${LIJN}
do $$
declare
  r record;
  fk record;
  n int;
begin
  if to_regclass('public.datacorrectie_fs_c1') is null then
    raise exception 'Geen logboek datacorrectie_fs_c1: er is niets te herstellen.';
  end if;
  if not exists (select 1 from herstel_c1) then raise exception 'Niets te herstellen.'; end if;
  if (select count(*) from herstel_c1) <> (select count(*) from herstel_param) then
    raise exception 'Een editie staat meer dan één keer in het logboek.';
  end if;
  if (select count(*) from herstel_editie) <> (select count(*) from herstel_param) then
    raise exception 'Van een editie ontbreekt de back-up.';
  end if;
  for r in select h.*, s.id as s_id, s.edition_id as s_ed, s.is_limited_edition, s.catalogue_number::text as nr,
                  e.is_limited_edition as e_vlag, e.limited_edition_count as e_oplage
           from herstel_c1 h left join public.sub_editions s on s.id = h.sub_edition_id
           left join public.editions e on e.id = h.edition_id loop
    if r.s_id is null then raise exception 'S% bestaat niet meer.', r.sub_edition_id; end if;
    if r.s_ed <> r.edition_id or r.is_limited_edition is not true or r.nr is distinct from r.catalogue_number then
      raise exception 'S% is intussen gewijzigd (editie, limited of nummer).', r.sub_edition_id;
    end if;
    if r.e_vlag is distinct from false or r.e_oplage is not null then
      raise exception 'E% is intussen weer limited of heeft een oplage.', r.edition_id;
    end if;
    -- de foto's op de subeditie zijn precies die uit de back-up
    if exists (select ph.id from public.photos ph where ph.sub_edition_id = r.sub_edition_id
               except select f.photo_id from herstel_foto f where f.edition_id = r.edition_id)
       or exists (select f.photo_id from herstel_foto f where f.edition_id = r.edition_id
                  except select ph.id from public.photos ph where ph.sub_edition_id = r.sub_edition_id) then
      raise exception 'S% heeft intussen andere foto''s dan bij de correctie.', r.sub_edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.id <> r.sub_edition_id) then
      raise exception 'E% heeft intussen nog een subeditie.', r.edition_id;
    end if;
  end loop;
  -- andere tabellen die naar sub_editions verwijzen (behalve photos, hierboven)
  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public'
      and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I t join herstel_c1 h on h.sub_edition_id = t.%I', fk.tabel, fk.kolom) into n;
    if n > 0 then raise exception 'Tabel % verwijst nog naar een subeditie van C1.', fk.tabel; end if;
  end loop;
end $$;

${LIJN}
-- 3. Herstel
${LIJN}
update public.photos ph
set edition_id = f.edition_id_oud, sub_edition_id = f.sub_oud, is_main = f.main_oud
from herstel_foto f
where ph.id = f.photo_id;

delete from public.sub_editions s using herstel_c1 h where s.id = h.sub_edition_id;

update public.editions e
set is_limited_edition = x.vlag_oud, limited_edition_count = x.oplage_oud
from herstel_editie x
where e.id = x.edition_id;

delete from public.datacorrectie_fs_c1 x using herstel_c1 h where x.edition_id = h.edition_id;
delete from public.datacorrectie_fs_backup_photos b using herstel_param p where b.groep = 'C1-E' || p.edition_id;
delete from public.datacorrectie_fs_backup_editions b using herstel_param p where b.groep = 'E' || p.edition_id and b.rol = 'c1';

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c1-herstel', 'E' || p.edition_id, 101, 'CONTROLE geen subeditie meer, editie limited zoals vroeger', null,
       x.subs || ' / ' || x.vlag, x.subs = 0 and x.vlag
from herstel_param p join herstel_editie he using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where s.edition_id = p.edition_id) as subs,
         (select e.is_limited_edition is not distinct from he.vlag_oud and e.limited_edition_count is not distinct from he.oplage_oud
          from public.editions e where e.id = p.edition_id) as vlag
) x
union all
select now(), 'c1-herstel', 'E' || p.edition_id, 102, 'CONTROLE foto''s terug op de editie', null, x.n::text, x.n = 0
from herstel_param p
cross join lateral (
  select count(*) as n from herstel_foto f join public.photos ph on ph.id = f.photo_id
  where f.edition_id = p.edition_id
    and (ph.edition_id, ph.sub_edition_id, ph.is_main) is distinct from (f.edition_id_oud, f.sub_oud, f.main_oud)
) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten; end if;
end $$;

${KOP}
-- EINDE: laat precies één blok actief.
${KOP}

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, '-') || case when ok then '  ok' else '  FOUT' end,
                    E'\\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c1-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c1-herstel'
--   and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c1-herstel')
-- order by groep, nr;
`;
}

/** Alle bestanden: naam → inhoud. */
export function c1Bestanden(rijen) {
  const { klaar } = leesC1(rijen);
  const delen = porties(klaar);
  const uit = {};
  delen.forEach((d, i) => {
    const nr = String(i + 1).padStart(2, '0');
    uit[`datacorrectie-folio-c1-${nr}.sql`] = c1Sql(d, { portie: nr, totaal: delen.length });
  });
  uit['datacorrectie-folio-c1-herstel.sql'] = c1HerstelSql();
  return uit;
}

function main() {
  const { values: a } = parseArgs({
    options: { csv: { type: 'string', default: CSV }, map: { type: 'string', default: 'docs/design' } },
  });
  const rijen = parseCsv(fs.readFileSync(a.csv, 'utf8'));
  const { klaar, wacht } = leesC1(rijen);
  const bestanden = c1Bestanden(rijen);
  for (const [naam, inhoud] of Object.entries(bestanden)) fs.writeFileSync(path.join(a.map, naam), inhoud);
  console.log(`The Folio Society, ronde C1: ${klaar.length} edities klaar, ${wacht.length} wachten op Eric`
    + `${wacht.length ? ` (${wacht.map((e) => `E${e.edition_id} ${e.zekerheid}`).join(', ')})` : ''}.`);
  console.log(`  geschreven:\n${Object.keys(bestanden).map((n) => `    ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
