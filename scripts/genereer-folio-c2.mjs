// Genereert de scripts van ronde C2 (Folio, de limited edities zonder subeditie met twee soorten exemplaren):
//   docs/design/datacorrectie-folio-c2-01.sql (proef E3084), -02.sql (E3666, één subeditie), -03.sql, ...
//   (porties van hoogstens 10) en docs/design/datacorrectie-folio-c2-herstel.sql.
//   Onderzoek en besluiten: docs/design/folio-ronde-47-66.md ("Voorstel: ronde C2").
//
//   node scripts/genereer-folio-c2.mjs [--csv docs/design/folio-ronde-47-66.csv] [--map docs/design]
//
// Bron: de rijen van het csv met ronde = C2, één rij per nieuwe subeditie. Per editie:
//   - C.1: Numbered (of Limited), sequence_number 1, met de fysieke velden van de editie en alle eigen foto's
//     van de editie (is_main blijft, de regel van patroon A);
//   - C.2: Lettered of Roman Numeral, sequence_number 2, zonder fysieke velden en zonder foto's (zoals het
//     Lettered-script);
//   - nummers: het hele nummer van de editie plus .1 en .2 (1262.0 → 1262.1 en 1262.2; 1245.5 → 1245.5.1 en .2);
//   - uitzondering (Eric, 2026-12-12): E3666 krijgt één subeditie, Limited 1000 met het hele nummer 2036, zoals C1,
//     in een eigen portie;
//   - de editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets aan.
// De oplage van de editie moet nu leeg zijn, of gelijk aan die van C.1, of aan de som.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { parseCsv } from './genereer-patroon-a.mjs';
import { GEKOPIEERD, heelNummer } from './genereer-folio-c1.mjs';

export const CSV = 'docs/design/folio-ronde-47-66.csv';
export const PROEF = 3084; // Liber Bestiarum
/** Edities met één subeditie (het hele nummer), elk in een eigen portie direct na de proef. */
export const ENKEL = [3666];
export const MAX_PER_PORTIE = 10;
export const EERSTE = ['Numbered', 'Limited'];
export const TWEEDE = ['Lettered', 'Roman Numeral'];

const leeg = (v) => v === undefined || v === null || String(v).trim() === '';

/** De edities van ronde C2 uit de csv-rijen, elk met haar subedities (gesorteerd op nummer). */
export function leesC2(rijen) {
  const perEditie = new Map();
  for (const r of rijen.filter((x) => x.ronde === 'C2')) {
    if (!perEditie.has(r.edition_id)) perEditie.set(r.edition_id, []);
    perEditie.get(r.edition_id).push(r);
  }
  const klaar = [], wacht = [];
  for (const groep of perEditie.values()) {
    const r0 = groep[0];
    const e = {
      edition_id: Number(r0.edition_id),
      titel: r0.titel,
      cat: r0.catalogusnummer.trim(),
      jaar: Number(r0.jaar),
      oplage_editie: leeg(r0.oplage_editie) ? null : Number(r0.oplage_editie),
      subs: groep
        .map((r) => ({
          state: r.voorstel_soort,
          name: r.voorstel_naam,
          oplage: leeg(r.voorstel_oplage) ? null : Number(r.voorstel_oplage),
          count_note: leeg(r.voorstel_count_note) ? null : r.voorstel_count_note.trim(),
          label: (r.voorstel_label ?? '').trim(),
          notes: leeg(r.voorstel_notes_sub) ? null : r.voorstel_notes_sub.trim(),
          nr: r.voorstel_catalogusnummer.trim(),
        }))
        .sort((a, b) => a.nr.localeCompare(b.nr, 'en', { numeric: true }))
        .map((s, i) => ({ ...s, seq: i + 1 })),
      zekerheid: [...new Set(groep.map((r) => r.zekerheid))].join('/'),
    };
    controleerEen(e);
    (e.zekerheid === 'zeker' || e.zekerheid === 'waarschijnlijk' ? klaar : wacht).push(e);
  }
  return { klaar, wacht };
}

export function controleerEen(e) {
  const id = `E${e.edition_id}`;
  if (!Number.isInteger(e.edition_id) || e.edition_id <= 0) throw new Error(`Geen edition_id: ${e.edition_id}`);
  if (!Number.isInteger(e.jaar)) throw new Error(`${id}: geen jaar.`);
  const basis = heelNummer(e.cat);
  const enkel = ENKEL.includes(e.edition_id);
  if (enkel) {
    if (e.subs.length !== 1) throw new Error(`${id}: verwacht één subeditie.`);
    if (e.subs[0].nr !== basis) throw new Error(`${id}: nummer ${e.subs[0].nr} moet ${basis} zijn.`);
    if (!EERSTE.includes(e.subs[0].state)) throw new Error(`${id}: soort ${e.subs[0].state}?`);
  } else {
    if (e.subs.length !== 2) throw new Error(`${id}: verwacht twee subedities, gevonden ${e.subs.length}.`);
    if (e.subs[0].nr !== `${basis}.1` || e.subs[1].nr !== `${basis}.2`) {
      throw new Error(`${id}: nummers ${e.subs.map((s) => s.nr).join(', ')} zijn niet ${basis}.1 en ${basis}.2.`);
    }
    if (!EERSTE.includes(e.subs[0].state)) throw new Error(`${id}: C.1 moet Numbered of Limited zijn, niet ${e.subs[0].state}.`);
    if (!TWEEDE.includes(e.subs[1].state)) throw new Error(`${id}: C.2 moet Lettered of Roman Numeral zijn, niet ${e.subs[1].state}.`);
  }
  for (const s of e.subs) {
    if (s.name !== `${s.state} Edition`) throw new Error(`${id}: naam "${s.name}" past niet bij soort ${s.state}.`);
    if (s.oplage === null && s.count_note === null) throw new Error(`${id} ${s.nr}: geen oplage en geen count_note.`);
    if (s.oplage !== null && (!Number.isInteger(s.oplage) || s.oplage <= 0)) throw new Error(`${id} ${s.nr}: oplage ${s.oplage}?`);
    if (leeg(s.label)) throw new Error(`${id} ${s.nr}: geen label.`);
  }
  const som = e.subs.reduce((t, s) => t + (s.oplage ?? 0), 0);
  if (e.oplage_editie !== null && e.oplage_editie !== e.subs[0].oplage && e.oplage_editie !== som) {
    throw new Error(`${id}: oplage van de editie ${e.oplage_editie} is niet die van C.1 (${e.subs[0].oplage}) en niet de som (${som}).`);
  }
}

/** Proef apart, dan elke ENKEL-editie in een eigen portie, dan de rest in porties van hoogstens 10 (even groot). */
export function porties(klaar, proef = PROEF) {
  const p = klaar.find((e) => e.edition_id === proef);
  if (!p) throw new Error(`Proef E${proef} staat niet bij de edities die klaar zijn.`);
  const enkel = ENKEL.map((id) => {
    const e = klaar.find((x) => x.edition_id === id);
    if (!e) throw new Error(`E${id} staat niet bij de edities die klaar zijn.`);
    return e;
  });
  const rest = klaar.filter((e) => e !== p && !enkel.includes(e));
  const uit = [[p], ...enkel.map((e) => [e])];
  const aantal = Math.ceil(rest.length / MAX_PER_PORTIE);
  let i = 0;
  for (let k = 0; k < aantal; k++) {
    const n = Math.ceil((rest.length - i) / (aantal - k));
    uit.push(rest.slice(i, i + n));
    i += n;
  }
  return uit;
}

const q = (s) => (s === null || s === undefined ? 'null' : `'${String(s).replace(/'/g, "''")}'`);
const KOP = '-- =====================================================================================================';
const LIJN = '-- -----------------------------------------------------------------------------------------------------';
const NORM = (x) => `regexp_replace(trim(${x}::text), '\\.0$', '')`;

function controleerLijst(edities) {
  if (!edities.length) throw new Error('Geen edities.');
  if (edities.length > MAX_PER_PORTIE) throw new Error(`Meer dan ${MAX_PER_PORTIE} edities in één script.`);
  const ids = new Set(), nrs = new Set();
  for (const e of edities) {
    controleerEen(e);
    if (ids.has(e.edition_id)) throw new Error(`E${e.edition_id} staat twee keer in de lijst.`);
    ids.add(e.edition_id);
    for (const s of e.subs) {
      if (nrs.has(s.nr)) throw new Error(`Nummer ${s.nr} staat twee keer in de lijst.`);
      nrs.add(s.nr);
    }
  }
}

export function c2Sql(edities, { portie = '01', totaal = 1 } = {}) {
  controleerLijst(edities);
  const kopie = GEKOPIEERD.join(', ');
  const kopieE = GEKOPIEERD.map((f) => (['slipcase', 'dustjacket', 'clamshell'].includes(f)
    ? `case when v.seq = 1 then e.${f} else false end`
    : `case when v.seq = 1 then e.${f} end`)).join(', ');
  const verschil1 = GEKOPIEERD.map((f) => `s.${f} is distinct from e.${f}`).join(' or ');
  const verschil2 = GEKOPIEERD.map((f) => (['slipcase', 'dustjacket', 'clamshell'].includes(f) ? `s.${f} is true` : `s.${f} is not null`)).join(' or ');
  const proef = edities.length === 1 && edities[0].edition_id === PROEF;
  const enkel = edities.length === 1 && ENKEL.includes(edities[0].edition_id);
  const nSubs = edities.reduce((t, e) => t + e.subs.length, 0);
  const wat = proef ? ' (proef)' : enkel ? ` (E${edities[0].edition_id}, één subeditie)` : '';

  return `${KOP}
-- Datacorrectie The Folio Society, ronde C2, portie ${portie} van ${String(totaal).padStart(2, '0')}${wat}: ${edities.length} limited ${edities.length === 1 ? 'editie' : 'edities'} zonder subeditie, ${nSubs} nieuwe subedities.
-- Gegenereerd door scripts/genereer-folio-c2.mjs uit folio-ronde-47-66.csv (ronde = C2). Niet met de hand aanpassen
-- behalve blok 1; pas anders het csv aan en genereer opnieuw. Onderzoek en besluiten: folio-ronde-47-66.md.
--
-- Per editie twee nieuwe limited subedities (E3666: één, met het hele nummer 2036):
--   - C.1 Numbered of Limited, sequence_number 1, met de fysieke velden van de editie (${GEKOPIEERD.join(', ')})
--     en alle eigen foto's van de editie (is_main blijft);
--   - C.2 Lettered of Roman Numeral, sequence_number 2, zonder fysieke velden en zonder foto's.
-- Soort, naam, oplage (of count_note), label en notes uit het csv; jaar en de rest leeg. Nummers: het hele nummer van
-- de editie plus .1 en .2. De editie wordt een container: is_limited_edition false, oplage leeg. Verder verandert er niets.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/${edities[0].edition_id} (${enkel ? 'één limited edition-kaart' : 'twee limited edition-kaarten'} met de foto's op de eerste, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-c2-herstel.sql (één herstelscript voor alle porties).
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - niet limited gemarkeerd is, al een subeditie heeft, of een ander nummer, jaar of andere oplage heeft dan hieronder;
--   - foto's heeft die ook aan een subeditie hangen;
--   - als een nieuw nummer (.1 of .2, of 2036) al gebruikt wordt door een subeditie (waar dan ook) of door een andere
--     editie: de foutmelding zegt welke rij het is;
--   - of als een controle achteraf faalt (de nieuwe subedities, velden, foto's, catalogusnummers, de editie zelf).
${KOP}

begin;

${LIJN}
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
${LIJN}
create temp table c2_param (edition_id int primary key) on commit drop;
insert into c2_param (edition_id) values
${edities.map((e, i) => `  (${e.edition_id})${i < edities.length - 1 ? ',' : ';'}    -- ${e.titel.replace(/\s+/g, ' ').slice(0, 70)}`).join('\n')}

${LIJN}
-- 2. Wat het script verwacht en maakt (niet aanpassen; pas het csv aan en genereer opnieuw)
${LIJN}
create temp table c2_editie (
  edition_id int primary key, cat text not null, jaar int not null, oplage_editie int, n_subs int not null
) on commit drop;
insert into c2_editie values
${edities.map((e) => `  (${e.edition_id}, ${q(e.cat)}, ${e.jaar}, ${e.oplage_editie ?? 'null'}, ${e.subs.length})`).join(',\n')};

create temp table c2_sub (
  edition_id int not null, seq int not null, state text not null, name text not null, oplage int, count_note text,
  nieuw_nr text not null unique, label text not null, notes text,
  primary key (edition_id, seq)
) on commit drop;
insert into c2_sub values
${edities.flatMap((e) => e.subs.map((s) => `  (${e.edition_id}, ${s.seq}, ${q(s.state)}, ${q(s.name)}, ${s.oplage ?? 'null'}, ${q(s.count_note)}, ${q(s.nr)},\n   ${q(s.label)},\n   ${q(s.notes)})`)).join(',\n')};

${LIJN}
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
${LIJN}
create table if not exists public.datacorrectie_fs_c2 (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, seq int not null,
  catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_photos as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_c2 enable row level security;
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
begin
  if not exists (select 1 from c2_param) then raise exception 'Geen edities in blok 1.'; end if;
  if (select count(*) from c2_param) > ${MAX_PER_PORTIE} then raise exception 'Meer dan ${MAX_PER_PORTIE} edities in blok 1: verdeel in porties.'; end if;
  if exists (select 1 from c2_param p where not exists (select 1 from c2_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  if exists (select 1 from c2_editie v where v.n_subs <> (select count(*) from c2_sub s where s.edition_id = v.edition_id)) then
    raise exception 'Blok 2 is niet volledig (aantal subedities per editie).';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct s.state from c2_sub s join c2_param p using (edition_id)
           where (select count(*) from public.limited_states ls where ls.name = s.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db, e.publication_year as jaar_db
           from c2_editie v join c2_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_c2 x where x.edition_id = r.edition_id) then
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
    -- de nieuwe nummers mogen nergens in gebruik zijn (de editie zelf draagt het hele nummer, dat is het patroon)
    select string_agg(x.wat, '; ') into bezet from (
      select v.nieuw_nr || ': subeditie S' || s.id || ' van E' || s.edition_id || ' ' || coalesce(e.title, '?') || ' ("'
             || coalesce(s.impression_label, s.name, '') || '")' as wat
      from c2_sub v join public.sub_editions s on ${NORM('s.catalogue_number')} = ${NORM('v.nieuw_nr')}
      left join public.editions e on e.id = s.edition_id
      where v.edition_id = r.edition_id
      union all
      select v.nieuw_nr || ': editie E' || e.id || ' ' || e.title
      from c2_sub v join public.editions e on ${NORM('e.catalogue_number')} = ${NORM('v.nieuw_nr')}
      where v.edition_id = r.edition_id and e.id <> r.edition_id
    ) x;
    if bezet is not null then
      raise exception 'E%: een nieuw nummer is al in gebruik: %.', r.edition_id, bezet;
    end if;
  end loop;
end $$;

${LIJN}
-- 5. Back-up en stand vooraf
${LIJN}
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'c2', e from public.editions e join c2_param p on p.edition_id = e.id;

insert into public.datacorrectie_fs_backup_photos (backup_at, groep, r)
select now(), 'C2-E' || ph.edition_id, ph from public.photos ph join c2_param p on p.edition_id = ph.edition_id;

create temp table c2_voor on commit drop as
select p.edition_id,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id) as fotos,
  (select count(*) from public.photos ph where ph.edition_id = p.edition_id and ph.is_main) as hoofd
from c2_param p;

create temp table c2_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

${LIJN}
-- 6. De wijziging
${LIJN}
-- 6a. De nieuwe limited subedities (C.1 met de fysieke velden van de editie, C.2 zonder)
create temp table c2_nieuw (edition_id int, seq int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, count_note,
     catalogue_number, impression_label, notes, sequence_number, ${kopie})
  select e.id, true, ls.id, v.name, v.oplage, v.count_note, v.nieuw_nr, v.label, v.notes, v.seq,
         ${kopieE}
  from c2_sub v join c2_param p using (edition_id)
  join public.editions e on e.id = v.edition_id
  join public.limited_states ls on ls.name = v.state
  returning id, edition_id, catalogue_number
)
insert into c2_nieuw (edition_id, seq, sub_edition_id)
select n.edition_id, v.seq, n.id from nieuw n join c2_sub v on v.edition_id = n.edition_id and v.nieuw_nr = n.catalogue_number::text;

insert into public.datacorrectie_fs_c2 (run_at, edition_id, sub_edition_id, seq, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, n.seq, v.nieuw_nr
from c2_nieuw n join c2_sub v on v.edition_id = n.edition_id and v.seq = n.seq;

-- 6b. De eigen foto's van de editie naar C.1; is_main blijft alleen als C.1 er nog geen heeft
update public.photos ph
set sub_edition_id = n.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = n.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from c2_nieuw n
where n.seq = 1
  and ph.edition_id = n.edition_id
  and ph.sub_edition_id is null;

-- 6c. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from c2_param p
where e.id = p.edition_id;

${LIJN}
-- 7. Rapport en controles achteraf
${LIJN}
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c2', 'E' || v.edition_id, 1, 'nieuwe subedities', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || ls.name || ' "' || s.name || '" '
                                   || coalesce(s.limited_edition_count::text, '-') || coalesce(' (' || s.count_note || ')', '')
                                   || ', "' || s.impression_label || '", ' || coalesce(s.binding_type, '-') || ', '
                                   || coalesce(s.size_dimensions, '-') || coalesce(', notes: ' || s.notes, ''), '; ' order by n.seq)
                 from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                 left join public.limited_states ls on ls.id = s.limited_state_id
                 where n.edition_id = v.edition_id), 'geen'),
       true
from c2_editie v join c2_param p using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 2, 'editie (limited / oplage)',
       'true / ' || coalesce(v.oplage_editie::text, 'leeg'),
       (select e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg') from public.editions e where e.id = v.edition_id),
       true
from c2_editie v join c2_param p using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 3, 'foto''s (hoofdfoto''s): editie → C.1',
       f.fotos || ' (' || f.hoofd || ') op de editie',
       (select count(*) || ' (' || count(*) filter (where ph.is_main) || ') op C.1'
        from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq = 1),
       true
from c2_editie v join c2_voor f using (edition_id)
union all
select now(), 'c2', 'E' || v.edition_id, 101, 'CONTROLE subedities van de editie: precies de nieuwe', v.n_subs::text, x.n || ' / ' || x.nieuw,
       x.n = v.n_subs and x.nieuw = v.n_subs
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where s.edition_id = v.edition_id) as n,
         (select count(*) from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
          where n.edition_id = v.edition_id and s.edition_id = v.edition_id) as nieuw
) x
union all
select now(), 'c2', 'E' || v.edition_id, 102, 'CONTROLE soort, naam, oplage, count_note, label, notes, nummer, volgorde; jaar en rest leeg', v.n_subs::text,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = v.n_subs
from c2_editie v join c2_param p using (edition_id)
left join lateral (
  select count(*) as n from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join c2_sub w on w.edition_id = n.edition_id and w.seq = n.seq
  join public.limited_states ls on ls.id = s.limited_state_id
  where n.edition_id = v.edition_id and s.is_limited_edition = true and ls.name = w.state and s.name = w.name
    and s.limited_edition_count is not distinct from w.oplage and s.count_note is not distinct from w.count_note
    and s.impression_label = w.label and s.sequence_number = w.seq and s.catalogue_number::text = w.nieuw_nr
    and s.publication_year is null and s.impression_number is null and s.limitation_number is null and s.isbn is null
    and s.details is null and s.publisher_url is null and s.pages_description is null and s.printer is null
    and s.binder is null and s.notes is not distinct from w.notes
) x on true
union all
select now(), 'c2', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden: C.1 gelijk aan de editie, C.2 leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from c2_editie v join c2_param p using (edition_id)
left join lateral (
  select count(*) as n from c2_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id
    and ((n.seq = 1 and (${verschil1})) or (n.seq > 1 and (${verschil2})))
) x on true
union all
select now(), 'c2', 'E' || v.edition_id, 104, 'CONTROLE alle foto''s op C.1, geen op C.2 of op de editie (C.1 / C.2 / editie / hoofd)', null,
       x.op_c1 || ' / ' || x.op_c2 || ' / ' || x.op_editie || ' / ' || x.hoofd,
       x.op_c1 = f.fotos and x.op_c2 = 0 and x.op_editie = 0 and x.hoofd = f.hoofd
from c2_editie v join c2_voor f using (edition_id)
cross join lateral (
  select (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq = 1) as op_c1,
         (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id where n.edition_id = v.edition_id and n.seq > 1) as op_c2,
         (select count(*) from public.photos ph where ph.edition_id = v.edition_id) as op_editie,
         (select count(*) from c2_nieuw n join public.photos ph on ph.sub_edition_id = n.sub_edition_id
          where n.edition_id = v.edition_id and n.seq = 1 and ph.is_main) as hoofd
) x
union all
select now(), 'c2', 'E' || v.edition_id, 105, 'CONTROLE catalogusnummers: editie ongewijzigd, elk nieuw nummer precies één keer', null,
       x.cat_e || ' / ' || x.nrs,
       x.cat_e = v.cat and x.goed = v.n_subs
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (select trim(e.catalogue_number::text) from public.editions e where e.id = v.edition_id) as cat_e,
         (select string_agg(w.nieuw_nr || '×' || (select count(*) from public.sub_editions s
                                                   where ${NORM('s.catalogue_number')} = ${NORM('w.nieuw_nr')}), ' ' order by w.seq)
          from c2_sub w where w.edition_id = v.edition_id) as nrs,
         (select count(*) from c2_sub w
          where w.edition_id = v.edition_id
            and (select count(*) from public.sub_editions s where ${NORM('s.catalogue_number')} = ${NORM('w.nieuw_nr')}) = 1
            and not exists (select 1 from public.editions e where e.id <> v.edition_id
                            and ${NORM('e.catalogue_number')} = ${NORM('w.nieuw_nr')})) as goed
) x
union all
select now(), 'c2', 'E' || v.edition_id, 106, 'CONTROLE editie: alleen vlag en oplage gewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk and x.vlag
from c2_editie v join c2_param p using (edition_id)
cross join lateral (
  select (to_jsonb(b.r) - 'is_limited_edition' - 'limited_edition_count') = (to_jsonb(e) - 'is_limited_edition' - 'limited_edition_count') as gelijk,
         e.is_limited_edition = false and e.limited_edition_count is null as vlag
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'c2'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c2', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from c2_sub s join c2_param p using (edition_id))
from c2_totaal_voor t
union all
select now(), 'c2', 'ALLE', 901, 'CONTROLE foto''s in de hele database', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from c2_totaal_voor t
union all
select now(), 'c2', 'ALLE', 902, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c2' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c2')
-- order by groep, nr;
`;
}

export function c2HerstelSql() {
  return `${KOP}
-- Herstel van ronde C2 (datacorrectie-folio-c2-*.sql): per editie uit het logboek datacorrectie_fs_c2 gaan de foto's
-- terug naar de editie (edition_id, sub_edition_id en is_main uit de back-up), verdwijnen de nieuwe subedities en
-- krijgt de editie haar vlag en oplage terug. Gegenereerd door scripts/genereer-folio-c2.mjs.
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als een nieuwe subeditie intussen gewijzigd is (editie, nummer, limited),
-- de subedities andere foto's hebben dan die uit de back-up, of als een andere tabel ernaar verwijst; of als de
-- editie intussen weer limited is, een oplage heeft of nog een andere subeditie kreeg. Wat er dan moet gebeuren,
-- beslist Eric eerst.
-- Standaard alle edities uit het logboek; om er één te herstellen: haal de delete-regel in blok 1 uit commentaar.
${KOP}

begin;

${LIJN}
-- 1. Welke edities
${LIJN}
do $$
begin
  if to_regclass('public.datacorrectie_fs_c2') is null then
    raise exception 'Geen logboek datacorrectie_fs_c2: er is niets te herstellen.';
  end if;
end $$;

create temp table herstel_param on commit drop as
select distinct edition_id from public.datacorrectie_fs_c2;
-- delete from herstel_param where edition_id <> ${PROEF};   -- alleen deze editie herstellen

create temp table herstel_c2 on commit drop as
select x.edition_id, x.sub_edition_id, x.seq, x.catalogue_number
from public.datacorrectie_fs_c2 x join herstel_param p using (edition_id);

create temp table herstel_foto on commit drop as
select p.edition_id, (b.r).id as photo_id, (b.r).edition_id as edition_id_oud, (b.r).sub_edition_id as sub_oud,
       (b.r).is_main as main_oud
from herstel_param p join public.datacorrectie_fs_backup_photos b on b.groep = 'C2-E' || p.edition_id;

create temp table herstel_editie on commit drop as
select distinct on (p.edition_id) p.edition_id, (b.r).is_limited_edition as vlag_oud, (b.r).limited_edition_count as oplage_oud
from herstel_param p join public.datacorrectie_fs_backup_editions b on b.groep = 'E' || p.edition_id and b.rol = 'c2'
order by p.edition_id, b.backup_at desc;

${LIJN}
-- 2. Controles vooraf
${LIJN}
do $$
declare
  r record;
  fk record;
  n int;
begin
  if not exists (select 1 from herstel_c2) then raise exception 'Niets te herstellen.'; end if;
  if exists (select edition_id, seq from herstel_c2 group by edition_id, seq having count(*) > 1) then
    raise exception 'Een editie staat meer dan één keer in het logboek.';
  end if;
  if (select count(*) from herstel_editie) <> (select count(*) from herstel_param) then
    raise exception 'Van een editie ontbreekt de back-up.';
  end if;
  for r in select h.*, s.id as s_id, s.edition_id as s_ed, s.is_limited_edition, s.catalogue_number::text as nr
           from herstel_c2 h left join public.sub_editions s on s.id = h.sub_edition_id loop
    if r.s_id is null then raise exception 'S% bestaat niet meer.', r.sub_edition_id; end if;
    if r.s_ed <> r.edition_id or r.is_limited_edition is not true or r.nr is distinct from r.catalogue_number then
      raise exception 'S% is intussen gewijzigd (editie, limited of nummer).', r.sub_edition_id;
    end if;
  end loop;
  for r in select p.edition_id, e.is_limited_edition as e_vlag, e.limited_edition_count as e_oplage
           from herstel_param p join public.editions e on e.id = p.edition_id loop
    if r.e_vlag is distinct from false or r.e_oplage is not null then
      raise exception 'E% is intussen weer limited of heeft een oplage.', r.edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id
               and s.id not in (select h.sub_edition_id from herstel_c2 h where h.edition_id = r.edition_id)) then
      raise exception 'E% heeft intussen nog een subeditie.', r.edition_id;
    end if;
    -- de foto's op de nieuwe subedities zijn precies die uit de back-up
    if exists (select ph.id from public.photos ph join herstel_c2 h on h.sub_edition_id = ph.sub_edition_id
               where h.edition_id = r.edition_id
               except select f.photo_id from herstel_foto f where f.edition_id = r.edition_id)
       or exists (select f.photo_id from herstel_foto f where f.edition_id = r.edition_id
                  except select ph.id from public.photos ph join herstel_c2 h on h.sub_edition_id = ph.sub_edition_id
                  where h.edition_id = r.edition_id) then
      raise exception 'E%: de nieuwe subedities hebben intussen andere foto''s dan bij de correctie.', r.edition_id;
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
    execute format('select count(*) from public.%I t join herstel_c2 h on h.sub_edition_id = t.%I', fk.tabel, fk.kolom) into n;
    if n > 0 then raise exception 'Tabel % verwijst nog naar een subeditie van C2.', fk.tabel; end if;
  end loop;
end $$;

${LIJN}
-- 3. Herstel
${LIJN}
update public.photos ph
set edition_id = f.edition_id_oud, sub_edition_id = f.sub_oud, is_main = f.main_oud
from herstel_foto f
where ph.id = f.photo_id;

delete from public.sub_editions s using herstel_c2 h where s.id = h.sub_edition_id;

update public.editions e
set is_limited_edition = x.vlag_oud, limited_edition_count = x.oplage_oud
from herstel_editie x
where e.id = x.edition_id;

delete from public.datacorrectie_fs_c2 x using herstel_param p where x.edition_id = p.edition_id;
delete from public.datacorrectie_fs_backup_photos b using herstel_param p where b.groep = 'C2-E' || p.edition_id;
delete from public.datacorrectie_fs_backup_editions b using herstel_param p where b.groep = 'E' || p.edition_id and b.rol = 'c2';

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'c2-herstel', 'E' || p.edition_id, 101, 'CONTROLE geen subeditie meer, editie limited zoals vroeger', null,
       x.subs || ' / ' || x.vlag, x.subs = 0 and x.vlag
from herstel_param p join herstel_editie he using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where s.edition_id = p.edition_id) as subs,
         (select e.is_limited_edition is not distinct from he.vlag_oud and e.limited_edition_count is not distinct from he.oplage_oud
          from public.editions e where e.id = p.edition_id) as vlag
) x
union all
select now(), 'c2-herstel', 'E' || p.edition_id, 102, 'CONTROLE foto''s terug op de editie', null, x.n::text, x.n = 0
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2-herstel' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c2-herstel'
--   and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c2-herstel')
-- order by groep, nr;
`;
}

/** Alle bestanden: naam → inhoud. @returns {Record<string, string>} */
export function c2Bestanden(rijen) {
  const { klaar } = leesC2(rijen);
  const delen = porties(klaar);
  /** @type {Record<string, string>} */
  const uit = {};
  delen.forEach((d, i) => {
    const nr = String(i + 1).padStart(2, '0');
    uit[`datacorrectie-folio-c2-${nr}.sql`] = c2Sql(d, { portie: nr, totaal: delen.length });
  });
  uit['datacorrectie-folio-c2-herstel.sql'] = c2HerstelSql();
  return uit;
}

function main() {
  const { values: a } = parseArgs({
    options: { csv: { type: 'string', default: CSV }, map: { type: 'string', default: 'docs/design' } },
  });
  const rijen = parseCsv(fs.readFileSync(a.csv, 'utf8'));
  const { klaar, wacht } = leesC2(rijen);
  const bestanden = c2Bestanden(rijen);
  for (const [naam, inhoud] of Object.entries(bestanden)) fs.writeFileSync(path.join(a.map, naam), inhoud);
  console.log(`The Folio Society, ronde C2: ${klaar.length} edities klaar (${klaar.reduce((t, e) => t + e.subs.length, 0)} subedities), `
    + `${wacht.length} wachten op Eric${wacht.length ? ` (${wacht.map((e) => `E${e.edition_id} ${e.zekerheid}`).join(', ')})` : ''}.`);
  console.log(`  geschreven:\n${Object.keys(bestanden).map((n) => `    ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
