// Genereert de correctiescripts (Patroon B, Folio Society) en het herstelscript uit
// docs/design/datacorrectie-edities-voorstel.csv (folio-patroon-b-ontwerp.md §5).
//
// Patroon B: de limited editierij L wordt opgeheven. Haar limited subedities verhuizen naar de gewone editie C,
// krijgen de velden die alleen op L stonden (alleen lege velden), L's eigen foto's gaan naar een subeditie,
// er komt een rij in edition_redirects (L → C) en daarna verdwijnen L's werk- en bijdragerkoppelingen en L zelf.
//
// Gebruik:
//   node scripts/genereer-patroon-b.mjs [--porties 10] [--csv pad] [--map docs/design]
//
//   Leest de Folio-rijen met ronde = --ronde (standaard 1). Portie 01 = de groepen met proef = ja, daarna de rest
//   per --porties (hoogstens 10) in csv-volgorde. Schrijft <map>/datacorrectie-<bestand>-NN.sql en
//   datacorrectie-<bestand>-herstel.sql; --bestand is standaard "folio" (ronde 1), bv. "folio-ronde2" voor ronde 2.
//   Alle rondes delen de back-uptabellen datacorrectie_fs_*; elk herstelscript kent alleen zijn eigen groepen.
//
// Er wordt niets in de database gedaan: het script schrijft alleen .sql-bestanden.

import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';
import { parseCsv } from './genereer-patroon-a.mjs';

export const UITGEVER = 'The Folio Society';
export const MAX_GROEPEN_PER_RUN = 10;
const P = 'fs';
const t = (n) => `public.datacorrectie_${P}_${n}`;

const leeg = (v) => v === undefined || v === null || String(v).trim() === '';
const int = (v) => (leeg(v) ? null : Number.parseInt(v, 10));
const lit = (v) => (v === null || v === undefined ? 'null' : `'${String(v).replace(/'/g, "''")}'`);
const num = (v) => (v === null || v === undefined ? 'null' : String(v));
const lijst = (xs, f) => xs.map((x) => '  ' + f(x)).join(',\n');
const sorteer = (a, b) => a.groep.localeCompare(b.groep, 'en', { numeric: true });

// ------------------------------------------------------------------------------------------------
// Het voorstel uit het csv
// ------------------------------------------------------------------------------------------------

// Regels in "wijzigt" die patroon B kent; elke andere regel is een fout (dan doet het script iets niet).
const RE_FOTO = /^foto (\d+): edition_id (\d+) → leeg, sub_edition_id leeg → (\d+)(?:, is_main (true|false) → false)?$/;
const RE_TAAL = /^language: leeg → (.+)$/;
const RE_BIJDRAGER = /^bijdrager: \+ (\d+) (.+) \(([^()]+)\)$/;
const regels = (w) => (leeg(w) ? [] : w.split(';').map((x) => x.trim()).filter(Boolean));

/**
 * Notes van L gaan naar één subeditie: de Numbered; zonder Numbered de eerste limited (de Artist), anders de
 * laagste id.
 */
export function notesDoel(subs) {
  const op = (state) => subs.filter((s) => s.state === state).sort((a, b) => a.sub_edition_id - b.sub_edition_id)[0];
  return (op('Numbered') ?? op('Artist') ?? [...subs].sort((a, b) => a.sub_edition_id - b.sub_edition_id)[0])?.sub_edition_id ?? null;
}

export function leesVoorstelB(rijen, ronde = '1') {
  const eigen = rijen.filter((r) => r.uitgever === UITGEVER && r.ronde === ronde);
  if (!eigen.length) throw new Error(`Geen rijen voor ${UITGEVER} met ronde = ${ronde} in het csv.`);
  const groepen = new Map();
  const waarschuwingen = [];

  for (const r of eigen) {
    if (!groepen.has(r.groep_id)) groepen.set(r.groep_id, { groep: r.groep_id, c: null, l: null, subs: [], fouten: [], proef: false });
    const g = groepen.get(r.groep_id);
    if (r.proef === 'ja') g.proef = true;
    if (leeg(r.sub_edition_id)) {
      const rij = { edition_id: int(r.edition_id), cat: r.catalogusnummer, jaar: int(r.jaar), limited: r.is_limited_edition, wijzigt: r.wijzigt };
      if (r.voorgestelde_rol === 'container') { if (g.c) g.fouten.push('twee containerrijen'); g.c = rij; }
      else if (r.voorgestelde_rol === 'limited edition') { if (g.l) g.fouten.push('twee limited editierijen'); g.l = rij; }
      else g.fouten.push(`rij E${r.edition_id} met rol "${r.voorgestelde_rol}"`);
    } else {
      g.subs.push({
        edition_id: int(r.edition_id), sub_edition_id: int(r.sub_edition_id), state: r.voorgestelde_limited_state,
        name: r.voorgestelde_naam, wijzigt: r.wijzigt, zekerheid: r.zekerheid, rol: r.voorgestelde_rol,
      });
    }
  }

  for (const g of groepen.values()) {
    const f = g.fouten;
    if (!g.c) f.push('geen containerrij');
    if (!g.l) f.push('geen limited editierij');
    if (!g.subs.length) f.push('geen subedities');
    if (!g.c || !g.l) continue;
    if (g.c.edition_id === g.l.edition_id) f.push('container en limited editierij zijn dezelfde rij');
    if (g.c.limited !== 'false') f.push(`container E${g.c.edition_id} is limited volgens het csv`);
    if (g.l.limited !== 'true') f.push(`limited editierij E${g.l.edition_id} is niet limited volgens het csv`);

    for (const s of g.subs) {
      if (s.edition_id !== g.l.edition_id) f.push(`S${s.sub_edition_id} hoort bij E${s.edition_id}, niet bij L E${g.l.edition_id}`);
      if (s.rol !== 'limited edition') f.push(`S${s.sub_edition_id} heeft rol "${s.rol}"`);
      if (leeg(s.state) || leeg(s.name)) f.push(`S${s.sub_edition_id} mist soort of naam`);
      if (!leeg(s.wijzigt)) f.push(`S${s.sub_edition_id}: "wijzigt" wordt bij patroon B niet gelezen: ${s.wijzigt}`);
      if (s.zekerheid && s.zekerheid !== 'zeker') waarschuwingen.push(`${g.groep}: S${s.sub_edition_id} heeft zekerheid "${s.zekerheid}".`);
    }

    // container: taal en bijdragers
    g.taal = null;
    g.bijdragers = [];
    for (const x of regels(g.c.wijzigt)) {
      let m;
      if ((m = RE_TAAL.exec(x))) g.taal = m[1];
      else if ((m = RE_BIJDRAGER.exec(x))) g.bijdragers.push({ contributor_id: int(m[1]), naam: m[2], role: m[3] });
      else f.push(`container: onbekende regel in "wijzigt": ${x}`);
    }
    // limited editierij: foto's
    g.fotos = [];
    for (const x of regels(g.l.wijzigt)) {
      const m = RE_FOTO.exec(x);
      if (!m) { f.push(`limited editierij: onbekende regel in "wijzigt": ${x}`); continue; }
      if (int(m[2]) !== g.l.edition_id) f.push(`foto ${m[1]} staat niet op E${g.l.edition_id}`);
      if (!g.subs.some((s) => s.sub_edition_id === int(m[3]))) f.push(`fotodoel S${m[3]} is geen subeditie van deze groep`);
      g.fotos.push({ photo_id: int(m[1]), doel: int(m[3]) });
    }
    g.notesDoel = notesDoel(g.subs);
  }

  const alle = [...groepen.values()].sort(sorteer);
  return { groepen: alle.filter((g) => !g.fouten.length), afgewezen: alle.filter((g) => g.fouten.length), waarschuwingen };
}

/** Eerst de proef (proef = ja), daarna de rest per n in csv-volgorde. */
export function verdeelPortiesB(groepen, n = MAX_GROEPEN_PER_RUN) {
  if (!Number.isInteger(n) || n < 1 || n > MAX_GROEPEN_PER_RUN) throw new Error(`--porties: een geheel getal van 1 tot ${MAX_GROEPEN_PER_RUN}.`);
  const proef = groepen.filter((g) => g.proef);
  const rest = groepen.filter((g) => !g.proef);
  const porties = [];
  for (let i = 0; i < proef.length; i += n) porties.push({ groepen: proef.slice(i, i + n), proef: true });
  for (let i = 0; i < rest.length; i += n) porties.push({ groepen: rest.slice(i, i + n), proef: false });
  return porties;
}

// ------------------------------------------------------------------------------------------------
// SQL: gedeelde stukken
// ------------------------------------------------------------------------------------------------

// Tellingen per groep, vóór en na de wijziging met dezelfde query. Correlated subqueries op één id per groep
// (hoogstens 10 groepen); geen "or" en geen "in (...)" op photos.
function telQuery() {
  return `select g.groep,
  exists (select 1 from public.editions e where e.id = g.l) as l_bestaat,
  (select count(*) from public.sub_editions s where s.edition_id = g.c) as subs_c,
  (select count(*) from public.sub_editions s where s.edition_id = g.l) as subs_l,
  (select count(*) from public.photos ph where ph.edition_id = g.l) as fotos_l,
  (select count(*) from ${P}_ph x join public.photos ph on ph.id = x.photo_id where x.groep = g.groep) as fotos,
  (select count(*) from public.work_editions w where w.edition_id = g.c) as we_c,
  (select count(*) from public.work_editions w where w.edition_id = g.l) as we_l,
  (select count(*) from public.edition_contributors w where w.edition_id = g.c) as ec_c,
  (select count(*) from public.edition_contributors w where w.edition_id = g.l) as ec_l,
  (select count(*) from public.edition_redirects r where r.old_edition_id = g.l and r.new_edition_id = g.c) as doorverwijzing,
  (select e.catalogue_number::text from public.editions e where e.id = g.l) as cat_l,
  (select string_agg(nr, ', ' order by nr) from (
     select e.catalogue_number::text as nr from public.editions e where e.id = g.c
     union all
     select s.catalogue_number::text from ${P}_s x join public.sub_editions s on s.id = x.sub_edition_id where x.groep = g.groep
   ) z) as cats_zonder_l
from ${P}_g g`;
}

// Leesbare stand per groep voor het rapport (voor en na).
function standQuery() {
  return `with sub as (
  select x.groep, x.van, s.*, ls.name as state_name
  from ${P}_s x join public.sub_editions s on s.id = x.sub_edition_id
  left join public.limited_states ls on ls.id = s.limited_state_id
), foto as (
  select x.groep, ph.* from ${P}_ph x join public.photos ph on ph.id = x.photo_id
)
select g.groep, 1 as nr, 'C: editie ' || g.c || ' (' || coalesce(c.catalogue_number::text, '-') || ', ' || coalesce(c.publication_year::text, '-') || ')' as onderdeel,
       concat_ws('; ', 'limited ' || c.is_limited_edition, 'taal ' || coalesce(c.language, 'leeg')) as waarde
from ${P}_g g join public.editions c on c.id = g.c
union all
select g.groep, 2, 'L: editie ' || g.l,
       coalesce((select concat_ws('; ', 'bestaat', 'catalogusnummer ' || coalesce(e.catalogue_number::text, '-'), 'jaar ' || coalesce(e.publication_year::text, '-'))
                 from public.editions e where e.id = g.l), 'opgeheven')
from ${P}_g g
union all
select g.groep, 3, 'doorverwijzing /edition/' || g.l,
       coalesce((select '→ /edition/' || r.new_edition_id || ' (oud nummer ' || coalesce(r.old_catalogue_number, '-') || ')'
                 from public.edition_redirects r where r.old_edition_id = g.l), 'geen')
from ${P}_g g
union all
select g.groep, 4, 'bijdragers C',
       coalesce((select string_agg(w.contributor_id || ' ' || w.role, ', ' order by w.contributor_id, w.role::text)
                 from public.edition_contributors w where w.edition_id = g.c), 'geen')
from ${P}_g g
union all
select g.groep, 5, 'werken C / L',
       (select count(*) from public.work_editions w where w.edition_id = g.c) || ' / ' ||
       (select count(*) from public.work_editions w where w.edition_id = g.l)
from ${P}_g g
union all
select groep, (10 + row_number() over (partition by groep order by van, id))::int,
       'S' || id || ' (' || coalesce(catalogue_number::text, '-') || ', van ' || van || ')',
       concat_ws('; ',
         'editie ' || edition_id,
         'soort ' || coalesce(state_name, 'leeg'),
         'naam ' || coalesce(name, 'leeg'),
         'oplage ' || coalesce(limited_edition_count::text, 'leeg'),
         'jaar ' || coalesce(publication_year::text, 'leeg'),
         'notes ' || coalesce(length(notes) || ' tekens', 'leeg'),
         'pagina''s ' || coalesce(left(pages_description, 40), 'leeg'),
         'printer ' || coalesce(printer, 'leeg'),
         'binder ' || coalesce(binder, 'leeg'),
         'url ' || coalesce(publisher_url, 'leeg'))
from sub
union all
select g.groep, 50, 'foto''s per eigenaar (hoofdfoto''s)', coalesce(f.tekst, 'geen')
from ${P}_g g
left join (
  select groep, string_agg(eigenaar || ': ' || n || coalesce(' (' || hoofd || ')', ''), ', ' order by eigenaar) as tekst
  from (
    select groep,
           case when sub_edition_id is null then 'E' || edition_id else 'S' || sub_edition_id end as eigenaar,
           count(*) as n,
           string_agg(id::text, ' ' order by id) filter (where is_main) as hoofd
    from foto group by 1, 2
  ) y group by groep
) f on f.groep = g.groep`;
}

// ------------------------------------------------------------------------------------------------
// Correctiescript (één portie)
// ------------------------------------------------------------------------------------------------
export function correctieSqlB(groepen, o) {
  const portie = o.portie;
  const subs = groepen.flatMap((g) => g.subs.map((s) => ({ ...s, groep: g.groep })));
  const fotos = groepen.flatMap((g) => g.fotos.map((f) => ({ ...f, groep: g.groep })));
  const bijdragers = groepen.flatMap((g) => g.bijdragers.map((b) => ({ ...b, groep: g.groep })));
  const bestand = o.bestand ?? 'folio';
  const volgende = portie.nr < portie.totaal ? `de volgende portie is datacorrectie-${bestand}-${String(portie.nr + 1).padStart(2, '0')}.sql` : 'dit is de laatste portie';

  return `-- =====================================================================================================
-- Datacorrectie ${UITGEVER}, patroon B (folio-patroon-b-ontwerp.md §5): portie ${String(portie.nr).padStart(2, '0')} van ${portie.totaal}
-- (${groepen.length} ${groepen.length === 1 ? 'groep' : 'groepen'}${portie.proef ? ', de proef' : ''}: ${groepen.map((g) => g.groep).join(', ')}); ${volgende}.
-- Gegenereerd door scripts/genereer-patroon-b.mjs uit ${o.csvNaam}. Niet met de hand aanpassen behalve
-- blok 1; pas anders het csv aan en genereer opnieuw.
--
-- Per groep: de limited subedities van L verhuizen naar C, krijgen de velden van L (alleen lege velden;
-- notes alleen op de Numbered, zonder Numbered de Artist), L's eigen foto's gaan naar de Numbered (geen
-- hoofdfoto), /edition/<L> krijgt een doorverwijzing naar /edition/<C>, en L verdwijnt met zijn werk- en
-- bijdragerkoppelingen. Alles staat eerst in de back-uptabellen datacorrectie_${P}_backup_*.
--
-- Vooraf nodig: datacorrectie-schema-folio.sql (edition_redirects) en de code met de doorverwijzing live.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: de editiepagina van C, /edition/<L> (moet doorsturen), de titelpagina en de pagina van een
--      limited. De cache van de overzichten en de zoekindex loopt tot een uur achter.
--   Terugzetten: datacorrectie-${bestand}-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als:
--   - een groep al in de back-up staat (al verwerkt), of L al een doorverwijzing heeft;
--   - C of L niet bestaat, niet van ${UITGEVER} is, of de vlag, het catalogusnummer of het jaar van L niet
--     meer klopt met het csv;
--   - de subedities van L niet precies die uit het csv zijn, of er een niet-limited bij is;
--   - name of soort van een subeditie al anders ingevuld is dan het voorstel;
--   - L en C niet dezelfde werken hebben;
--   - L eigen foto's heeft die niet in het csv staan, of een fotodoel geen subeditie van L is;
--   - een andere tabel nog naar L verwijst;
--   - een controle na de wijziging faalt.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen (de enige plek om in te vullen; schrap een regel om een groep over te slaan)
-- -----------------------------------------------------------------------------------------------------
create temp table ${P}_param (groep text primary key) on commit drop;
insert into ${P}_param (groep) values
${groepen.map((g, i) => `  (${lit(g.groep)})${i < groepen.length - 1 ? ',' : ' '}   -- C ${g.c.edition_id}, L ${g.l.edition_id}`).join('\n')}
;

-- -----------------------------------------------------------------------------------------------------
-- 2. Het voorstel uit het csv (niet aanpassen; pas het csv aan en genereer opnieuw)
-- -----------------------------------------------------------------------------------------------------
-- c = container, l = limited editierij, notes_doel = subeditie die de notes van L krijgt
create temp table ${P}_groep (
  groep text primary key, c int not null, l int not null, l_cat text, l_jaar int, notes_doel int not null, taal text
) on commit drop;
insert into ${P}_groep values
${lijst(groepen, (g) => `(${lit(g.groep)}, ${g.c.edition_id}, ${g.l.edition_id}, ${lit(g.l.cat)}, ${num(g.l.jaar)}, ${g.notesDoel}, ${lit(g.taal)})`)};

create temp table ${P}_sub (groep text, sub_edition_id int primary key, state text not null, name text not null) on commit drop;
insert into ${P}_sub values
${lijst(subs, (s) => `(${lit(s.groep)}, ${s.sub_edition_id}, ${lit(s.state)}, ${lit(s.name)})`)};

-- Foto's die op L zelf staan, en hun doel-subeditie
create temp table ${P}_foto (groep text, photo_id int primary key, doel int not null) on commit drop;
${fotos.length ? `insert into ${P}_foto values\n${lijst(fotos, (f) => `(${lit(f.groep)}, ${f.photo_id}, ${f.doel})`)};` : '-- (geen)'}

-- Bijdragers van L die ook op C komen (Eric: alleen wie aan beide uitgaven meewerkte)
create temp table ${P}_bijdrager (groep text, contributor_id int, role text, primary key (groep, contributor_id, role)) on commit drop;
${bijdragers.length ? `${bijdragers.map((b) => `-- ${b.groep}: ${b.contributor_id} ${b.naam.replace(/\n/g, ' ')} (${b.role})`).join('\n')}\ninsert into ${P}_bijdrager values\n${lijst(bijdragers, (b) => `(${lit(b.groep)}, ${b.contributor_id}, ${lit(b.role)})`)};` : '-- (geen)'}

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-uptabellen (blijven bestaan tot Eric ze verwijdert; het herstelscript gebruikt ze) en het rapport.
--    Elke back-uprij bewaart de hele oorspronkelijke rij in kolom r. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists ${t('backup_editions')} as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists ${t('backup_sub_editions')} as
  select now() as backup_at, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists ${t('backup_photos')} as
  select now() as backup_at, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists ${t('backup_work_editions')} as
  select now() as backup_at, ''::text as groep, w as r from public.work_editions w with no data;
create table if not exists ${t('backup_edition_contributors')} as
  select now() as backup_at, ''::text as groep, ec as r from public.edition_contributors ec with no data;
create table if not exists ${t('rapport')} (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table ${t('backup_editions')} enable row level security;
alter table ${t('backup_sub_editions')} enable row level security;
alter table ${t('backup_photos')} enable row level security;
alter table ${t('backup_work_editions')} enable row level security;
alter table ${t('backup_edition_contributors')} enable row level security;
alter table ${t('rapport')} enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
  fk record;
  uitgever_id int;
  n int;
begin
  if not exists (select 1 from ${P}_param) then raise exception 'Geen groepen in blok 1.'; end if;
  if (select count(*) from ${P}_param) > ${MAX_GROEPEN_PER_RUN} then
    raise exception 'Meer dan ${MAX_GROEPEN_PER_RUN} groepen in blok 1: de SQL-editor breekt na een minuut af.';
  end if;
  if exists (select 1 from ${P}_param p where not exists (select 1 from ${P}_groep g where g.groep = p.groep)) then
    raise exception 'Een groep in blok 1 staat niet in blok 2.';
  end if;
  if to_regclass('public.edition_redirects') is null then
    raise exception 'Tabel edition_redirects bestaat niet: eerst datacorrectie-schema-folio.sql draaien.';
  end if;
  if not exists (select 1 from information_schema.columns where table_schema = 'public'
                 and table_name = 'sub_editions' and column_name = 'publication_year') then
    raise exception 'Kolom sub_editions.publication_year bestaat niet.';
  end if;

  select id into uitgever_id from public.publishers where trim(name) = ${lit(UITGEVER)};
  if uitgever_id is null then raise exception 'Uitgever ${UITGEVER} niet gevonden.'; end if;

  for r in select distinct v.state from ${P}_sub v
           where (select count(*) from public.limited_states ls where ls.name = v.state) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.state;
  end loop;

  for r in select g.*, c.id as c_id, c.publisher_id as c_pub, c.is_limited_edition as c_lim,
                  l.id as l_id, l.publisher_id as l_pub, l.is_limited_edition as l_lim,
                  l.catalogue_number::text as l_cat_db, l.publication_year as l_jaar_db
           from ${P}_groep g join ${P}_param p using (groep)
           left join public.editions c on c.id = g.c
           left join public.editions l on l.id = g.l loop
    if exists (select 1 from ${t('backup_editions')} b where b.groep = r.groep) then
      raise exception '% staat al in de back-up: al verwerkt. Eerst herstellen.', r.groep;
    end if;
    if exists (select 1 from public.edition_redirects x where x.old_edition_id = r.l) then
      raise exception '%: editie % heeft al een doorverwijzing.', r.groep, r.l;
    end if;
    if r.c_id is null then raise exception '%: container % bestaat niet.', r.groep, r.c; end if;
    if r.l_id is null then raise exception '%: limited editierij % bestaat niet.', r.groep, r.l; end if;
    if r.c_pub <> uitgever_id or r.l_pub <> uitgever_id then
      raise exception '%: editie % of % is niet van ${UITGEVER}.', r.groep, r.c, r.l;
    end if;
    if r.c_lim is distinct from false then raise exception '%: container % is limited.', r.groep, r.c; end if;
    if r.l_lim is distinct from true then raise exception '%: editie % is niet (meer) limited.', r.groep, r.l; end if;
    if r.l_cat_db is distinct from r.l_cat or r.l_jaar_db is distinct from r.l_jaar then
      raise exception '%: editie % heeft catalogusnummer % en jaar %, het csv zegt % en %.',
        r.groep, r.l, r.l_cat_db, r.l_jaar_db, r.l_cat, r.l_jaar;
    end if;

    -- dezelfde subedities als in het csv, allemaal limited
    if exists (
      (select s.id from public.sub_editions s where s.edition_id = r.l
       except select v.sub_edition_id from ${P}_sub v where v.groep = r.groep)
      union all
      (select v.sub_edition_id from ${P}_sub v where v.groep = r.groep
       except select s.id from public.sub_editions s where s.edition_id = r.l)
    ) then
      raise exception '%: de subedities van editie % verschillen van het csv.', r.groep, r.l;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.l and s.is_limited_edition is distinct from true) then
      raise exception '%: editie % heeft een niet-limited subeditie.', r.groep, r.l;
    end if;
    if not exists (select 1 from ${P}_sub v where v.groep = r.groep and v.sub_edition_id = r.notes_doel) then
      raise exception '%: notes-doel S% is geen subeditie van de groep.', r.groep, r.notes_doel;
    end if;

    -- een naam die al ingevuld is, niet overschrijven (de soort komt uit het csv: Eric heeft ze beslist)
    if exists (select 1 from ${P}_sub v join public.sub_editions s on s.id = v.sub_edition_id
               where v.groep = r.groep and nullif(trim(s.name), '') is not null and s.name <> v.name) then
      raise exception '%: de naam van een subeditie is al anders ingevuld dan het voorstel.', r.groep;
    end if;

    -- zelfde werken op L en C
    if exists (
      (select w.work_id from public.work_editions w where w.edition_id = r.l
       except select w.work_id from public.work_editions w where w.edition_id = r.c)
      union all
      (select w.work_id from public.work_editions w where w.edition_id = r.c
       except select w.work_id from public.work_editions w where w.edition_id = r.l)
    ) then
      raise exception '%: editie % en % hebben niet dezelfde werken.', r.groep, r.c, r.l;
    end if;

    -- de eigen foto's van L zijn precies die uit het csv, en elk doel is een subeditie van L
    if exists (
      (select ph.id from public.photos ph where ph.edition_id = r.l
       except select f.photo_id from ${P}_foto f where f.groep = r.groep)
      union all
      (select f.photo_id from ${P}_foto f where f.groep = r.groep
       except select ph.id from public.photos ph where ph.edition_id = r.l and ph.sub_edition_id is null)
    ) then
      raise exception '%: de eigen foto''s van editie % verschillen van het csv.', r.groep, r.l;
    end if;
    if exists (select 1 from ${P}_foto f where f.groep = r.groep
               and not exists (select 1 from public.sub_editions s where s.id = f.doel and s.edition_id = r.l)) then
      raise exception '%: een fotodoel is geen subeditie van editie %.', r.groep, r.l;
    end if;

    -- de bijdragers voor C staan op L
    if exists (select 1 from ${P}_bijdrager b where b.groep = r.groep
               and not exists (select 1 from public.edition_contributors ec
                               where ec.edition_id = r.l and ec.contributor_id = b.contributor_id and ec.role::text = b.role)) then
      raise exception '%: een bijdrager uit het csv staat niet op editie %.', r.groep, r.l;
    end if;
  end loop;

  -- Geen andere tabel verwijst naar L (behalve de tabellen die dit script zelf afhandelt)
  for fk in
    select kcu.table_schema, kcu.table_name, kcu.column_name
    from information_schema.referential_constraints rc
    join information_schema.key_column_usage kcu
      on kcu.constraint_schema = rc.constraint_schema and kcu.constraint_name = rc.constraint_name
    join information_schema.constraint_column_usage ccu
      on ccu.constraint_schema = rc.unique_constraint_schema and ccu.constraint_name = rc.unique_constraint_name
    where ccu.table_schema = 'public' and ccu.table_name = 'editions' and ccu.column_name = 'id'
      and (kcu.table_schema, kcu.table_name, kcu.column_name) not in (
        ('public', 'sub_editions', 'edition_id'), ('public', 'photos', 'edition_id'),
        ('public', 'work_editions', 'edition_id'), ('public', 'edition_contributors', 'edition_id'),
        ('public', 'edition_redirects', 'new_edition_id'))
  loop
    execute format('select count(*) from %I.%I x join ${P}_groep g on g.l = x.%I join ${P}_param p using (groep)',
                   fk.table_schema, fk.table_name, fk.column_name) into n;
    if n > 0 then
      raise exception '%.% verwijst nog naar % limited editierij(en) in deze portie.', fk.table_name, fk.column_name, n;
    end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 5. De betrokken rijen, eenmaal bepaald, en de back-up
-- -----------------------------------------------------------------------------------------------------
create temp table ${P}_g on commit drop as
select g.groep, g.c, g.l from ${P}_groep g join ${P}_param p using (groep);

-- subedities van C en van L (van = waar ze vandaan komen)
create temp table ${P}_s on commit drop as
select g.groep, s.id as sub_edition_id, 'C' as van from ${P}_g g join public.sub_editions s on s.edition_id = g.c
union all
select g.groep, s.id, 'L' from ${P}_g g join public.sub_editions s on s.edition_id = g.l;

-- foto's van C, L en al hun subedities (gewone joins met union all, geen "or")
create temp table ${P}_ph on commit drop as
select distinct x.photo_id, x.groep
from (
  select ph.id as photo_id, g.groep from ${P}_g g join public.photos ph on ph.edition_id = g.c
  union all
  select ph.id, g.groep from ${P}_g g join public.photos ph on ph.edition_id = g.l
  union all
  select ph.id, s.groep from ${P}_s s join public.photos ph on ph.sub_edition_id = s.sub_edition_id
) x;

insert into ${t('backup_editions')}
  select now(), g.groep, 'C', e from public.editions e join ${P}_g g on g.c = e.id
  union all
  select now(), g.groep, 'L', e from public.editions e join ${P}_g g on g.l = e.id;
insert into ${t('backup_sub_editions')}
  select now(), x.groep, s from public.sub_editions s join ${P}_s x on x.sub_edition_id = s.id;
insert into ${t('backup_photos')}
  select now(), x.groep, ph from public.photos ph join ${P}_ph x on x.photo_id = ph.id;
insert into ${t('backup_work_editions')}
  select now(), g.groep, w from public.work_editions w join ${P}_g g on g.c = w.edition_id
  union all
  select now(), g.groep, w from public.work_editions w join ${P}_g g on g.l = w.edition_id;
insert into ${t('backup_edition_contributors')}
  select now(), g.groep, ec from public.edition_contributors ec join ${P}_g g on g.c = ec.edition_id
  union all
  select now(), g.groep, ec from public.edition_contributors ec join ${P}_g g on g.l = ec.edition_id;

-- -----------------------------------------------------------------------------------------------------
-- 6. Stand vóór de wijziging, en wat er na de wijziging moet staan
-- -----------------------------------------------------------------------------------------------------
create temp table ${P}_voor on commit drop as
${standQuery()};

create temp table ${P}_tel_voor on commit drop as
${telQuery()};

-- eigenaars met een hoofdfoto vooraf (L niet: die verdwijnt)
create temp table ${P}_hoofd_voor on commit drop as
select distinct x.groep, ph.edition_id, ph.sub_edition_id
from ${P}_ph x join public.photos ph on ph.id = x.photo_id
join ${P}_g g on g.groep = x.groep
where ph.is_main and ph.edition_id is distinct from g.l;

-- Subedities van L: alles wat na de wijziging moet staan. Lege velden ("" telt als leeg) worden aangevuld uit L.
create temp table ${P}_doel_sub on commit drop as
select v.groep, s.id, g.c as edition_id, ls.id as limited_state_id, v.name,
  coalesce(nullif(trim(s.pages_description), ''), nullif(trim(l.pages_description), ''), s.pages_description) as pages_description,
  coalesce(nullif(trim(s.printer), ''), nullif(trim(l.printer), ''), s.printer) as printer,
  coalesce(nullif(trim(s.binder), ''), nullif(trim(l.binder), ''), s.binder) as binder,
  coalesce(nullif(trim(s.publisher_url), ''), nullif(trim(l.publisher_url), ''), s.publisher_url) as publisher_url,
  case when s.id = g.notes_doel then coalesce(nullif(trim(s.notes), ''), nullif(trim(l.notes), ''), s.notes)
       else s.notes end as notes,
  case when l.publication_year is distinct from c.publication_year then coalesce(s.publication_year, l.publication_year)
       else s.publication_year end as publication_year
from ${P}_sub v
join ${P}_groep g on g.groep = v.groep
join ${P}_param p on p.groep = v.groep
join public.sub_editions s on s.id = v.sub_edition_id
join public.editions l on l.id = g.l
join public.editions c on c.id = g.c
join public.limited_states ls on ls.name = v.state;

create temp table ${P}_doel_foto on commit drop as
select f.groep, f.photo_id as id, null::int as edition_id, f.doel as sub_edition_id, false as is_main
from ${P}_foto f join ${P}_param p using (groep);

-- -----------------------------------------------------------------------------------------------------
-- 7. De wijzigingen
-- -----------------------------------------------------------------------------------------------------

-- 7a. Subedities: naar C, soort en naam, velden van L
update public.sub_editions s
set edition_id = d.edition_id,
    is_limited_edition = true,
    limited_state_id = d.limited_state_id,
    name = d.name,
    pages_description = d.pages_description,
    printer = d.printer,
    binder = d.binder,
    publisher_url = d.publisher_url,
    notes = d.notes,
    publication_year = d.publication_year
from ${P}_doel_sub d
where s.id = d.id;

-- 7b. Foto's op L zelf naar de Numbered; nooit als hoofdfoto
update public.photos ph
set edition_id = d.edition_id,
    sub_edition_id = d.sub_edition_id,
    is_main = d.is_main
from ${P}_doel_foto d
where ph.id = d.id;

-- 7c. C aanvullen: taal (alleen als leeg)
update public.editions c
set language = g.taal
from ${P}_groep g
join ${P}_param p using (groep)
where c.id = g.c and g.taal is not null and nullif(trim(c.language), '') is null;

-- 7d. Bijdragers die aan beide uitgaven meewerkten: van L naar C (rol zoals op L)
insert into public.edition_contributors (edition_id, contributor_id, role)
select g.c, ec.contributor_id, ec.role
from ${P}_bijdrager b
join ${P}_groep g on g.groep = b.groep
join ${P}_param p on p.groep = b.groep
join public.edition_contributors ec on ec.edition_id = g.l and ec.contributor_id = b.contributor_id and ec.role::text = b.role
where not exists (select 1 from public.edition_contributors x
                  where x.edition_id = g.c and x.contributor_id = ec.contributor_id and x.role = ec.role);

-- 7e. Doorverwijzing L → C
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
select g.l, g.c, l.catalogue_number::text, 'Folio patroon B: ' || g.groep
from ${P}_g g join public.editions l on l.id = g.l;

-- 7f. L opheffen: koppelingen, dan de rij zelf
delete from public.work_editions w using ${P}_g g where w.edition_id = g.l;
delete from public.edition_contributors ec using ${P}_g g where ec.edition_id = g.l;
delete from public.editions e using ${P}_g g where e.id = g.l;

-- -----------------------------------------------------------------------------------------------------
-- 8. Stand na de wijziging, rapport (voor en na) en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table ${P}_na on commit drop as
${standQuery()};

create temp table ${P}_tel_na on commit drop as
${telQuery()};

-- 8a. De stand voor en na (ter info)
insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', coalesce(v.groep, n.groep), coalesce(v.nr, n.nr), coalesce(v.onderdeel, n.onderdeel),
       v.waarde, n.waarde, true
from ${P}_voor v
full join ${P}_na n on n.groep = v.groep and n.onderdeel = v.onderdeel;

-- 8b. Controles per groep (ok = false houdt de commit tegen)
insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', v.groep, c.nr, c.onderdeel, c.voor, c.na, c.ok
from ${P}_tel_voor v
join ${P}_tel_na n using (groep)
cross join lateral (
  select 100 as nr, 'CONTROLE limited editierij opgeheven' as onderdeel,
         v.l_bestaat::text as voor, n.l_bestaat::text as na, v.l_bestaat and not n.l_bestaat as ok
  union all
  select 101, 'CONTROLE doorverwijzing L → C', v.doorverwijzing::text, n.doorverwijzing::text, n.doorverwijzing = 1
  union all
  select 102, 'CONTROLE subedities op C = vooraf C + L', v.subs_c || ' + ' || v.subs_l, n.subs_c || ' + ' || n.subs_l,
         n.subs_c = v.subs_c + v.subs_l and n.subs_l = 0
  union all
  select 103, 'CONTROLE foto''s: geen verloren, geen meer op L', v.fotos || ' (op L ' || v.fotos_l || ')', n.fotos || ' (op L ' || n.fotos_l || ')',
         n.fotos = v.fotos and n.fotos_l = 0
  union all
  select 104, 'CONTROLE werken: C gelijk, L leeg', v.we_c || ' / ' || v.we_l, n.we_c || ' / ' || n.we_l,
         n.we_c = v.we_c and n.we_l = 0
  union all
  select 105, 'CONTROLE bijdragers: C + toegevoegd, L leeg', v.ec_c || ' / ' || v.ec_l, n.ec_c || ' / ' || n.ec_l,
         n.ec_l = 0 and n.ec_c = v.ec_c + (select count(*) from ${P}_bijdrager b
                                           where b.groep = v.groep
                                             and not exists (select 1 from ${t('backup_edition_contributors')} x
                                                             join ${P}_g g on g.groep = x.groep
                                                             where x.groep = v.groep and (x.r).edition_id = g.c
                                                               and (x.r).contributor_id = b.contributor_id and (x.r).role::text = b.role))
  union all
  select 106, 'CONTROLE catalogusnummers gelijk (op dat van L na, dat staat in edition_redirects)',
         v.cats_zonder_l || ' | L ' || coalesce(v.cat_l, '-'), n.cats_zonder_l || ' | L ' || coalesce(n.cat_l, '-'),
         n.cats_zonder_l is not distinct from v.cats_zonder_l and n.cat_l is null
) c;

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', g.groep, 107, 'CONTROLE subedities volgen het voorstel (velden, soort, naam, jaar, notes)', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from ${P}_g g
left join (
  select d.groep, count(*) as n
  from ${P}_doel_sub d join public.sub_editions s on s.id = d.id
  where (s.edition_id, s.is_limited_edition, s.limited_state_id, s.name, s.pages_description, s.printer, s.binder,
         s.publisher_url, s.notes, s.publication_year)
        is distinct from
        (d.edition_id, true, d.limited_state_id, d.name, d.pages_description, d.printer, d.binder,
         d.publisher_url, d.notes, d.publication_year)
  group by d.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 108, 'CONTROLE notes-doel heeft notes', null,
       'S' || gr.notes_doel || ': ' || coalesce(length(s.notes) || ' tekens', 'leeg'), s.notes is not null
from ${P}_g g join ${P}_groep gr using (groep) join public.sub_editions s on s.id = gr.notes_doel
union all
select now(), 'correctie', g.groep, 109, 'CONTROLE foto''s van L staan op hun doel, geen hoofdfoto', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from ${P}_g g
left join (
  select d.groep, count(*) as n from ${P}_doel_foto d join public.photos ph on ph.id = d.id
  where (ph.edition_id, ph.sub_edition_id, ph.is_main) is distinct from (d.edition_id, d.sub_edition_id, d.is_main)
  group by d.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 110, 'CONTROLE hoogstens één hoofdfoto per eigenaar', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from ${P}_g g
left join (
  select groep, count(*) as n from (
    select x.groep, ph.edition_id, ph.sub_edition_id from ${P}_ph x join public.photos ph on ph.id = x.photo_id
    where ph.is_main group by 1, 2, 3 having count(*) > 1) y
  group by groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 111, 'CONTROLE wie vooraf een hoofdfoto had, heeft er nog een', null, coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from ${P}_g g
left join (
  select h.groep, count(*) as n from ${P}_hoofd_voor h
  where not exists (select 1 from ${P}_ph x join public.photos ph on ph.id = x.photo_id
                    where x.groep = h.groep and ph.is_main
                      and ph.edition_id is not distinct from h.edition_id and ph.sub_edition_id is not distinct from h.sub_edition_id)
  group by h.groep
) x on x.groep = g.groep
union all
select now(), 'correctie', g.groep, 112, 'CONTROLE taal van C', null, coalesce(c.language, 'leeg'),
       gr.taal is null or c.language is not distinct from gr.taal or nullif(trim(b_taal.taal), '') is not null
from ${P}_g g join ${P}_groep gr using (groep) join public.editions c on c.id = g.c
left join lateral (select (b.r).language as taal from ${t('backup_editions')} b
                   where b.groep = g.groep and b.rol = 'C') b_taal on true
union all
-- ter info: foto's van L met dezelfde bron als een foto die al op het doel stond (mogelijk dubbel; niets weggegooid)
select now(), 'correctie', g.groep, 120, 'ter info: mogelijk dubbele foto''s (zelfde bron als op het doel)', null,
       coalesce(x.tekst, 'geen'), true
from ${P}_g g
left join (
  select d.groep, string_agg(d.id || ' ~ ' || o.id, ', ' order by d.id, o.id) as tekst
  from ${P}_doel_foto d
  join public.photos ph on ph.id = d.id
  join public.photos o on o.sub_edition_id = d.sub_edition_id and o.id <> d.id and o.source = ph.source
  where not exists (select 1 from ${P}_doel_foto d2 where d2.id = o.id)
  group by d.groep
) x on x.groep = g.groep;

-- 8c. Over alles heen
insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'correctie', 'ALLE', 900, 'CONTROLE foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x
union all
select now(), 'correctie', 'ALLE', 901, 'CONTROLE doorverwijzingen naar een editie die niet bestaat', null, x.n::text, x.n = 0
from (select count(*) as n from public.edition_redirects r
      where not exists (select 1 from public.editions e where e.id = r.new_edition_id)) x
union all
select now(), 'correctie', 'ALLE', 902, 'CONTROLE doorverwijzingen vanaf een editie die nog bestaat', null, x.n::text, x.n = 0
from (select count(*) as n from public.edition_redirects r
      join public.editions e on e.id = r.old_edition_id) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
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
  select string_agg(groep || ' | ' || onderdeel || case when nr >= 100 then case when ok then '  ok' else '  FOUT' end else '' end
                    || E'\\n    voor: ' || coalesce(voor, '-') || E'\\n    na:   ' || coalesce(na, '-'),
                    E'\\n' order by groep, nr, onderdeel)
  into rapport
  from ${t('rapport')} where run_at = now() and script = 'correctie';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from ${t('rapport')}
-- where script = 'correctie' and run_at = (select max(run_at) from ${t('rapport')} where script = 'correctie')
-- order by groep, nr, onderdeel;
`;
}

// ------------------------------------------------------------------------------------------------
// Herstelscript (alle porties; ze delen dezelfde back-uptabellen)
// ------------------------------------------------------------------------------------------------
export function herstelSqlB(groepen, { bestand = 'folio' } = {}) {
  const voorbeeld = groepen.find((g) => g.proef) ?? groepen[0];
  // Velden die het correctiescript wijzigt
  const SUB = ['edition_id', 'is_limited_edition', 'limited_state_id', 'name', 'pages_description', 'printer', 'binder', 'publisher_url', 'notes', 'publication_year'];
  const FOTO = ['edition_id', 'sub_edition_id', 'is_main'];
  const rij = (alias, cols) => `(${cols.map((c) => `${alias}.${c}`).join(', ')})`;
  const bRij = (cols) => `(${cols.map((c) => `(b.r).${c}`).join(', ')})`;
  const afwijkend = {
    subs: `(select count(*) from ${t('backup_sub_editions')} b join public.sub_editions s on s.id = (b.r).id
     where b.groep = h.groep and ${rij('s', SUB)} is distinct from ${bRij(SUB)})`,
    fotos: `(select count(*) from ${t('backup_photos')} b join public.photos ph on ph.id = (b.r).id
     where b.groep = h.groep and ${rij('ph', FOTO)} is distinct from ${bRij(FOTO)})`,
    taal: `(select count(*) from ${t('backup_editions')} b join public.editions e on e.id = (b.r).id
     where b.groep = h.groep and b.rol = 'C' and e.language is distinct from (b.r).language)`,
    l: `(select count(*) from ${t('backup_editions')} b
     where b.groep = h.groep and b.rol = 'L' and not exists (select 1 from public.editions e where e.id = (b.r).id))`,
    we: `(select count(*) from ${t('backup_work_editions')} b
     where b.groep = h.groep and not exists (select 1 from public.work_editions w where w.id = (b.r).id))`,
    ec: `((select count(*) from public.edition_contributors ec where ec.edition_id in (h.c, h.l))
     - (select count(*) from ${t('backup_edition_contributors')} b where b.groep = h.groep))`,
    redirect: `(select count(*) from public.edition_redirects r where r.old_edition_id = h.l)`,
  };

  return `-- =====================================================================================================
-- Herstel ${UITGEVER}, patroon B: zet groepen terug uit de back-uptabellen van datacorrectie-${bestand}-NN.sql
-- (alle porties delen dezelfde back-uptabellen). Gegenereerd door scripts/genereer-patroon-b.mjs.
--
-- Per groep:
--   - de limited editierij L komt terug met hetzelfde id en al haar velden (de hele rij uit de back-up),
--     met haar werk- en bijdragerkoppelingen;
--   - de subedities gaan terug naar L met hun oude velden (${SUB.slice(0, 3).join(', ')}, ...);
--   - de foto's krijgen hun oude eigenaar en is_main terug;
--   - C krijgt zijn oude taal terug; toegevoegde bijdragers verdwijnen van C;
--   - de doorverwijzing van L verdwijnt.
-- Daarna verdwijnen de back-uprijen van die groepen, zodat het correctiescript ze opnieuw kan verwerken.
-- Het rapport (datacorrectie_${P}_rapport) blijft staan.
--
-- Gebruik: zoals het correctiescript. Eerst blok A (droogloop), dan blok B (commit).
-- Standaard herstelt het script ALLE groepen in de back-up; beperk dat in blok 1 als het om één groep gaat.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen
-- -----------------------------------------------------------------------------------------------------
create temp table herstel_param on commit drop as
select distinct groep from ${t('backup_editions')};
-- Alleen bepaalde groepen, bv. alleen ${voorbeeld.groep}: haal de volgende regel uit commentaar.
-- delete from herstel_param where groep not in ('${voorbeeld.groep}');

create temp table herstel_groep on commit drop as
select b.groep,
       max((b.r).id) filter (where b.rol = 'C') as c,
       max((b.r).id) filter (where b.rol = 'L') as l
from ${t('backup_editions')} b join herstel_param p using (groep)
group by b.groep;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare n int;
begin
  if not exists (select 1 from herstel_groep) then
    raise exception 'Niets te herstellen: de back-up is leeg (of blok 1 laat niets over).';
  end if;
  select count(*) into n from herstel_groep where c is null or l is null;
  if n > 0 then raise exception '% groepen hebben geen C of geen L in de back-up.', n; end if;
  select count(*) into n from (select groep from ${t('backup_editions')} b join herstel_param using (groep)
                               group by groep, rol having count(*) > 1) x;
  if n > 0 then raise exception '% groepen staan meer dan één keer in de back-up.', n; end if;

  select count(*) into n from herstel_groep h join public.editions e on e.id = h.l;
  if n > 0 then raise exception '% limited editierijen bestaan nog: die groepen zijn niet (meer) verwerkt.', n; end if;
  select count(*) into n from herstel_groep h where not exists (select 1 from public.editions e where e.id = h.c);
  if n > 0 then raise exception '% containers bestaan niet meer.', n; end if;
  select count(*) into n from ${t('backup_sub_editions')} b join herstel_param using (groep)
  where not exists (select 1 from public.sub_editions s where s.id = (b.r).id);
  if n > 0 then raise exception '% subedities uit de back-up bestaan niet meer.', n; end if;
  select count(*) into n from ${t('backup_photos')} b join herstel_param using (groep)
  where not exists (select 1 from public.photos ph where ph.id = (b.r).id);
  if n > 0 then raise exception '% foto''s uit de back-up bestaan niet meer.', n; end if;
end $$;

create temp table herstel_voor on commit drop as
select h.groep,
  ${afwijkend.l} as l,
  ${afwijkend.subs} as subs,
  ${afwijkend.fotos} as fotos,
  ${afwijkend.taal} as taal,
  ${afwijkend.we} as we,
  ${afwijkend.ec} as ec,
  ${afwijkend.redirect} as redirect
from herstel_groep h;

-- -----------------------------------------------------------------------------------------------------
-- 3. Terugzetten
-- -----------------------------------------------------------------------------------------------------
-- 3a. L terug met hetzelfde id (overriding system value: ook als editions.id een identity-kolom is)
insert into public.editions overriding system value
select (b.r).* from ${t('backup_editions')} b join herstel_param using (groep) where b.rol = 'L';

-- 3b. Koppelingen van L terug; bijdragers die aan C zijn toegevoegd weer weg
insert into public.work_editions overriding system value
select (b.r).* from ${t('backup_work_editions')} b join herstel_groep h using (groep) where (b.r).edition_id = h.l;

insert into public.edition_contributors
select (b.r).* from ${t('backup_edition_contributors')} b join herstel_groep h using (groep) where (b.r).edition_id = h.l;

delete from public.edition_contributors ec
using herstel_groep h
where ec.edition_id = h.c
  and not exists (select 1 from ${t('backup_edition_contributors')} b
                  where b.groep = h.groep and (b.r).edition_id = h.c
                    and (b.r).contributor_id = ec.contributor_id and (b.r).role = ec.role);

-- 3c. Subedities en foto's: hun oude velden
update public.sub_editions s
set ${SUB.map((c) => `${c} = (b.r).${c}`).join(',\n    ')}
from ${t('backup_sub_editions')} b
join herstel_param p using (groep)
where s.id = (b.r).id;

update public.photos ph
set ${FOTO.map((c) => `${c} = (b.r).${c}`).join(',\n    ')}
from ${t('backup_photos')} b
join herstel_param p using (groep)
where ph.id = (b.r).id;

-- 3d. C: oude taal; doorverwijzing weg
update public.editions e
set language = (b.r).language
from ${t('backup_editions')} b
join herstel_param p using (groep)
where b.rol = 'C' and e.id = (b.r).id;

delete from public.edition_redirects r using herstel_groep h where r.old_edition_id = h.l;

-- -----------------------------------------------------------------------------------------------------
-- 4. Rapport en controles achteraf: na het herstel wijkt niets meer af van de back-up
-- -----------------------------------------------------------------------------------------------------
create table if not exists ${t('rapport')} (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table ${t('rapport')} enable row level security;

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', h.groep, x.nr, x.onderdeel, x.voor::text, x.na::text, x.na = 0
from herstel_groep h
join herstel_voor v using (groep)
cross join lateral (
  select 1 as nr, 'limited editierij ontbreekt' as onderdeel, v.l as voor, ${afwijkend.l} as na
  union all
  select 2, 'subedities wijken af van de back-up', v.subs, ${afwijkend.subs}
  union all
  select 3, 'foto''s wijken af van de back-up', v.fotos, ${afwijkend.fotos}
  union all
  select 4, 'taal van C wijkt af van de back-up', v.taal, ${afwijkend.taal}
  union all
  select 5, 'werkkoppelingen ontbreken', v.we, ${afwijkend.we}
  union all
  select 6, 'bijdragers op C en L min die in de back-up', v.ec, ${afwijkend.ec}
  union all
  select 7, 'doorverwijzing van L', v.redirect, ${afwijkend.redirect}
) x;

insert into ${t('rapport')} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'ALLE', 900, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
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
delete from ${t('backup_photos')} b using herstel_param p where b.groep = p.groep;
delete from ${t('backup_sub_editions')} b using herstel_param p where b.groep = p.groep;
delete from ${t('backup_work_editions')} b using herstel_param p where b.groep = p.groep;
delete from ${t('backup_edition_contributors')} b using herstel_param p where b.groep = p.groep;
delete from ${t('backup_editions')} b using herstel_param p where b.groep = p.groep;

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
      porties: { type: 'string', default: String(MAX_GROEPEN_PER_RUN) },
      csv: { type: 'string', default: 'docs/design/datacorrectie-edities-voorstel.csv' },
      map: { type: 'string', default: 'docs/design' },
      ronde: { type: 'string', default: '1' },
      bestand: { type: 'string', default: 'folio' },
    },
  });
  if (!/^[a-z0-9-]+$/.test(a.bestand)) throw new Error('--bestand: kleine letters, cijfers en streepjes.');
  if (a.ronde !== '1' && a.bestand === 'folio') throw new Error('--ronde anders dan 1: geef ook --bestand (bv. folio-ronde2), anders worden de bestanden van ronde 1 overschreven.');
  const v = leesVoorstelB(parseCsv(fs.readFileSync(a.csv, 'utf8')), a.ronde);
  if (v.afgewezen.length) {
    throw new Error('Niet bruikbaar (csv aanvullen):\n' + v.afgewezen.map((g) => `  ${g.groep}: ${g.fouten.join('; ')}`).join('\n'));
  }
  const porties = verdeelPortiesB(v.groepen, Number(a.porties));
  const csvNaam = path.basename(a.csv);
  const geschreven = porties.map((pt, i) => {
    const nr = i + 1;
    const f = path.join(a.map, `datacorrectie-${a.bestand}-${String(nr).padStart(2, '0')}.sql`);
    fs.writeFileSync(f, correctieSqlB(pt.groepen, { csvNaam, bestand: a.bestand, portie: { nr, totaal: porties.length, proef: pt.proef } }));
    return `${f}: ${pt.groepen.map((g) => g.groep).join(', ')}${pt.proef ? ' (proef)' : ''}`;
  });
  const herstel = path.join(a.map, `datacorrectie-${a.bestand}-herstel.sql`);
  fs.writeFileSync(herstel, herstelSqlB(v.groepen, { bestand: a.bestand }));

  console.log(`${UITGEVER}: ${v.groepen.length} groepen (ronde ${a.ronde}) in ${porties.length} porties.`);
  for (const w of v.waarschuwingen) console.log('  let op: ' + w);
  console.log('  geschreven:\n    ' + [...geschreven, herstel].join('\n    '));
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
