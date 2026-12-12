// Genereert de tweede opschoning van werkopmerkingen (Folio):
//   docs/design/notes-opruimen-2-01.sql, -02.sql, ... (porties van hoogstens 10 velden) en
//   docs/design/notes-opruimen-2-herstel.sql. Voorstel en besluiten: notes-opruimen-2-voorstel.csv en
//   folio-ronde-47-66.md ("Werkopmerkingen: tweede opschoning").
//
//   node scripts/genereer-notes-opruimen-2.mjs --lees-database   (momentopname van de huidige teksten, alleen lezen)
//   node scripts/genereer-notes-opruimen-2.mjs                   (scripts schrijven uit csv + momentopname)
//
// Bron van de nieuwe tekst: de kolom voorgestelde_tekst van de rijen met actie "aanpassen". Rijen met hetzelfde veld
// (E874) worden één wijziging. Git bewaart het csv met LF; de regeleinden komen daarom uit de momentopname
// (docs/design/notes-opruimen-2-stand.json, JSON-escapes, dus veilig in git): heeft de database CRLF, dan krijgt de
// nieuwe tekst ook CRLF (E1176). In het SQL staat geen enkel regeleinde letterlijk in een tekst: ze staan er als
// chr(13) || chr(10), zodat plakken in de SQL-editor niets verandert (de les van notes-opruimen-regeleinden.sql).
//
// Controles van de generator, per veld:
//   - de huidige tekst in het csv is (op regeleinden na) gelijk aan die in de momentopname;
//   - de stukken in de kolom weg komen elk precies één keer voor; wie ze schrapt (en de vervanging bij E383 doet),
//     krijgt de voorgestelde tekst, op hoofdletters na (E1668: "No individual …").
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { parseCsv } from './genereer-patroon-a.mjs';

export const CSV = 'docs/design/notes-opruimen-2-voorstel.csv';
export const STAND = 'docs/design/notes-opruimen-2-stand.json';
export const MAX_PER_PORTIE = 10;
export const VELDEN = {
  editions: ['notes', 'size_dimensions', 'binding_type'],
  sub_editions: ['impression_label', 'size_dimensions', 'binding_type'],
};
const SCHEIDING = ' ‖ ';
const PIJL = ' → ';

const lf = (s) => String(s ?? '').replace(/\r\n/g, '\n');
export const md5 = (s) => crypto.createHash('md5').update(s, 'utf8').digest('hex');

/** Regeleinden van de nieuwe tekst gelijk aan die van de database: CRLF als de database CRLF heeft. */
export function regeleindenAlsDatabase(nieuw, oud) {
  const n = lf(nieuw);
  if (!oud.includes('\r')) return n;
  if (/\r(?!\n)/.test(oud) || /(^|[^\r])\n/.test(oud)) throw new Error('Gemengde regeleinden in de database: eerst bekijken.');
  return n.replace(/\n/g, '\r\n');
}

/** Een tekst als SQL-uitdrukking zonder letterlijke regeleinden: $nt$…$nt$ || chr(13) || chr(10) || $nt$…$nt$. */
export function sqlTekst(s) {
  if (s.includes('$nt$')) throw new Error('Tekst bevat $nt$.');
  const delen = s.split(/(\r\n|\n|\r)/);
  const uit = [];
  for (const d of delen) {
    if (d === '\r\n') uit.push('chr(13) || chr(10)');
    else if (d === '\n') uit.push('chr(10)');
    else if (d === '\r') uit.push('chr(13)');
    else if (d !== '') uit.push(`$nt$${d}$nt$`);
  }
  return uit.length ? uit.join(' || ') : "''";
}

/** Past de stukken uit de kolom weg toe op de tekst uit de database (schrappen, of "a → b" vervangen). */
export function pasWegToe(tekst, weg) {
  let t = tekst;
  for (const stuk of weg) {
    const [a, b = ''] = stuk.includes(PIJL) ? stuk.split(PIJL) : [stuk, ''];
    const n = t.split(a).length - 1;
    if (n !== 1) throw new Error(`"${a.slice(0, 60)}" komt ${n} keer voor.`);
    t = t.replace(a, () => b);
  }
  return t;
}

/** De wijzigingen: één per veld, uit de csv-rijen en de momentopname. */
export function leesWijzigingen(rijen, stand) {
  const perVeld = new Map();
  for (const r of rijen.filter((x) => x.actie === 'aanpassen')) {
    const sleutel = `${r.tabel}|${r.id}|${r.veld}`;
    if (!VELDEN[r.tabel]?.includes(r.veld)) throw new Error(`${sleutel}: veld niet toegestaan.`);
    if (!perVeld.has(sleutel)) perVeld.set(sleutel, []);
    perVeld.get(sleutel).push(r);
  }
  const uit = [];
  for (const [sleutel, groep] of perVeld) {
    const [tabel, id, veld] = sleutel.split('|');
    const s = stand.find((x) => x.tabel === tabel && String(x.id) === id && x.veld === veld);
    if (!s || typeof s.tekst !== 'string') throw new Error(`${sleutel}: niet in de momentopname.`);
    const voorstel = new Set(groep.map((r) => lf(r.voorgestelde_tekst)));
    if (voorstel.size !== 1) throw new Error(`${sleutel}: rijen met hetzelfde veld hebben een andere voorgestelde tekst.`);
    for (const r of groep) {
      if (lf(r.huidige_tekst) !== lf(s.tekst)) throw new Error(`${sleutel}: huidige tekst in het csv wijkt af van de database.`);
    }
    const weg = groep.flatMap((r) => r.weg.split(SCHEIDING)).filter(Boolean);
    const afgeleid = pasWegToe(s.tekst, weg);
    const nieuw = regeleindenAlsDatabase([...voorstel][0], s.tekst);
    if (afgeleid.toLowerCase() !== nieuw.toLowerCase()) {
      throw new Error(`${sleutel}: de voorgestelde tekst is niet de huidige tekst min de stukken in de kolom weg.`);
    }
    if (nieuw === s.tekst) throw new Error(`${sleutel}: er verandert niets.`);
    uit.push({ tabel, id: Number(id), veld, oud_md5: md5(s.tekst), oud: s.tekst, nieuw, titel: groep[0].titel });
  }
  return uit;
}

/** Zo weinig mogelijk porties van hoogstens MAX_PER_PORTIE, even groot, in csv-volgorde. */
export function porties(w) {
  const aantal = Math.ceil(w.length / MAX_PER_PORTIE);
  const uit = [];
  let i = 0;
  for (let k = 0; k < aantal; k++) {
    const n = Math.ceil((w.length - i) / (aantal - k));
    uit.push(w.slice(i, i + n));
    i += n;
  }
  return uit;
}

const KOP = '-- =====================================================================================================';
const LIJN = '-- -----------------------------------------------------------------------------------------------------';
const combinaties = (w) => [...new Set(w.map((x) => `${x.tabel}.${x.veld}`))].sort().map((c) => c.split('.'));
const huidigCase = (w, alias) => `case\n${combinaties(w).map(([t, v]) =>
  `         when ${alias}.tabel = '${t}' and ${alias}.veld = '${v}' then (select x.${v} from public.${t} x where x.id = ${alias}.id)`).join('\n')}\n       end`;

export function portieSql(w, { portie, totaal }) {
  if (!w.length || w.length > MAX_PER_PORTIE) throw new Error('Portie leeg of te groot.');
  const sleutels = new Set(w.map((x) => `${x.tabel}|${x.id}|${x.veld}`));
  if (sleutels.size !== w.length) throw new Error('Een veld staat twee keer in de portie.');
  return `${KOP}
-- Notes opruimen, tweede ronde (Folio): werkopmerkingen weg uit notes, labels en fysieke velden.
-- Portie ${portie} van ${String(totaal).padStart(2, '0')}: ${w.length} velden. Gegenereerd door scripts/genereer-notes-opruimen-2.mjs uit
-- notes-opruimen-2-voorstel.csv (actie "aanpassen") en de momentopname notes-opruimen-2-stand.json.
-- Niet met de hand aanpassen; pas het csv aan en genereer opnieuw.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
--   Terugzetten: notes-opruimen-2-herstel.sql (alle porties, of één).
--
-- Regeleinden: in dit script staat geen regeleinde letterlijk in een tekst; ze staan er als chr(13) || chr(10)
-- (CRLF, zoals in de database bij E1176). Plakken in de editor verandert dus niets aan de teksten.
--
-- Het script stopt (alles teruggedraaid) als:
--   - deze portie al gedraaid is (staat in public.notes_opruimen_2_backup);
--   - een rij niet bestaat of de huidige tekst niet meer exact die van de momentopname is (md5);
--   - na de update een tekst niet exact de nieuwe tekst is, of de back-up niet ${w.length} rijen heeft.
-- Back-up: public.notes_opruimen_2_backup (oude en nieuwe tekst per veld, met de portie; RLS aan, geen policies).
${KOP}

begin;

${LIJN}
-- 1. De velden van deze portie
${LIJN}
create temp table no2_rijen (
  nr int primary key,
  tabel text not null check (tabel in ('editions', 'sub_editions')),
  id int not null,
  veld text not null,
  oud_md5 text not null,
  nieuw text not null,
  unique (tabel, id, veld)
) on commit drop;

insert into no2_rijen (nr, tabel, id, veld, oud_md5, nieuw) values
${w.map((x, i) => `  (${i + 1}, '${x.tabel}', ${x.id}, '${x.veld}', '${x.oud_md5}',   -- ${x.titel.replace(/\s+/g, ' ').slice(0, 60)}\n   ${sqlTekst(x.nieuw)})`).join(',\n')};

${LIJN}
-- 2. Huidige tekst per veld
${LIJN}
create temp view no2_huidig as
select r.nr, r.tabel, r.id, r.veld,
       ${huidigCase(w, 'r')} as tekst
from no2_rijen r;

${LIJN}
-- 3. Back-uptabel (blijft bestaan na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
${LIJN}
create table if not exists public.notes_opruimen_2_backup (
  run_at timestamptz not null,
  portie text not null,
  tabel text not null,
  id int not null,
  veld text not null,
  oude_tekst text,
  nieuwe_tekst text not null
);
alter table public.notes_opruimen_2_backup enable row level security;

${LIJN}
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
${LIJN}
do $$
declare fouten text;
begin
  if exists (select 1 from public.notes_opruimen_2_backup where portie = '${portie}') then
    raise exception 'Portie ${portie} is al gedraaid (staat in notes_opruimen_2_backup). Eerst herstellen.';
  end if;
  if (select count(*) from no2_rijen) <> ${w.length} then
    raise exception 'Verwacht ${w.length} rijen in blok 1.';
  end if;
  if exists (select 1 from public.notes_opruimen_2_backup b join no2_rijen r using (tabel, id, veld)) then
    raise exception 'Een veld van deze portie staat al in de back-up van een andere portie.';
  end if;
  select string_agg(h.tabel || ' ' || h.id || ' ' || h.veld ||
                    case when h.tekst is null then ': rij of tekst bestaat niet' else ': tekst is intussen gewijzigd' end,
                    E'\\n' order by h.nr)
  into fouten
  from no2_huidig h join no2_rijen r using (nr)
  where h.tekst is null or md5(h.tekst) <> r.oud_md5;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd. Deze velden kloppen niet meer met de momentopname:\\n%', fouten;
  end if;
end $$;

insert into public.notes_opruimen_2_backup (run_at, portie, tabel, id, veld, oude_tekst, nieuwe_tekst)
select now(), '${portie}', h.tabel, h.id, h.veld, h.tekst, r.nieuw
from no2_huidig h join no2_rijen r using (nr);

${LIJN}
-- 5. De wijzigingen
${LIJN}
${combinaties(w).map(([t, v]) => `update public.${t} x set ${v} = r.nieuw
from no2_rijen r where r.tabel = '${t}' and r.veld = '${v}' and x.id = r.id;`).join('\n\n')}

${LIJN}
-- 6. Controles achteraf
${LIJN}
do $$
declare fouten text;
begin
  select string_agg(h.tabel || ' ' || h.id || ' ' || h.veld, ', ' order by h.nr)
  into fouten
  from no2_huidig h join no2_rijen r using (nr)
  where h.tekst is distinct from r.nieuw;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid. Tekst niet zoals verwacht bij:\\n%', fouten;
  end if;
  if (select count(*) from public.notes_opruimen_2_backup where run_at = now() and portie = '${portie}') <> ${w.length} then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: back-up bevat niet ${w.length} rijen.';
  end if;
end $$;

drop view no2_huidig;   -- hangt af van de tijdelijke tabel; weg vóór commit

${KOP}
-- EINDE: laat precies één blok actief.
${KOP}

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(tabel || ' ' || id || ' ' || veld || ': ' || (length(coalesce(oude_tekst, '')) - length(nieuwe_tekst)) || ' tekens weg',
                    E'\\n' order by tabel, id, veld)
  into rapport
  from public.notes_opruimen_2_backup where run_at = now() and portie = '${portie}';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou wijzigen (portie ${portie}):\\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select portie, tabel, id, veld, length(coalesce(oude_tekst, '')) - length(nieuwe_tekst) as tekens_weg
-- from public.notes_opruimen_2_backup where portie = '${portie}' order by tabel, id, veld;
`;
}

export function herstelSql(alle) {
  return `${KOP}
-- Herstel van notes-opruimen-2-*.sql: zet de oude teksten terug uit public.notes_opruimen_2_backup en haalt de
-- teruggezette porties uit de back-up (dan kan een portie opnieuw gedraaid worden). Gegenereerd door
-- scripts/genereer-notes-opruimen-2.mjs.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
--
-- Standaard alle gedraaide porties. Eén portie: haal de delete-regel in blok 1 uit commentaar.
-- Het script stopt (alles teruggedraaid) als een tekst sinds de opruiming opnieuw gewijzigd is
-- (huidige tekst ≠ nieuwe_tekst in de back-up): dan niets overschrijven, eerst bekijken.
${KOP}

begin;

-- 0. Is er al een portie gecommit? (de back-uptabel ontstaat pas bij een droogloop of commit, en is na een droogloop leeg)
do $$
begin
  if to_regclass('public.notes_opruimen_2_backup') is null
     or not exists (select 1 from public.notes_opruimen_2_backup) then
    raise exception 'Niets te herstellen: er is nog geen portie van notes-opruimen-2 gecommit.';
  end if;
end $$;

-- 1. Welke porties
create temp table nh2_portie on commit drop as
select distinct portie from public.notes_opruimen_2_backup;
-- delete from nh2_portie where portie <> '01';   -- alleen deze portie herstellen

create temp view nh2_rijen as
select b.portie, b.tabel, b.id, b.veld, b.oude_tekst, b.nieuwe_tekst,
       ${huidigCase(alle, 'b')} as huidig
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie);

-- 2. Controles vooraf
do $$
declare fouten text;
begin
  if not exists (select 1 from nh2_rijen) then raise exception 'Geen rijen voor de gekozen porties.'; end if;
  if exists (select tabel, id, veld from nh2_rijen group by tabel, id, veld having count(*) > 1) then
    raise exception 'Een veld staat meer dan één keer in de back-up: eerst bekijken.';
  end if;
  select string_agg(portie || ' ' || tabel || ' ' || id || ' ' || veld, E'\\n' order by portie, tabel, id, veld)
  into fouten from nh2_rijen where huidig is distinct from nieuwe_tekst;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd. Deze teksten zijn sinds de opruiming opnieuw gewijzigd:\\n%', fouten;
  end if;
end $$;

create temp table nh2_aantal on commit drop as select count(*) as n from nh2_rijen;

-- 3. Terugzetten
${combinaties(alle).map(([t, v]) => `update public.${t} x set ${v} = b.oude_tekst
from public.notes_opruimen_2_backup b
where b.portie in (select portie from nh2_portie) and b.tabel = '${t}' and b.veld = '${v}' and x.id = b.id;`).join('\n\n')}

-- 4. Controle achteraf
do $$
declare fouten text;
begin
  select string_agg(portie || ' ' || tabel || ' ' || id || ' ' || veld, ', ')
  into fouten from nh2_rijen where huidig is distinct from oude_tekst;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten;
  end if;
end $$;

drop view nh2_rijen;
delete from public.notes_opruimen_2_backup where portie in (select portie from nh2_portie);

${KOP}
-- EINDE: laat precies één blok actief.
${KOP}

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(portie, ', ' order by portie) || ': ' || (select n from nh2_aantal) || ' velden teruggezet'
  into rapport from nh2_portie;
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Zou terugzetten: %', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regel uit commentaar.
-- commit;
`;
}

/** Alle bestanden: naam → inhoud. @returns {Record<string, string>} */
export function bestanden(rijen, stand) {
  const w = leesWijzigingen(rijen, stand);
  const delen = porties(w);
  /** @type {Record<string, string>} */
  const uit = {};
  delen.forEach((d, i) => {
    const nr = String(i + 1).padStart(2, '0');
    uit[`notes-opruimen-2-${nr}.sql`] = portieSql(d, { portie: nr, totaal: delen.length });
  });
  uit['notes-opruimen-2-herstel.sql'] = herstelSql(w);
  return uit;
}

async function leesDatabase(rijen) {
  const env = fs.readFileSync('.env.local', 'utf8');
  for (const l of env.split(/\r?\n/)) {
    const m = l.match(/^\s*([A-Z0-9_]+)=(.*)$/i);
    if (m) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
  const { createClient } = await import('@supabase/supabase-js');
  const sb = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY);
  const stand = [];
  const sleutels = [...new Set(rijen.map((r) => `${r.tabel}|${r.id}|${r.veld}`))];
  for (const s of sleutels) {
    const [tabel, id, veld] = s.split('|');
    const { data, error } = await sb.from(tabel).select(`id, ${veld}`).eq('id', Number(id)).single();
    if (error) throw new Error(`${s}: ${error.message}`);
    stand.push({ tabel, id: Number(id), veld, tekst: data[veld] });
  }
  return { gelezen_op: new Date().toISOString(), velden: stand };
}

async function main() {
  const { values: a } = parseArgs({
    options: { 'lees-database': { type: 'boolean', default: false }, map: { type: 'string', default: 'docs/design' } },
  });
  const rijen = parseCsv(fs.readFileSync(CSV, 'utf8'));
  if (a['lees-database']) {
    const stand = await leesDatabase(rijen);
    fs.writeFileSync(STAND, JSON.stringify(stand, null, 1) + '\n');
    console.log(`Momentopname: ${stand.velden.length} velden → ${STAND}`);
    return;
  }
  const stand = JSON.parse(fs.readFileSync(STAND, 'utf8')).velden;
  const uit = bestanden(rijen, stand);
  for (const [naam, inhoud] of Object.entries(uit)) fs.writeFileSync(path.join(a.map, naam), inhoud);
  console.log(`Notes opruimen 2: ${leesWijzigingen(rijen, stand).length} velden, geschreven:\n${Object.keys(uit).map((n) => `  ${path.join(a.map, n)}`).join('\n')}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => { console.error(e.message); process.exit(1); });
}
