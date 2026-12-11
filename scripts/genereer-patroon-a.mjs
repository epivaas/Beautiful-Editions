// Genereert het correctiescript (Patroon A) en het herstelscript voor één uitgever uit
// docs/design/datacorrectie-edities-voorstel.csv (voorstel-datacorrectie-edities.md §4, §5, §6).
//
// Gebruik:
//   node scripts/genereer-patroon-a.mjs --uitgever "Amaranthine Books" --prefix am --bestand amaranthine
//        [--groepen AM-006,AM-007 | --edities 704,705] [--csv pad] [--map docs/design]
//        [--uitzondering 617,604] [--porties 10 [--vanaf SU-063 --eerste 8]] [--ronde A]
//
//   --uitgever     naam zoals in de kolom "uitgever" van het csv en in public.publishers
//   --prefix       voorvoegsel van de back-uptabellen (datacorrectie_<prefix>_*) en de tijdelijke tabellen
//   --bestand      schrijft <map>/datacorrectie-<bestand>.sql en <map>/datacorrectie-<bestand>-herstel.sql
//   --groepen / --edities
//                  wat in blok 1 komt (de portie van deze run); standaard de groepen met proef = ja.
//                  Het script bevat altijd alle groepen van de uitgever in blok 2, dus voor een volgende
//                  portie volstaat het blok 1 aan te passen of opnieuw te genereren.
//   --uitzondering edition-id's waar een afwijkende of ontbrekende oplage is toegestaan, bovenop wat uit het
//                  csv volgt (zie oplageUitzonderingen hieronder).
//   --porties N    schrijft per portie van N groepen (hoogstens 12) een eigen script met alleen de gegevens van
//                  die groepen: <map>/datacorrectie-<bestand>-01.sql, -02.sql, ... De groepen met proef = ja zijn
//                  portie 01. Groepen die niet klaar zijn (onvolledige rij, oplage zonder besluit) blijven eruit
//                  tot Eric beslist. Eén herstelscript voor alle porties. Niet samen met --groepen/--edities.
//   --vanaf G      met --porties: alleen groep G en de groepen daarna (in csv-volgorde), bv. als de eerdere
//                  porties al gedraaid hebben; de proef krijgt dan geen eigen portie.
//   --eerste K     met --porties: nummer van de eerste portie (standaard 1), zodat de nieuwe bestanden
//                  aansluiten op de porties die al gedraaid hebben.
//   --ronde R      alleen de rijen met ronde = R (bv. "A" bij de Folio Society, waar ook rijen van patroon B staan).
//
// Kolom fotodoel (op de containerrij): subeditie waar de eigen foto's van de editie naartoe gaan; hetzelfde als
// de regels "foto N: edition_id E → leeg, sub_edition_id leeg → S" in "wijzigt".
// Oplage (§5): is de oplage op de editie al leeg, dan gaat er niets verloren. Een afwijking zonder notes mag als
// "wijzigt" ze uitdrukkelijk goedkeurt: "limited_edition_count: 1480 → leeg (akkoord: reden)".
//
// Er wordt niets in de database gedaan: het script schrijft alleen .sql-bestanden.

import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';

// Grens van de SQL-editor van Supabase (time-out na ongeveer een minuut). Een portie van 10 duurde in
// de praktijk een paar seconden; 12 is ruim veilig. Een time-out draait alles terug.
const MAX_GROEPEN_PER_RUN = 12;

// ------------------------------------------------------------------------------------------------
// csv
// ------------------------------------------------------------------------------------------------
export function parseCsv(text) {
  if (text.charCodeAt(0) === 0xfeff) text = text.slice(1);
  const rows = [];
  let row = [];
  let f = '';
  let q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '"') {
        if (text[i + 1] === '"') { f += '"'; i++; } else q = false;
      } else f += c;
    } else if (c === '"' && f === '') q = true;
    else if (c === ';') { row.push(f); f = ''; }
    else if (c === '\n' || (c === '\r' && text[i + 1] === '\n')) {
      if (c === '\r') i++;
      row.push(f); rows.push(row); row = []; f = '';
    } else f += c;
  }
  if (f !== '' || row.length) { row.push(f); rows.push(row); }
  const [kop, ...rest] = rows;
  return rest.filter((r) => r.length > 1).map((r) => Object.fromEntries(kop.map((k, i) => [k, r[i] ?? ''])));
}

const leeg = (v) => v === undefined || v === null || String(v).trim() === '';
const int = (v) => (leeg(v) ? null : Number.parseInt(v, 10));

// ------------------------------------------------------------------------------------------------
// Het voorstel van één uitgever uit het csv
// ------------------------------------------------------------------------------------------------
/**
 * @param {Record<string, string>[]} rijen
 * @param {string} uitgever
 * @param {number[]} [extraUitzonderingen]
 * @param {string | null} [ronde] alleen rijen met deze waarde in de kolom ronde (null: alle rijen van de uitgever)
 */
export function leesVoorstel(rijen, uitgever, extraUitzonderingen = [], ronde = null) {
  const eigen = rijen.filter((r) => r.uitgever === uitgever && (ronde === null || r.ronde === ronde));
  if (!eigen.length) throw new Error(`Geen rijen voor uitgever "${uitgever}"${ronde === null ? '' : ` met ronde = ${ronde}`} in het csv.`);
  const dubbel = [];
  const waarschuwingen = [];
  const groepen = new Map();

  for (const r of eigen) {
    if (!groepen.has(r.groep_id)) groepen.set(r.groep_id, { groep: r.groep_id, container: null, subs: [] });
    const g = groepen.get(r.groep_id);
    if (leeg(r.sub_edition_id)) {
      if (g.container) dubbel.push(`${r.groep_id}: twee rijen zonder sub_edition_id.`);
      g.container = {
        edition_id: int(r.edition_id), oplage: int(r.oplage), wijzigt: r.wijzigt, zekerheid: r.zekerheid, proef: r.proef,
        fotodoel: int(r.fotodoel),
      };
    } else {
      g.subs.push({
        edition_id: int(r.edition_id), sub_edition_id: int(r.sub_edition_id), oplage: int(r.oplage),
        rol: r.voorgestelde_rol, state: r.voorgestelde_limited_state, name: r.voorgestelde_naam,
        count_note: leeg(r.count_note) ? null : r.count_note, zekerheid: r.zekerheid, proef: r.proef,
      });
    }
  }

  const notes = [];
  const fotoDoel = [];
  const akkoord = [];
  const uitzondering = new Set(extraUitzonderingen);
  for (const g of groepen.values()) {
    const c = g.container;
    const fouten = (g.fouten = []);
    if (!c) { fouten.push(`${g.groep}: geen containerrij.`); continue; }
    if (!g.subs.length) fouten.push(`${g.groep}: geen subedities.`);
    for (const s of g.subs) {
      if (s.edition_id !== c.edition_id) fouten.push(`${g.groep}: S${s.sub_edition_id} hoort bij editie ${s.edition_id}, niet ${c.edition_id} (Patroon B?).`);
      if (s.rol !== 'limited edition') fouten.push(`${g.groep}: S${s.sub_edition_id} heeft rol "${s.rol}"; Patroon A verwacht "limited edition".`);
      if (leeg(s.state)) fouten.push(`${g.groep}: S${s.sub_edition_id} heeft geen voorgestelde_limited_state.`);
      if (leeg(s.name)) fouten.push(`${g.groep}: S${s.sub_edition_id} heeft geen voorgestelde_naam.`);
      if (s.zekerheid && s.zekerheid !== 'zeker') waarschuwingen.push(`${g.groep}: S${s.sub_edition_id} heeft zekerheid "${s.zekerheid}".`);
    }

    // notes: + "..." in de kolom wijzigt van de container (zoals CK-001)
    const m = /notes: \+ "((?:[^"]|"")*)"/.exec(c.wijzigt || '');
    if (m) notes.push({ edition_id: c.edition_id, tekst: m[1].replace(/""/g, '"') });

    // foto NNN: edition_id E → leeg, sub_edition_id leeg → S
    const doelen = new Set();
    for (const f of (c.wijzigt || '').matchAll(/foto \d+: edition_id \d+ → leeg, sub_edition_id leeg → (\d+)/g)) doelen.add(int(f[1]));
    if (c.fotodoel !== null) doelen.add(c.fotodoel);
    if (doelen.size > 1) fouten.push(`${g.groep}: foto's naar meer dan één subeditie; het script ondersteunt één doel per editie.`);
    for (const d of doelen) {
      if (!g.subs.some((s) => s.sub_edition_id === d)) fouten.push(`${g.groep}: fotodoel S${d} hoort niet bij deze groep.`);
      fotoDoel.push({ edition_id: c.edition_id, sub_edition_id: d });
    }

    // Oplage (§5): een afwijkend of onvolledig totaal is alleen toegestaan als Eric bepaald heeft hoe het
    // bewaard blijft: elke subeditie zonder oplage heeft een count_note, en wijkt het totaal af van de som,
    // dan komt het in notes van de editie.
    // Is de oplage op de editie al leeg, dan gaat er niets verloren. Een afwijking mag zonder notes als "wijzigt"
    // ze uitdrukkelijk goedkeurt: "limited_edition_count: 1480 → leeg (akkoord: …)".
    const som = g.subs.reduce((a, s) => a + (s.oplage ?? 0), 0);
    const zonder = g.subs.filter((s) => s.oplage === null);
    const ok = /limited_edition_count: \d+ → leeg \(akkoord: /.test(c.wijzigt || '');
    if (ok) akkoord.push(c.edition_id);
    const afwijkend = c.oplage !== null && c.oplage !== som;
    if (c.oplage === null) {
      if (zonder.length) uitzondering.add(c.edition_id);
    } else if (zonder.length || afwijkend) {
      const toegestaan = zonder.every((s) => s.count_note) && (!afwijkend || m || ok);
      if (toegestaan || uitzondering.has(c.edition_id)) uitzondering.add(c.edition_id);
      else {
        g.oplageProbleem = true;
        waarschuwingen.push(`${g.groep}: oplage ${c.oplage} ≠ som ${som} van de subedities of een subeditie zonder oplage en zonder besluit; het SQL-script stopt voor deze groep.`);
      }
    }
  }

  for (const d of dubbel) groepen.get(d.split(':')[0]).fouten.push(d);
  const sorteer = (a, b) => a.groep.localeCompare(b.groep, 'en', { numeric: true });
  const alle = [...groepen.values()].sort(sorteer);
  const ok = alle.filter((g) => !g.fouten.length);
  const uit = new Set(alle.filter((g) => g.fouten.length && g.container).map((g) => g.container.edition_id));
  return {
    groepen: ok,
    afgewezen: alle.filter((g) => g.fouten.length),
    notes: notes.filter((n) => !uit.has(n.edition_id)),
    fotoDoel: fotoDoel.filter((d) => !uit.has(d.edition_id)),
    uitzondering: [...uitzondering].filter((id) => !uit.has(id)).sort((a, b) => a - b),
    akkoord: akkoord.filter((id) => !uit.has(id)).sort((a, b) => a - b),
    waarschuwingen,
  };
}

// ------------------------------------------------------------------------------------------------
// SQL
// ------------------------------------------------------------------------------------------------
const lit = (v) => (v === null || v === undefined ? 'null' : `'${String(v).replace(/'/g, "''")}'`);
const lijst = (xs, f) => xs.map((x) => '  ' + f(x)).join(',\n');
// Verdeel items over regels van hoogstens `breedte` tekens, gescheiden door ", ".
const omloop = (items, breedte) => {
  const regels = [];
  let r = '';
  for (const it of items) {
    if (r && r.length + 2 + it.length > breedte) { regels.push(r + ','); r = it; } else r = r ? `${r}, ${it}` : it;
  }
  if (r) regels.push(r);
  return regels;
};

function standQuery(p) {
  // De stand per groep. Set-based: geen subquery per groep en geen "or" op photos; de verzamelingen
  // {p}_g, {p}_s en {p}_ph zijn eenmaal berekend vóór de wijziging.
  return `with ed as (
  select g.groep, e.* from ${p}_g g join public.editions e on e.id = g.edition_id
), sub as (
  select x.groep, s.*, ls.name as state_name
  from ${p}_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.*
  from ${p}_ph x join public.photos ph on ph.id = x.photo_id
)
select groep, 1 as nr, 'editie ' || id || ': is_limited_edition' as onderdeel, is_limited_edition::text as waarde from ed
union all
select groep, 2, 'editie ' || id || ': limited_edition_count', coalesce(limited_edition_count::text, 'leeg') from ed
union all
select groep, 3, 'editie ' || id || ': notes (laatste 110 tekens)', coalesce(right(notes, 110), 'leeg') from ed
union all
select g.groep, 4, 'aantal limited subedities', (select count(*) from sub where sub.groep = g.groep and sub.is_limited_edition)::text
from ${p}_g g
union all
select groep, (10 + row_number() over (partition by groep order by sequence_number, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ')',
       concat_ws('; ',
         'limited ' || is_limited_edition,
         'state ' || coalesce(state_name, 'leeg'),
         'name ' || coalesce(name, 'leeg'),
         'count_note ' || coalesce(count_note, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from ${p}_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep
union all
select g.groep, 60, 'catalogusnummers', c.tekst
from ${p}_g g
left join (
  select groep, string_agg(nr, ', ' order by nr) as tekst
  from (select groep, catalogue_number::text as nr from ed
        union all
        select groep, catalogue_number::text from sub) z
  group by groep
) c on c.groep = g.groep`;
}

export function correctieSql(v, o) {
  const p = o.prefix;
  const k = `${p}_edition_id`;
  const t = (n) => `public.datacorrectie_${p}_${n}`;
  const byEd = new Map(v.groepen.map((g) => [g.container.edition_id, g]));
  const gekozen = o.edities.map((id) => byEd.get(id));
  const alle = v.groepen.map((g) => `${g.groep} ${g.container.edition_id}`);
  const portie = o.portie
    ? `--   Dit is portie ${o.portie.nr} van ${o.portie.totaal} (${gekozen.length} groepen${o.portie.proef ? ', de proef' : ''}). Blok 1 en blok 2 bevatten alleen
--   deze groepen; ${o.portie.nr < o.portie.totaal ? `de volgende portie is datacorrectie-${o.bestand}-${String(o.portie.nr + 1).padStart(2, '0')}.sql` : 'dit is de laatste portie'}.
--   1. Blok 1 is ingevuld; niets aanpassen (wil je minder groepen, schrap dan regels in blok 1).`
    : `--   1. Vul in blok 1 de edition-id's in (hoogstens ${MAX_GROEPEN_PER_RUN} per run). Standaard de proef.`;
  const rest = o.portie
    ? `--   4. Rest: de volgende porties, elk eerst weer als droogloop.`
    : `--   4. Rest: de andere edition-id's in blok 1, per portie eerst weer als droogloop.`;

  return `-- =====================================================================================================
-- Datacorrectie ${o.uitgever}, patroon A (voorstel-datacorrectie-edities.md §4, §5, §6)
-- Gegenereerd door scripts/genereer-patroon-a.mjs uit ${o.csvNaam}. Niet met de hand aanpassen behalve
-- blok 1; pas anders het csv aan en genereer opnieuw. Er verhuist niets en er verdwijnen geen rijen:
-- alleen vlaggen, soort, naam en count_note veranderen (en, als het csv dat zegt, notes en foto's).
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
${portie}
--   2. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   3. Proef: zelfde edition-id's, zet blok A in commentaar en haal blok B uit commentaar.
--      Daarna de site nakijken (editiepagina, titelpagina, fotopagina). De cache van de
--      overzichten en de zoekindex loopt tot een uur achter.
${rest}
--   Terugzetten: datacorrectie-${o.bestand}-herstel.sql.
--
-- De SQL-editor toont alleen het resultaat van de laatste opdracht. Daarom komt het rapport bij de
-- droogloop als foutmelding, en bij commit als query ná de commit (het staat dan in een tabel).
--
-- Het script stopt (alles teruggedraaid) als:
--   - een edition-id geen editie van ${o.uitgever} is, niet in het csv staat of al verwerkt is;
--   - de oplage van de editie niet meer klopt met het csv;
--   - de oplage van de editie niet gelijk is aan de som van de subedities, of een subeditie geen oplage
--     heeft, tenzij de editie in blok 1b staat (Eric heeft bepaald hoe het totaal bewaard blijft);
--   - de subedities in de database niet dezelfde zijn als in het csv;
--   - name of count_note van een subeditie al ingevuld is (dan niets overschrijven);
--   - een editie eigen foto's heeft zonder doel in blok 1c;
--   - een controle na de wijziging faalt (catalogusnummers, eigenaars van foto's, vlaggen).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities (de enige plek om in te vullen)
--    ${o.portie ? 'Groepen in dit script' : 'Alle groepen'} (groep editie):
${omloop(alle, 96).map((r) => `--      ${r}`).join('\n')}
-- -----------------------------------------------------------------------------------------------------
create temp table ${p}_param (edition_id int primary key) on commit drop;

insert into ${p}_param (edition_id) values
${gekozen.map((g, i) => `  (${g.container.edition_id})${i < gekozen.length - 1 ? ',' : ' '}   -- ${g.groep}`).join('\n')}
;

-- 1b. Edities waar een afwijkende of ontbrekende oplage is toegestaan, omdat Eric heeft bepaald hoe het
--     totaal bewaard blijft (uit het csv: elke subeditie zonder oplage heeft een count_note, en wijkt
--     het totaal af, dan komt het in notes van de editie).
create temp table ${p}_oplage_uitzondering (edition_id int primary key) on commit drop;
${v.uitzondering.length ? `insert into ${p}_oplage_uitzondering (edition_id) values\n${lijst(v.uitzondering, (id) => `(${id})`)};` : '-- (geen)'}

-- 1b'. Edities waar Eric een afwijkende oplage goedkeurde zonder notes (uit "wijzigt": "akkoord: …").
create temp table ${p}_oplage_akkoord (edition_id int primary key) on commit drop;
${(v.akkoord ?? []).length ? `insert into ${p}_oplage_akkoord (edition_id) values\n${lijst(v.akkoord, (id) => `(${id})`)};` : '-- (geen)'}

-- 1c. Foto's die op de editie zelf staan: naar welke subeditie.
create temp table ${p}_foto_doel (edition_id int primary key, sub_edition_id int not null) on commit drop;
${v.fotoDoel.length ? `insert into ${p}_foto_doel values\n${lijst(v.fotoDoel, (d) => `(${d.edition_id}, ${d.sub_edition_id})`)};` : '-- (geen)'}

-- 1d. Tekst die aan notes van de editie wordt toegevoegd.
create temp table ${p}_notes (edition_id int primary key, tekst text not null) on commit drop;
${v.notes.length ? `insert into ${p}_notes values\n${lijst(v.notes, (n) => `(${n.edition_id}, ${lit(n.tekst)})`)};` : '-- (geen)'}

-- -----------------------------------------------------------------------------------------------------
-- 2. Het voorstel uit het csv (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
create temp table ${p}_container (groep text, edition_id int primary key, oplage int) on commit drop;
insert into ${p}_container values
${lijst(v.groepen, (g) => `(${lit(g.groep)}, ${g.container.edition_id}, ${g.container.oplage ?? 'null'})`)};

create temp table ${p}_sub (
  groep text, edition_id int, sub_edition_id int primary key, state text not null, name text not null, count_note text
) on commit drop;
insert into ${p}_sub values
${lijst(v.groepen.flatMap((g) => g.subs.map((s) => ({ ...s, groep: g.groep }))),
    (s) => `(${lit(s.groep)}, ${s.edition_id}, ${s.sub_edition_id}, ${lit(s.state)}, ${lit(s.name)}, ${lit(s.count_note)})`)};

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabellen (blijven bestaan na commit; het herstelscript gebruikt ze) en de rapporttabel.
--    RLS aan zonder policies: niet leesbaar via de publieke API.
-- -----------------------------------------------------------------------------------------------------
create table if not exists ${t('backup_editions')} as
  select now() as backup_at, e.id as ${k}, e.* from public.editions e with no data;
create table if not exists ${t('backup_sub_editions')} as
  select now() as backup_at, s.edition_id as ${k}, s.* from public.sub_editions s with no data;
create table if not exists ${t('backup_photos')} as
  select now() as backup_at, 0::int as ${k}, p.* from public.photos p with no data;
create table if not exists ${t('rapport')} (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table ${t('backup_editions')} enable row level security;
alter table ${t('backup_sub_editions')} enable row level security;
alter table ${t('backup_photos')} enable row level security;
alter table ${t('rapport')} enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  uitgever_id int;
  som int;
  zonder int;
begin
  if not exists (select 1 from ${p}_param) then
    raise exception 'Geen edition-id''s in blok 1.';
  end if;
  if (select count(*) from ${p}_param) > ${MAX_GROEPEN_PER_RUN} then
    raise exception 'Meer dan ${MAX_GROEPEN_PER_RUN} edities in blok 1: de SQL-editor breekt na een minuut af. Verdeel in porties.';
  end if;

  select id into uitgever_id from public.publishers where trim(name) = ${lit(o.uitgever)};
  if uitgever_id is null then raise exception 'Uitgever ${o.uitgever.replace(/'/g, "''")} niet gevonden.'; end if;

  -- elke soort uit het voorstel bestaat precies één keer in limited_states
  for r in select distinct v.state from ${p}_sub v
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select p.edition_id, c.groep, c.oplage, e.id as bestaat, e.publisher_id,
                  e.is_limited_edition, e.limited_edition_count
           from ${p}_param p
           left join ${p}_container c using (edition_id)
           left join public.editions e on e.id = p.edition_id loop
    if r.groep is null then raise exception 'Editie % staat niet in het csv (geen groep van ${o.uitgever.replace(/'/g, "''")}).', r.edition_id; end if;
    if r.bestaat is null then raise exception '% (editie %) bestaat niet.', r.groep, r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception '% (editie %) is geen editie van ${o.uitgever.replace(/'/g, "''")}.', r.groep, r.edition_id; end if;
    if exists (select 1 from ${t('backup_editions')} b where b.${k} = r.edition_id) then
      raise exception '% (editie %) staat al in de back-up: al verwerkt. Eerst herstellen.', r.groep, r.edition_id;
    end if;
    if r.is_limited_edition is distinct from true then
      raise exception '% (editie %): is_limited_edition is niet true; al verwerkt of gewijzigd sinds het csv.', r.groep, r.edition_id;
    end if;
    if r.limited_edition_count is distinct from r.oplage then
      raise exception '% (editie %): oplage is %, het csv zegt %.', r.groep, r.edition_id, r.limited_edition_count, r.oplage;
    end if;

    -- dezelfde subedities als in het csv
    if exists (
      (select s.id from public.sub_editions s where s.edition_id = r.edition_id
       except select v.sub_edition_id from ${p}_sub v where v.edition_id = r.edition_id)
      union all
      (select v.sub_edition_id from ${p}_sub v where v.edition_id = r.edition_id
       except select s.id from public.sub_editions s where s.edition_id = r.edition_id)
    ) then
      raise exception '% (editie %): de subedities in de database verschillen van het csv.', r.groep, r.edition_id;
    end if;

    -- niets overschrijven wat al ingevuld is
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id
               and (s.name is not null or s.count_note is not null)) then
      raise exception '% (editie %): name of count_note is al ingevuld op een subeditie.', r.groep, r.edition_id;
    end if;

    -- de oplage van de container is de som van die van de subedities (§5)
    select sum(s.limited_edition_count), count(*) filter (where s.limited_edition_count is null)
    into som, zonder
    from public.sub_editions s where s.edition_id = r.edition_id;
    if not exists (select 1 from ${p}_oplage_uitzondering u where u.edition_id = r.edition_id) then
      if zonder > 0 then
        raise exception '% (editie %): een subeditie heeft geen oplage. Stop: Eric beslist hoe het totaal bewaard blijft (blok 1b).',
          r.groep, r.edition_id;
      end if;
      if r.limited_edition_count <> som then
        raise exception '% (editie %): oplage % is niet de som % van de subedities. Stop.', r.groep, r.edition_id,
          r.limited_edition_count, som;
      end if;
    elsif r.limited_edition_count is not null and r.limited_edition_count is distinct from som
          and not exists (select 1 from ${p}_notes n where n.edition_id = r.edition_id)
          and not exists (select 1 from ${p}_oplage_akkoord k where k.edition_id = r.edition_id) then
      raise exception '% (editie %): oplage % wijkt af van de som %: het totaal moet eerst in notes (blok 1d).',
        r.groep, r.edition_id, r.limited_edition_count, som;
    end if;

    -- foto's op de editie zelf hebben een doel nodig
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is null)
       and not exists (select 1 from ${p}_foto_doel d
                       join public.sub_editions s on s.id = d.sub_edition_id and s.edition_id = d.edition_id
                       where d.edition_id = r.edition_id) then
      raise exception '% (editie %): eigen foto''s zonder doel-subeditie (blok 1c).', r.groep, r.edition_id;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. De betrokken rijen, eenmaal bepaald (sneller dan per groep opnieuw zoeken), en de back-up.
--    Foto's: twee gewone joins met union all in plaats van "edition_id = x or sub_edition_id in (...)".
-- -----------------------------------------------------------------------------------------------------
create temp table ${p}_g on commit drop as
select c.groep, c.edition_id from ${p}_container c join ${p}_param p using (edition_id);

create temp table ${p}_s on commit drop as
select g.groep, s.edition_id, s.id as sub_edition_id
from ${p}_g g join public.sub_editions s on s.edition_id = g.edition_id;

create temp table ${p}_ph on commit drop as
select distinct x.photo_id, x.groep, x.edition_id
from (
  select ph.id as photo_id, g.groep, g.edition_id from ${p}_g g join public.photos ph on ph.edition_id = g.edition_id
  union all
  select ph.id, s.groep, s.edition_id from ${p}_s s join public.photos ph on ph.sub_edition_id = s.sub_edition_id
) x;

insert into ${t('backup_editions')}
  select now(), e.id, e.* from public.editions e join ${p}_g g on g.edition_id = e.id;
insert into ${t('backup_sub_editions')}
  select now(), s.edition_id, s.* from public.sub_editions s join ${p}_s x on x.sub_edition_id = s.id;
insert into ${t('backup_photos')}
  select now(), x.edition_id, ph.* from public.photos ph join ${p}_ph x on x.photo_id = ph.id;

-- -----------------------------------------------------------------------------------------------------
-- 6. Stand per groep vóór de wijziging (dezelfde query komt na de wijziging nog één keer)
-- -----------------------------------------------------------------------------------------------------
create temp table ${p}_voor on commit drop as
${standQuery(p)};

-- -----------------------------------------------------------------------------------------------------
-- 7. De wijzigingen (kolom "wijzigt" van het csv)
-- -----------------------------------------------------------------------------------------------------

-- 7a. Een totaal dat in notes moet, eerst, vóór de oplage van de editie verdwijnt
update public.editions e
set notes = case when coalesce(trim(e.notes), '') = '' then n.tekst else e.notes || E'\\n\\n' || n.tekst end
from ${p}_notes n
join ${p}_param p on p.edition_id = n.edition_id
where e.id = n.edition_id;

-- 7b. Subedities: limited, soort, naam, count_note
update public.sub_editions s
set is_limited_edition = true,
    limited_state_id = ls.id,
    name = v.name,
    count_note = v.count_note
from ${p}_sub v
join ${p}_param p on p.edition_id = v.edition_id
join public.limited_states ls on ls.name = v.state
where s.id = v.sub_edition_id
  and s.edition_id = v.edition_id;

-- 7c. Foto's op de editie zelf naar de gekozen subeditie; is_main blijft alleen als die er nog geen heeft
update public.photos ph
set sub_edition_id = d.sub_edition_id,
    edition_id = null,
    is_main = case
      when exists (select 1 from public.photos m where m.sub_edition_id = d.sub_edition_id and m.is_main) then false
      else ph.is_main
    end
from ${p}_foto_doel d
join ${p}_param p on p.edition_id = d.edition_id
where ph.edition_id = d.edition_id
  and ph.sub_edition_id is null;

-- 7d. De editie is een container: niet limited, geen eigen oplage
update public.editions e
set is_limited_edition = false,
    limited_edition_count = null
from ${p}_param p
where e.id = p.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 8. Stand na de wijziging, rapport (voor en na) en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table ${p}_na on commit drop as
${standQuery(p)};

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', coalesce(v.groep, n.groep), coalesce(v.nr, n.nr), coalesce(v.onderdeel, n.onderdeel),
       v.waarde, n.waarde,
       -- catalogusnummers mogen nooit veranderen (§5)
       case when coalesce(v.nr, n.nr) = 60 then v.waarde is not distinct from n.waarde else true end
from ${p}_voor v
full join ${p}_na n on n.groep = v.groep and n.onderdeel = v.onderdeel;

-- Controles over alles heen (groep "ALLE")
insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', 'ALLE', 900, 'verwerkte edities met is_limited_edition = true en subedities', null, x.n::text, x.n = 0
from (select count(*) as n from public.editions e join ${p}_g g on g.edition_id = e.id
      where e.is_limited_edition and exists (select 1 from ${p}_s s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 901, ${lit(`${o.uitgever}, alle edities: is_limited_edition = true met subedities (ter info)`)}, null, x.n::text, true
from (select count(*) as n from public.editions e
      where e.publisher_id = (select id from public.publishers where trim(name) = ${lit(o.uitgever)})
        and e.is_limited_edition and exists (select 1 from public.sub_editions s where s.edition_id = e.id)) x
union all
select now(), 'correctie', 'ALLE', 902, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x
union all
select now(), 'correctie', 'ALLE', 903, 'subedities die niet het voorstel volgen', null, x.n::text, x.n = 0
from (select count(*) as n
      from ${p}_sub v
      join ${p}_param p on p.edition_id = v.edition_id
      join public.sub_editions s on s.id = v.sub_edition_id
      left join public.limited_states ls on ls.id = s.limited_state_id
      where s.is_limited_edition is distinct from true
         or ls.name is distinct from v.state
         or s.name is distinct from v.name
         or s.count_note is distinct from v.count_note) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n')
  into fouten
  from ${t('rapport')} where run_at = now() and script = 'correctie' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten;
  end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || E'\\n    voor: ' || coalesce(voor, '-') || E'\\n    na:   ' || coalesce(na, '-'),
                    E'\\n' order by groep, nr, onderdeel)
  into rapport
  from ${t('rapport')} where run_at = now() and script = 'correctie';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. PROEF of REST: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from ${t('rapport')}
-- where script = 'correctie' and run_at = (select max(run_at) from ${t('rapport')} where script = 'correctie')
-- order by groep, nr, onderdeel;
`;
}

export function herstelSql(v, o) {
  const p = o.prefix;
  const k = `${p}_edition_id`;
  const t = (n) => `public.datacorrectie_${p}_${n}`;
  const voorbeeld = v.groepen.find((g) => g.container.proef === 'ja') ?? v.groepen[0];
  const verschil = (wat) => ({
    editions: `(select count(*) from ${t('backup_editions')} b join public.editions e on e.id = b.id
   where b.${k} = ${wat}
     and (e.is_limited_edition, e.limited_edition_count, e.notes)
         is distinct from (b.is_limited_edition, b.limited_edition_count, b.notes))`,
    subs: `(select count(*) from ${t('backup_sub_editions')} b join public.sub_editions s on s.id = b.id
   where b.${k} = ${wat}
     and (s.is_limited_edition, s.limited_state_id, s.name, s.count_note)
         is distinct from (b.is_limited_edition, b.limited_state_id, b.name, b.count_note))`,
    fotos: `(select count(*) from ${t('backup_photos')} b join public.photos ph on ph.id = b.id
   where b.${k} = ${wat}
     and (ph.edition_id, ph.sub_edition_id, ph.is_main)
         is distinct from (b.edition_id, b.sub_edition_id, b.is_main))`,
  });
  const vv = verschil('p.edition_id');
  const vn = verschil('v.edition_id');

  return `-- =====================================================================================================
-- Herstel ${o.uitgever}: zet groepen terug uit de back-uptabellen van datacorrectie-${o.bestand}${o.porties ? '-NN' : ''}.sql
-- (${o.porties ? 'alle porties: ze delen dezelfde back-uptabellen' : 'het correctiescript'})
-- Gegenereerd door scripts/genereer-patroon-a.mjs.
--
-- Teruggezet per groep (editie):
--   editions:     is_limited_edition, limited_edition_count, notes
--   sub_editions: is_limited_edition, limited_state_id, name, count_note
--   photos:       edition_id, sub_edition_id, is_main
-- Daarna verdwijnen de back-uprijen van die groepen, zodat het correctiescript ze opnieuw kan verwerken.
-- Het rapport van de correctie (datacorrectie_${p}_rapport) blijft staan.
--
-- Gebruik: zoals het correctiescript. Eerst blok A (droogloop), dan blok B (commit).
-- Standaard herstelt het script ALLE groepen in de back-up; beperk dat in blok 1 als het om één groep gaat.
-- Het script stopt als een rij intussen verdwenen is (dan klopt de back-up niet meer met de database).
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen
-- -----------------------------------------------------------------------------------------------------
create temp table herstel_param on commit drop as
select distinct ${k} as edition_id from ${t('backup_editions')};
-- Alleen bepaalde groepen, bv. alleen ${voorbeeld.groep} (editie ${voorbeeld.container.edition_id}): haal de volgende regel uit commentaar.
-- delete from herstel_param where edition_id not in (${voorbeeld.container.edition_id});

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare n int;
begin
  if not exists (select 1 from herstel_param) then
    raise exception 'Niets te herstellen: de back-up is leeg (of blok 1 laat niets over).';
  end if;

  -- één back-up per editie (het correctiescript weigert een tweede, dus dit hoort altijd te kloppen)
  select count(*) into n from (
    select ${k} from ${t('backup_editions')} b join herstel_param p on p.edition_id = b.${k}
    group by ${k} having count(*) > 1) x;
  if n > 0 then raise exception '% edities staan meer dan één keer in de back-up.', n; end if;

  select count(*) into n from ${t('backup_editions')} b
  join herstel_param p on p.edition_id = b.${k}
  where not exists (select 1 from public.editions e where e.id = b.id);
  if n > 0 then raise exception '% edities uit de back-up bestaan niet meer.', n; end if;

  select count(*) into n from ${t('backup_sub_editions')} b
  join herstel_param p on p.edition_id = b.${k}
  where not exists (select 1 from public.sub_editions s where s.id = b.id);
  if n > 0 then raise exception '% subedities uit de back-up bestaan niet meer.', n; end if;

  select count(*) into n from ${t('backup_photos')} b
  join herstel_param p on p.edition_id = b.${k}
  where not exists (select 1 from public.photos ph where ph.id = b.id);
  if n > 0 then raise exception '% foto''s uit de back-up bestaan niet meer.', n; end if;
end $$;

-- Hoeveel rijen wijken af van de back-up, vóór het herstel (voor het rapport)
create temp table herstel_voor on commit drop as
select p.edition_id,
  ${vv.editions} as editions,
  ${vv.subs} as subs,
  ${vv.fotos} as fotos
from herstel_param p;

-- -----------------------------------------------------------------------------------------------------
-- 3. Terugzetten
-- -----------------------------------------------------------------------------------------------------
update public.editions e
set is_limited_edition = b.is_limited_edition,
    limited_edition_count = b.limited_edition_count,
    notes = b.notes
from ${t('backup_editions')} b
join herstel_param p on p.edition_id = b.${k}
where e.id = b.id;

update public.sub_editions s
set is_limited_edition = b.is_limited_edition,
    limited_state_id = b.limited_state_id,
    name = b.name,
    count_note = b.count_note
from ${t('backup_sub_editions')} b
join herstel_param p on p.edition_id = b.${k}
where s.id = b.id;

update public.photos ph
set edition_id = b.edition_id,
    sub_edition_id = b.sub_edition_id,
    is_main = b.is_main
from ${t('backup_photos')} b
join herstel_param p on p.edition_id = b.${k}
where ph.id = b.id;

-- -----------------------------------------------------------------------------------------------------
-- 4. Rapport en controles achteraf: na het herstel wijkt niets meer af van de back-up
-- -----------------------------------------------------------------------------------------------------
create table if not exists ${t('rapport')} (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table ${t('rapport')} enable row level security;

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'editie ' || v.edition_id, x.nr, x.onderdeel, x.voor::text, x.na::text, x.na = 0
from herstel_voor v
cross join lateral (
  select 1 as nr, 'editierij wijkt af van de back-up' as onderdeel, v.editions as voor,
    ${vn.editions} as na
  union all
  select 2, 'subedities wijken af van de back-up', v.subs,
    ${vn.subs}
  union all
  select 3, 'foto''s wijken af van de back-up', v.fotos,
    ${vn.fotos}
) x;

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'ALLE', 902, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n')
  into fouten
  from ${t('rapport')} where run_at = now() and script = 'herstel' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten;
  end if;
end $$;

-- 5. De back-up van de herstelde groepen opruimen (pas na de controles)
delete from ${t('backup_photos')} b using herstel_param p where b.${k} = p.edition_id;
delete from ${t('backup_sub_editions')} b using herstel_param p where b.${k} = p.edition_id;
delete from ${t('backup_editions')} b using herstel_param p where b.${k} = p.edition_id;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ': voor ' || coalesce(voor, '-') || ', na ' || coalesce(na, '-'),
                    E'\\n' order by groep, nr)
  into rapport
  from ${t('rapport')} where run_at = now() and script = 'herstel';
  raise exception E'DROOGLOOP HERSTEL, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from ${t('rapport')}
-- where script = 'herstel' and run_at = (select max(run_at) from ${t('rapport')} where script = 'herstel')
-- order by groep, nr;
`;
}

// ------------------------------------------------------------------------------------------------
// Opdrachtregel
// ------------------------------------------------------------------------------------------------
function main() {
  const { values: a } = parseArgs({
    options: {
      uitgever: { type: 'string' }, prefix: { type: 'string' }, bestand: { type: 'string' },
      groepen: { type: 'string' }, edities: { type: 'string' }, uitzondering: { type: 'string' },
      porties: { type: 'string' }, vanaf: { type: 'string' }, eerste: { type: 'string' }, ronde: { type: 'string' },
      csv: { type: 'string', default: 'docs/design/datacorrectie-edities-voorstel.csv' },
      map: { type: 'string', default: 'docs/design' },
    },
  });
  if (!a.uitgever || !a.prefix || !a.bestand) {
    throw new Error('Gebruik: --uitgever "Naam" --prefix xx --bestand naam [--groepen A-1,A-2 | --edities 1,2]');
  }
  if (!/^[a-z][a-z0-9]{0,9}$/.test(a.prefix)) throw new Error('--prefix: kleine letters en cijfers, hoogstens 10 tekens.');
  if (a.groepen && a.edities) throw new Error('Geef --groepen of --edities, niet beide.');
  const csvLijst = (s) => (s ? s.split(',').map((x) => x.trim()).filter(Boolean) : []);

  const rijen = parseCsv(fs.readFileSync(a.csv, 'utf8'));
  const v = leesVoorstel(rijen, a.uitgever, csvLijst(a.uitzondering).map(Number), a.ronde ?? null);
  if (a.porties !== undefined) return schrijfPorties(a, v);
  const afgewezen = (id) => v.afgewezen.find((g) => g.container?.edition_id === id || g.groep === id);

  let edities;
  if (a.groepen) {
    edities = csvLijst(a.groepen).map((gid) => {
      const g = v.groepen.find((x) => x.groep === gid);
      if (!g && afgewezen(gid)) throw new Error(`Groep ${gid} is niet bruikbaar:\n  ${afgewezen(gid).fouten.join('\n  ')}`);
      if (!g) throw new Error(`Groep ${gid} staat niet in het csv voor ${a.uitgever}.`);
      return g.container.edition_id;
    });
  } else if (a.edities) {
    edities = csvLijst(a.edities).map(Number);
    for (const id of edities) {
      if (afgewezen(id)) throw new Error(`Editie ${id} is niet bruikbaar:\n  ${afgewezen(id).fouten.join('\n  ')}`);
      if (!v.groepen.some((g) => g.container.edition_id === id)) throw new Error(`Editie ${id} is geen container van ${a.uitgever} in het csv.`);
    }
  } else {
    edities = v.groepen.filter((g) => g.container.proef === 'ja').map((g) => g.container.edition_id);
    if (!edities.length) throw new Error('Geen --groepen of --edities, en geen groep met proef = ja in het csv.');
  }
  if (edities.length > MAX_GROEPEN_PER_RUN) throw new Error(`Hoogstens ${MAX_GROEPEN_PER_RUN} groepen per run (${edities.length} gevraagd).`);

  const o = { uitgever: a.uitgever, prefix: a.prefix, bestand: a.bestand, edities, csvNaam: path.basename(a.csv) };
  const uit = path.join(a.map, `datacorrectie-${a.bestand}.sql`);
  const herstel = path.join(a.map, `datacorrectie-${a.bestand}-herstel.sql`);
  fs.writeFileSync(uit, correctieSql(v, o));
  fs.writeFileSync(herstel, herstelSql(v, o));

  const gekozen = v.groepen.filter((g) => edities.includes(g.container.edition_id)).map((g) => g.groep);
  console.log(`${a.uitgever}: ${v.groepen.length} groepen in het csv; blok 1: ${gekozen.join(', ')}.`);
  console.log(`  oplage-uitzonderingen: ${v.uitzondering.join(', ') || 'geen'}; fotodoelen: ${v.fotoDoel.length}; notes: ${v.notes.length}`);
  for (const g of v.afgewezen) console.log(`  niet in het script (csv aanvullen): ${g.fouten.join(' ')}`);
  for (const w of v.waarschuwingen) console.log('  let op: ' + w);
  console.log(`  geschreven: ${uit}\n             ${herstel}`);
}

// De gegevens van alleen deze groepen (voor een portie).
export function deelVoorstel(v, groepen) {
  const ids = new Set(groepen.map((g) => g.container.edition_id));
  return {
    ...v,
    groepen,
    notes: v.notes.filter((n) => ids.has(n.edition_id)),
    fotoDoel: v.fotoDoel.filter((d) => ids.has(d.edition_id)),
    uitzondering: v.uitzondering.filter((id) => ids.has(id)),
    akkoord: (v.akkoord ?? []).filter((id) => ids.has(id)),
  };
}

// Verdeel de groepen die klaar zijn in porties: eerst de proef, daarna de rest per `n` in csv-volgorde.
export function verdeelPorties(v, n, vanaf = null) {
  if (!Number.isInteger(n) || n < 1 || n > MAX_GROEPEN_PER_RUN) {
    throw new Error(`--porties: een geheel getal van 1 tot ${MAX_GROEPEN_PER_RUN}.`);
  }
  const vanafOk = (g) => !vanaf || g.groep.localeCompare(vanaf, 'en', { numeric: true }) >= 0;
  if (vanaf && !v.groepen.some((g) => g.groep === vanaf)) throw new Error(`--vanaf: groep ${vanaf} staat niet in het csv.`);
  const klaar = v.groepen.filter((g) => !g.oplageProbleem && vanafOk(g));
  const wacht = [
    ...v.afgewezen.map((g) => ({ groep: g.groep, waarom: g.fouten.join(' ') })),
    ...v.groepen.filter((g) => g.oplageProbleem).map((g) => ({ groep: g.groep, waarom: `${g.groep}: oplage zonder besluit.` })),
  ].sort((x, y) => x.groep.localeCompare(y.groep, 'en', { numeric: true }));
  const proef = vanaf ? [] : klaar.filter((g) => g.container.proef === 'ja');
  const rest = klaar.filter((g) => !proef.includes(g));
  const porties = [];
  for (let i = 0; i < proef.length; i += n) porties.push({ groepen: proef.slice(i, i + n), proef: true });
  for (let i = 0; i < rest.length; i += n) porties.push({ groepen: rest.slice(i, i + n), proef: false });
  return { porties, klaar, wacht };
}

function schrijfPorties(a, v) {
  if (a.groepen || a.edities) throw new Error('--porties gaat niet samen met --groepen of --edities.');
  const { porties, klaar, wacht } = verdeelPorties(v, Number(a.porties), a.vanaf ?? null);
  const eerste = a.eerste === undefined ? 1 : Number(a.eerste);
  if (!Number.isInteger(eerste) || eerste < 1) throw new Error('--eerste: een geheel getal vanaf 1.');
  if (!porties.length) throw new Error('Geen enkele groep is klaar.');
  const csvNaam = path.basename(a.csv);
  const geschreven = [];
  porties.forEach((pt, i) => {
    const nr = eerste + i;
    const o = {
      uitgever: a.uitgever, prefix: a.prefix, bestand: a.bestand, csvNaam,
      edities: pt.groepen.map((g) => g.container.edition_id),
      portie: { nr, totaal: eerste - 1 + porties.length, proef: pt.proef },
    };
    const f = path.join(a.map, `datacorrectie-${a.bestand}-${String(nr).padStart(2, '0')}.sql`);
    fs.writeFileSync(f, correctieSql(deelVoorstel(v, pt.groepen), o));
    geschreven.push(`${f}: ${pt.groepen.map((g) => g.groep).join(', ')}${pt.proef ? ' (proef)' : ''}`);
  });
  const herstel = path.join(a.map, `datacorrectie-${a.bestand}-herstel.sql`);
  fs.writeFileSync(herstel, herstelSql(v, { uitgever: a.uitgever, prefix: a.prefix, bestand: a.bestand, porties: true }));

  console.log(`${a.uitgever}: ${klaar.length} groepen klaar in ${porties.length} porties; ${wacht.length} wachten op Eric.`);
  for (const w of wacht) console.log(`  wacht: ${w.waarom}`);
  for (const w of v.waarschuwingen.filter((x) => !/zekerheid/.test(x))) console.log('  let op: ' + w);
  const gok = v.waarschuwingen.filter((x) => /zekerheid/.test(x)).length;
  if (gok) console.log(`  let op: ${gok} subedities met zekerheid anders dan "zeker" (zie het csv).`);
  console.log('  geschreven:\n    ' + [...geschreven, herstel].join('\n    '));
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
