// Genereert docs/design/datacorrectie-folio-first-printing.sql en -first-printing-herstel.sql:
// een "First printing" (niet-limited subeditie) voor de gewone Folio-edities die wel limited editions hebben maar
// geen printing. Los van de porties van patroon B. Ontwerp: voorstel-datacorrectie-edities.md §8.
//
//   node scripts/genereer-first-printing.mjs [--map docs/design]
//   node scripts/genereer-first-printing.mjs --edities 4175:2541:2025 --bestand 02
//     een volgende run voor andere edities (id:catalogusnummer:jaar, komma's ertussen); schrijft
//     datacorrectie-folio-first-printing-<bestand>.sql. Het herstelscript blijft één bestand: het leest het logboek
//     en dekt dus elke run.
//
// Per editie één nieuwe subeditie:
//   impression_label "First printing: {jaar van de editie}", publication_year leeg (zoals alle Folio-printings;
//   het jaar staat in het label), sequence_number 1, is_limited_edition false, catalogue_number C.1
//   (2458.0 → 2458.1, 2086 → 2086.1; nergens dubbel), binding_type, slipcase, dustjacket, clamshell,
//   size_dimensions en typeface gekopieerd van de editie, de rest leeg. De editie zelf verandert niet.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';

/** De 8 edities (Folio, ronde 1 van patroon B) en wat het script er vooraf van verwacht. */
export const EDITIES = [
  { edition_id: 3717, cat: '2086', jaar: 2017 },
  { edition_id: 4092, cat: '2458.0', jaar: 2024 },
  { edition_id: 4138, cat: '2503', jaar: 2025 },
  { edition_id: 4140, cat: '2505', jaar: 2025 },
  { edition_id: 4164, cat: '2530', jaar: 2025 },
  { edition_id: 4192, cat: '2559', jaar: 2026 },
  { edition_id: 4195, cat: '2562', jaar: 2026 },
  { edition_id: 4218, cat: '2586', jaar: 2026 },
];

/** Tweede run (2026-12-11): E4175, Nineteen Eighty-Four, na FS-020 (patroon B ronde 2). */
export const EDITIES_02 = [{ edition_id: 4175, cat: '2541', jaar: 2025 }];

/** Velden die de printing van de editie overneemt; al de rest blijft leeg. */
export const GEKOPIEERD = ['binding_type', 'slipcase', 'dustjacket', 'clamshell', 'size_dimensions', 'typeface'];

/** Catalogusnummer van de first printing: "2458.0" en "2458" worden "2458.1". Anders een fout. */
export function nummerC1(cat) {
  const m = /^(\d+)(?:\.0)?$/.exec(String(cat ?? '').trim());
  if (!m) throw new Error(`Catalogusnummer "${cat}" is geen C of C.0.`);
  return `${m[1]}.1`;
}

export function label(jaar) {
  if (!Number.isInteger(jaar)) throw new Error(`Geen jaar: ${jaar}`);
  return `First printing: ${jaar}`;
}

const q = (s) => `'${String(s).replace(/'/g, "''")}'`;

function controleer(edities) {
  if (!edities.length) throw new Error('Geen edities.');
  const ids = new Set(), nrs = new Set();
  for (const e of edities) {
    if (ids.has(e.edition_id)) throw new Error(`E${e.edition_id} staat twee keer in de lijst.`);
    ids.add(e.edition_id);
    const nr = nummerC1(e.cat);
    if (nrs.has(nr)) throw new Error(`Nummer ${nr} komt twee keer voor in de lijst.`);
    nrs.add(nr);
    label(e.jaar);
  }
}

const KOP = `-- =====================================================================================================`;
const LIJN = `-- -----------------------------------------------------------------------------------------------------`;

export function firstPrintingSql(edities = EDITIES, { herstel = 'datacorrectie-folio-first-printing-herstel.sql', vooraf = '' } = {}) {
  controleer(edities);
  const rijen = edities
    .map((e) => `  (${e.edition_id}, ${q(e.cat)}, ${e.jaar}, ${q(nummerC1(e.cat))}, ${q(label(e.jaar))})`)
    .join(',\n');
  const kopie = GEKOPIEERD.join(', ');
  const kopieE = GEKOPIEERD.map((f) => `e.${f}`).join(', ');
  const verschil = GEKOPIEERD.map((f) => `s.${f} is distinct from e.${f}`).join(' or ');

  return `${KOP}
-- Datacorrectie The Folio Society: een First printing voor ${edities.length} gewone edities die limited editions hebben maar
-- geen printing (voorstel-datacorrectie-edities.md §8). Los van de porties van patroon B.
-- Gegenereerd door scripts/genereer-first-printing.mjs. Niet met de hand aanpassen behalve blok 1.
--
-- Per editie komt er één niet-limited subeditie bij: label "First printing: {jaar van de editie}", jaar leeg (het jaar
-- staat in het label, zoals bij alle Folio-printings), sequence_number 1, catalogusnummer C.1 en de fysieke velden
-- van de editie (${GEKOPIEERD.join(', ')}); de rest blijft leeg. De editie zelf verandert niet.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: de editiepagina van een van de edities (Printings of the standard edition, 1 printing).
--   Terugzetten: ${herstel}.${vooraf ? `\n--   Vooraf nodig: ${vooraf}` : ''}
--
-- Het script stopt (alles teruggedraaid) als een editie:
--   - al in het logboek staat (al verwerkt), niet bestaat of niet van The Folio Society is;
--   - als limited gemarkeerd is, geen limited subeditie heeft of al een niet-limited subeditie heeft;
--   - een ander catalogusnummer of jaar heeft dan hieronder;
--   - of als het nieuwe nummer C.1 al ergens bestaat (editions of sub_editions), of een controle achteraf faalt.
${KOP}

begin;

${LIJN}
-- 1. Welke edities (de enige plek om in te vullen; schrap een regel om een editie over te slaan)
${LIJN}
create temp table fp_param (edition_id int primary key) on commit drop;
insert into fp_param (edition_id) values
${edities.map((e) => `  (${e.edition_id})`).join(',\n')}
;

${LIJN}
-- 2. Wat het script verwacht en maakt (niet aanpassen; genereer opnieuw)
${LIJN}
create temp table fp_editie (edition_id int primary key, cat text not null, jaar int not null, nieuw_nr text not null,
                             label text not null) on commit drop;
insert into fp_editie values
${rijen};

${LIJN}
-- 3. Logboek (het herstelscript leest het), back-up van de edities en het rapport. RLS aan zonder policies.
${LIJN}
create table if not exists public.datacorrectie_fs_first_printing (
  run_at timestamptz not null, edition_id int not null, sub_edition_id int not null, catalogue_number text not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_first_printing enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

${LIJN}
-- 4. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
${LIJN}
do $$
declare
  r record;
  uitgever_id int;
begin
  if not exists (select 1 from fp_param) then raise exception 'Geen edities in blok 1.'; end if;
  if exists (select 1 from fp_param p where not exists (select 1 from fp_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.catalogue_number::text as cat_db,
                  e.publication_year as jaar_db
           from fp_editie v join fp_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_first_printing x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from false then raise exception 'E% is als limited gemarkeerd.', r.edition_id; end if;
    if trim(r.cat_db) is distinct from r.cat or r.jaar_db is distinct from r.jaar then
      raise exception 'E% heeft catalogusnummer % en jaar %, verwacht % en %.', r.edition_id, r.cat_db, r.jaar_db, r.cat, r.jaar;
    end if;
    if not exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.is_limited_edition) then
      raise exception 'E% heeft geen limited subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where s.edition_id = r.edition_id and s.is_limited_edition is not true) then
      raise exception 'E% heeft al een niet-limited subeditie.', r.edition_id;
    end if;
    if exists (select 1 from public.sub_editions s where trim(s.catalogue_number::text) = r.nieuw_nr)
       or exists (select 1 from public.editions e where trim(e.catalogue_number::text) = r.nieuw_nr) then
      raise exception 'E%: catalogusnummer % bestaat al.', r.edition_id, r.nieuw_nr;
    end if;
  end loop;
end $$;

${LIJN}
-- 5. Back-up en stand vooraf
${LIJN}
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'first printing', e
from public.editions e join fp_param p on p.edition_id = e.id;

create temp table fp_voor on commit drop as
select p.edition_id,
  (select count(*) from public.sub_editions s where s.edition_id = p.edition_id) as subs,
  (select count(*) from public.sub_editions s where s.edition_id = p.edition_id and s.is_limited_edition) as limited
from fp_param p;

create temp table fp_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;

${LIJN}
-- 6. De wijziging: één First printing per editie
${LIJN}
create temp table fp_nieuw (edition_id int, sub_edition_id int) on commit drop;

with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, impression_label, sequence_number, catalogue_number, ${kopie})
  select e.id, false, v.label, 1, v.nieuw_nr, ${kopieE}
  from fp_editie v join fp_param p using (edition_id) join public.editions e on e.id = v.edition_id
  returning id, edition_id
)
insert into fp_nieuw (edition_id, sub_edition_id) select edition_id, id from nieuw;

insert into public.datacorrectie_fs_first_printing (run_at, edition_id, sub_edition_id, catalogue_number)
select now(), n.edition_id, n.sub_edition_id, v.nieuw_nr from fp_nieuw n join fp_editie v using (edition_id);

${LIJN}
-- 7. Rapport en controles achteraf
${LIJN}
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'first-printing', 'E' || v.edition_id, 1, 'subedities (limited / totaal)',
       f.limited || ' / ' || f.subs,
       (select count(*) filter (where s.is_limited_edition) || ' / ' || count(*) from public.sub_editions s where s.edition_id = v.edition_id),
       true
from fp_editie v join fp_voor f using (edition_id)
union all
select now(), 'first-printing', 'E' || v.edition_id, 2, 'nieuwe subeditie', null,
       coalesce((select string_agg('S' || s.id || ' ' || s.catalogue_number || ' "' || s.impression_label || '" '
                                   || coalesce(s.binding_type, '-') || ', ' || coalesce(s.size_dimensions, '-'), '; ')
                 from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id where n.edition_id = v.edition_id), 'geen'),
       true
from fp_editie v join fp_param p using (edition_id)
union all
select now(), 'first-printing', 'E' || v.edition_id, 101, 'CONTROLE precies één nieuwe niet-limited subeditie', null,
       x.n::text, x.n = 1
from fp_editie v join fp_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s
                    where s.edition_id = v.edition_id and s.is_limited_edition is not true) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 102, 'CONTROLE label, nummer, volgorde, jaar leeg, rest leeg', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 1
from fp_editie v join fp_param p using (edition_id)
left join lateral (
  select count(*) as n from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  where n.edition_id = v.edition_id and s.edition_id = v.edition_id
    and s.impression_label = v.label and s.catalogue_number::text = v.nieuw_nr and s.sequence_number = 1
    and s.is_limited_edition = false and s.publication_year is null
    and s.limited_state_id is null and s.name is null and s.limited_edition_count is null
    and s.pages_description is null and s.printer is null and s.binder is null and s.notes is null
    and s.isbn is null and s.publisher_url is null
) x on true
union all
select now(), 'first-printing', 'E' || v.edition_id, 103, 'CONTROLE fysieke velden gelijk aan de editie', null,
       coalesce(x.n, 0)::text, coalesce(x.n, 0) = 0
from fp_editie v join fp_param p using (edition_id)
left join lateral (
  select count(*) as n from fp_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
  join public.editions e on e.id = n.edition_id
  where n.edition_id = v.edition_id and (${verschil})
) x on true
union all
select now(), 'first-printing', 'E' || v.edition_id, 104, 'CONTROLE limited subedities ongewijzigd in aantal', null,
       x.n::text, x.n = f.limited
from fp_editie v join fp_voor f using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = v.edition_id and s.is_limited_edition) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 105, 'CONTROLE nummer C.1 komt maar één keer voor', null,
       x.n::text, x.n = 1
from fp_editie v join fp_param p using (edition_id)
cross join lateral (
  select (select count(*) from public.sub_editions s where trim(s.catalogue_number::text) = v.nieuw_nr)
       + (select count(*) from public.editions e where trim(e.catalogue_number::text) = v.nieuw_nr) as n
) x
union all
select now(), 'first-printing', 'E' || v.edition_id, 106, 'CONTROLE editie zelf ongewijzigd', null,
       case when x.gelijk then 'gelijk' else 'GEWIJZIGD' end, x.gelijk
from fp_editie v join fp_param p using (edition_id)
cross join lateral (
  select (b.r)::text = e::text as gelijk
  from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = v.edition_id
  where b.groep = 'E' || v.edition_id and b.rol = 'first printing'
  order by b.backup_at desc limit 1
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'first-printing', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from fp_param)
from fp_totaal_voor t
union all
select now(), 'first-printing', 'ALLE', 901, 'CONTROLE foto''s ongewijzigd', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from fp_totaal_voor t;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'first-printing' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'first-printing')
-- order by groep, nr;
`;
}

export function herstelSql() {
  return `${KOP}
-- Herstel van datacorrectie-folio-first-printing.sql: verwijdert de First printings uit het logboek
-- datacorrectie_fs_first_printing. Gegenereerd door scripts/genereer-first-printing.mjs.
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als een te verwijderen subeditie intussen foto's heeft, een ander label of
-- nummer kreeg, limited werd, of als een andere tabel ernaar verwijst. Wat er dan met die printing moet gebeuren,
-- beslist Eric eerst.
-- Standaard alle edities uit het logboek; om er één te herstellen: haal de delete-regel in blok 1 uit commentaar.
${KOP}

begin;

${LIJN}
-- 1. Welke edities
${LIJN}
create temp table herstel_param on commit drop as
select distinct edition_id from public.datacorrectie_fs_first_printing;
-- delete from herstel_param where edition_id <> 4092;   -- alleen deze editie herstellen

create temp table herstel_sub on commit drop as
select x.edition_id, x.sub_edition_id, x.catalogue_number
from public.datacorrectie_fs_first_printing x join herstel_param p using (edition_id);

${LIJN}
-- 2. Controles vooraf
${LIJN}
do $$
declare
  r record;
  fk record;
  n int;
begin
  if to_regclass('public.datacorrectie_fs_first_printing') is null then
    raise exception 'Geen logboek datacorrectie_fs_first_printing: er is niets te herstellen.';
  end if;
  if not exists (select 1 from herstel_sub) then raise exception 'Niets te herstellen.'; end if;
  for r in select h.*, s.id as s_id, s.edition_id as s_ed, s.is_limited_edition, s.impression_label,
                  s.catalogue_number::text as nr
           from herstel_sub h left join public.sub_editions s on s.id = h.sub_edition_id loop
    if r.s_id is null then raise exception 'S% bestaat niet meer.', r.sub_edition_id; end if;
    if r.s_ed <> r.edition_id or r.is_limited_edition is not false or r.nr is distinct from r.catalogue_number
       or r.impression_label not like 'First printing: %' then
      raise exception 'S% is intussen gewijzigd (editie, limited, nummer of label).', r.sub_edition_id;
    end if;
    if exists (select 1 from public.photos ph where ph.sub_edition_id = r.sub_edition_id) then
      raise exception 'S% heeft intussen foto''s.', r.sub_edition_id;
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
    execute format('select count(*) from public.%I t join herstel_sub h on h.sub_edition_id = t.%I', fk.tabel, fk.kolom) into n;
    if n > 0 then raise exception 'Tabel % verwijst nog naar een First printing.', fk.tabel; end if;
  end loop;
end $$;

${LIJN}
-- 3. Herstel
${LIJN}
delete from public.sub_editions s using herstel_sub h where s.id = h.sub_edition_id;
delete from public.datacorrectie_fs_first_printing x using herstel_sub h where x.sub_edition_id = h.sub_edition_id;
delete from public.datacorrectie_fs_backup_editions b using herstel_param p
where b.groep = 'E' || p.edition_id and b.rol = 'first printing';

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'first-printing-herstel', 'E' || p.edition_id, 101, 'CONTROLE geen niet-limited subeditie meer', null,
       x.n::text, x.n = 0
from herstel_param p
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = p.edition_id and s.is_limited_edition is not true) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing-herstel' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'first-printing-herstel'
--   and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'first-printing-herstel')
-- order by groep, nr;
`;
}

/** "4175:2541:2025,…" → [{ edition_id, cat, jaar }] */
export function leesEdities(tekst) {
  return tekst.split(',').map((x) => x.trim()).filter(Boolean).map((x) => {
    const [id, cat, jaar] = x.split(':');
    if (!/^\d+$/.test(id ?? '') || !cat || !/^\d{4}$/.test(jaar ?? '')) throw new Error(`--edities: "${x}" is geen id:catalogusnummer:jaar.`);
    return { edition_id: Number(id), cat, jaar: Number(jaar) };
  });
}

function main() {
  const { values: a } = parseArgs({
    options: { map: { type: 'string', default: 'docs/design' }, edities: { type: 'string' }, bestand: { type: 'string' }, vooraf: { type: 'string' } },
  });
  if (a.edities) {
    if (!a.bestand || !/^[a-z0-9-]+$/.test(a.bestand)) throw new Error('--edities: geef ook --bestand (bv. 02).');
    const f = path.join(a.map, `datacorrectie-folio-first-printing-${a.bestand}.sql`);
    const ed = leesEdities(a.edities);
    fs.writeFileSync(f, firstPrintingSql(ed, { vooraf: a.vooraf ?? '' }));
    console.log(`The Folio Society: First printing voor ${ed.length} editie(s).\n  geschreven:\n    ${f}`);
    return;
  }
  const f = path.join(a.map, 'datacorrectie-folio-first-printing.sql');
  const h = path.join(a.map, 'datacorrectie-folio-first-printing-herstel.sql');
  fs.writeFileSync(f, firstPrintingSql());
  fs.writeFileSync(h, herstelSql());
  console.log(`The Folio Society: First printing voor ${EDITIES.length} edities.\n  geschreven:\n    ${f}\n    ${h}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
