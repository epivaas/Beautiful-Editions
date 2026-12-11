// Genereert docs/design/datacorrectie-folio-lettered.sql en -lettered-herstel.sql (Eric, 2026-12-11).
//
//   node scripts/genereer-lettered.mjs [--map docs/design]
//
// Twee Folio-facsimile's hebben één subeditie voor twee soorten exemplaren ("limited to 1750 numbered copies plus
// 25 lettered copies not for sale"). Per editie:
//   - de bestaande subeditie wordt de Numbered: soort Numbered, naam "Numbered Edition", oplage uit de notes;
//   - er komt een Lettered bij: soort Lettered, naam "Lettered Edition", oplage 25, catalogusnummer C.2,
//     label "25 lettered copies not for sale", sequence_number na de Numbered; geen fysieke velden (de Numbered
//     heeft er ook geen) en geen foto's (alle foto's blijven bij de Numbered);
//   - de editie wordt een container (patroon A): is_limited_edition false, oplage leeg (was al leeg).
// Deze twee groepen (FA-005, FA-007) staan daarom niet in de porties van patroon A (csv: ronde = lettered).
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { fileURLToPath } from 'node:url';

export const EDITIES = [
  { groep: 'FA-005', edition_id: 3010, cat: '1384', numbered: 6760, numbered_cat: '1384.1', oplage: 1750, lettered_cat: '1384.2' },
  { groep: 'FA-007', edition_id: 3048, cat: '1422', numbered: 6801, numbered_cat: '1422.1', oplage: 2750, lettered_cat: '1422.2' },
];
export const LETTERED = { oplage: 25, label: '25 lettered copies not for sale' };

const q = (s) => `'${String(s).replace(/'/g, "''")}'`;
const KOP = '-- =====================================================================================================';
const LIJN = '-- -----------------------------------------------------------------------------------------------------';

function controleer(edities) {
  if (!edities.length) throw new Error('Geen edities.');
  const nrs = new Set();
  for (const e of edities) {
    if (!/^\d+$/.test(e.cat)) throw new Error(`E${e.edition_id}: catalogusnummer ${e.cat} is geen heel getal.`);
    if (e.numbered_cat !== `${e.cat}.1` || e.lettered_cat !== `${e.cat}.2`) throw new Error(`E${e.edition_id}: nummers volgen C.1 / C.2 niet.`);
    if (nrs.has(e.lettered_cat)) throw new Error(`Nummer ${e.lettered_cat} dubbel in de lijst.`);
    nrs.add(e.lettered_cat);
  }
}

export function letteredSql(edities = EDITIES) {
  controleer(edities);
  return `${KOP}
-- Datacorrectie The Folio Society: Numbered en Lettered voor ${edities.length} facsimile's (${edities.map((e) => `${e.groep} E${e.edition_id}`).join(', ')}).
-- Gegenereerd door scripts/genereer-lettered.mjs. Niet met de hand aanpassen behalve blok 1.
--
-- Per editie: de bestaande subeditie wordt de Numbered (soort, naam, oplage uit de notes); er komt een Lettered bij
-- (oplage ${LETTERED.oplage}, catalogusnummer C.2, label "${LETTERED.label}"); de editie wordt een container
-- (is_limited_edition false, oplage leeg). Foto's blijven bij de Numbered. Los van de porties van patroon A.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/${edities[0].edition_id} (twee limited edition-kaarten, geen standard-kaart).
--   Terugzetten: datacorrectie-folio-lettered-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als een editie al in het logboek staat, niet bestaat of niet van
-- The Folio Society is, niet (meer) limited is, een oplage heeft, eigen foto's heeft, niet precies de verwachte ene
-- subeditie heeft (of die al een naam, soort, oplage of count_note heeft), of als C.2 al ergens bestaat.
${KOP}

begin;

${LIJN}
-- 1. Welke edities (schrap een regel om een editie over te slaan)
${LIJN}
create temp table fl_param (edition_id int primary key) on commit drop;
insert into fl_param (edition_id) values
${edities.map((e, i) => `  (${e.edition_id})${i < edities.length - 1 ? ',' : ';'}    -- ${e.groep}`).join('\n')}

${LIJN}
-- 2. Wat het script verwacht en maakt (niet aanpassen; genereer opnieuw)
${LIJN}
create temp table fl_editie (groep text, edition_id int primary key, cat text not null, numbered int not null,
                             numbered_cat text not null, oplage int not null, lettered_cat text not null) on commit drop;
insert into fl_editie values
${edities.map((e) => `  (${q(e.groep)}, ${e.edition_id}, ${q(e.cat)}, ${e.numbered}, ${q(e.numbered_cat)}, ${e.oplage}, ${q(e.lettered_cat)})`).join(',\n')};

${LIJN}
-- 3. Logboek (het herstelscript leest het), back-ups en rapport. RLS aan zonder policies.
${LIJN}
create table if not exists public.datacorrectie_fs_lettered (
  run_at timestamptz not null, edition_id int not null, numbered int not null, lettered int not null
);
create table if not exists public.datacorrectie_fs_backup_editions as
  select now() as backup_at, ''::text as groep, ''::text as rol, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_backup_sub_editions as
  select now() as backup_at, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_lettered enable row level security;
alter table public.datacorrectie_fs_backup_editions enable row level security;
alter table public.datacorrectie_fs_backup_sub_editions enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

${LIJN}
-- 4. Controles vooraf
${LIJN}
do $$
declare
  r record;
  uitgever_id int;
begin
  if not exists (select 1 from fl_param) then raise exception 'Geen edities in blok 1.'; end if;
  if exists (select 1 from fl_param p where not exists (select 1 from fl_editie v where v.edition_id = p.edition_id)) then
    raise exception 'Een editie in blok 1 staat niet in blok 2.';
  end if;
  select id into uitgever_id from public.publishers where trim(name) = 'The Folio Society';
  if uitgever_id is null then raise exception 'Uitgever The Folio Society niet gevonden.'; end if;
  for r in select distinct n from (values ('Numbered'), ('Lettered')) t(n)
           where (select count(*) from public.limited_states ls where ls.name = t.n) <> 1 loop
    raise exception 'Soort "%" staat niet precies één keer in limited_states.', r.n;
  end loop;

  for r in select v.*, e.id as e_id, e.publisher_id, e.is_limited_edition, e.limited_edition_count,
                  trim(e.catalogue_number::text) as cat_db
           from fl_editie v join fl_param p using (edition_id)
           left join public.editions e on e.id = v.edition_id loop
    if exists (select 1 from public.datacorrectie_fs_lettered x where x.edition_id = r.edition_id) then
      raise exception 'E% staat al in het logboek: al verwerkt. Eerst herstellen.', r.edition_id;
    end if;
    if r.e_id is null then raise exception 'E% bestaat niet.', r.edition_id; end if;
    if r.publisher_id <> uitgever_id then raise exception 'E% is niet van The Folio Society.', r.edition_id; end if;
    if r.is_limited_edition is distinct from true then raise exception 'E% is niet (meer) limited.', r.edition_id; end if;
    if r.limited_edition_count is not null then raise exception 'E% heeft een oplage (%).', r.edition_id, r.limited_edition_count; end if;
    if r.cat_db is distinct from r.cat then raise exception 'E% heeft catalogusnummer %, verwacht %.', r.edition_id, r.cat_db, r.cat; end if;
    if exists (select 1 from public.photos ph where ph.edition_id = r.edition_id and ph.sub_edition_id is null) then
      raise exception 'E% heeft eigen foto''s.', r.edition_id;
    end if;
    if (select count(*) from public.sub_editions s where s.edition_id = r.edition_id) <> 1
       or not exists (select 1 from public.sub_editions s where s.id = r.numbered and s.edition_id = r.edition_id
                      and s.is_limited_edition and trim(s.catalogue_number::text) = r.numbered_cat
                      and s.limited_state_id is null and s.name is null and s.count_note is null
                      and s.limited_edition_count is null) then
      raise exception 'E%: niet precies de ene verwachte subeditie S% (leeg: soort, naam, oplage, count_note).', r.edition_id, r.numbered;
    end if;
    if exists (select 1 from public.sub_editions s where trim(s.catalogue_number::text) = r.lettered_cat)
       or exists (select 1 from public.editions e where trim(e.catalogue_number::text) = r.lettered_cat) then
      raise exception 'E%: catalogusnummer % bestaat al.', r.edition_id, r.lettered_cat;
    end if;
  end loop;
end $$;

${LIJN}
-- 5. Back-up en stand vooraf
${LIJN}
insert into public.datacorrectie_fs_backup_editions (backup_at, groep, rol, r)
select now(), 'E' || e.id, 'lettered', e from public.editions e join fl_param p on p.edition_id = e.id;
insert into public.datacorrectie_fs_backup_sub_editions (backup_at, groep, r)
select now(), 'E' || v.edition_id, s from public.sub_editions s join fl_editie v on v.numbered = s.id join fl_param p on p.edition_id = v.edition_id;

create temp table fl_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.photos) as fotos;
create temp table fl_fotos_voor on commit drop as
select v.edition_id, (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered) as n
from fl_editie v join fl_param p using (edition_id);

${LIJN}
-- 6. De wijzigingen
${LIJN}
update public.sub_editions s
set limited_state_id = (select id from public.limited_states where name = 'Numbered'),
    name = 'Numbered Edition',
    limited_edition_count = v.oplage
from fl_editie v join fl_param p using (edition_id)
where s.id = v.numbered;

create temp table fl_nieuw (edition_id int, sub_edition_id int) on commit drop;
with nieuw as (
  insert into public.sub_editions
    (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, catalogue_number, impression_label, sequence_number)
  select v.edition_id, true, (select id from public.limited_states where name = 'Lettered'), 'Lettered Edition',
         ${LETTERED.oplage}, v.lettered_cat, ${q(LETTERED.label)}, coalesce(s.sequence_number, 1) + 1
  from fl_editie v join fl_param p using (edition_id) join public.sub_editions s on s.id = v.numbered
  returning id, edition_id
)
insert into fl_nieuw select edition_id, id from nieuw;

insert into public.datacorrectie_fs_lettered (run_at, edition_id, numbered, lettered)
select now(), n.edition_id, v.numbered, n.sub_edition_id from fl_nieuw n join fl_editie v using (edition_id);

update public.editions e
set is_limited_edition = false, limited_edition_count = null
from fl_param p where e.id = p.edition_id;

${LIJN}
-- 7. Rapport en controles achteraf
${LIJN}
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'lettered', v.groep, 1, 'subedities (soort, naam, oplage, nummer)', null,
       (select string_agg('S' || s.id || ' ' || s.catalogue_number || ' ' || coalesce(ls.name, '-') || ' "' || coalesce(s.name, '-')
                          || '" ' || coalesce(s.limited_edition_count::text, '-'), '; ' order by s.sequence_number, s.id)
        from public.sub_editions s left join public.limited_states ls on ls.id = s.limited_state_id where s.edition_id = v.edition_id),
       true
from fl_editie v join fl_param p using (edition_id)
union all
select now(), 'lettered', v.groep, 101, 'CONTROLE editie is container (niet limited, oplage leeg)', null,
       e.is_limited_edition || ' / ' || coalesce(e.limited_edition_count::text, 'leeg'),
       e.is_limited_edition = false and e.limited_edition_count is null
from fl_editie v join fl_param p using (edition_id) join public.editions e on e.id = v.edition_id
union all
select now(), 'lettered', v.groep, 102, 'CONTROLE Numbered: soort, naam, oplage', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) as n from public.sub_editions s join public.limited_states ls on ls.id = s.limited_state_id
                    where s.id = v.numbered and s.edition_id = v.edition_id and ls.name = 'Numbered'
                      and s.name = 'Numbered Edition' and s.limited_edition_count = v.oplage and s.is_limited_edition) x
union all
select now(), 'lettered', v.groep, 103, 'CONTROLE precies één nieuwe Lettered met nummer C.2', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) as n from fl_nieuw n join public.sub_editions s on s.id = n.sub_edition_id
                    join public.limited_states ls on ls.id = s.limited_state_id
                    where n.edition_id = v.edition_id and s.edition_id = v.edition_id and ls.name = 'Lettered'
                      and s.name = 'Lettered Edition' and s.limited_edition_count = ${LETTERED.oplage} and s.is_limited_edition
                      and s.catalogue_number::text = v.lettered_cat and s.impression_label = ${q(LETTERED.label)}) x
union all
select now(), 'lettered', v.groep, 104, 'CONTROLE twee subedities, allebei limited', null, x.n::text, x.n = 2
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select count(*) filter (where s.is_limited_edition) as n from public.sub_editions s where s.edition_id = v.edition_id) x
union all
select now(), 'lettered', v.groep, 105, 'CONTROLE nummer C.2 komt maar één keer voor', null, x.n::text, x.n = 1
from fl_editie v join fl_param p using (edition_id)
cross join lateral (select (select count(*) from public.sub_editions s where trim(s.catalogue_number::text) = v.lettered_cat)
                         + (select count(*) from public.editions e where trim(e.catalogue_number::text) = v.lettered_cat) as n) x
union all
select now(), 'lettered', v.groep, 106, 'CONTROLE foto''s blijven bij de Numbered', f.n::text,
       (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered)::text,
       (select count(*) from public.photos ph where ph.sub_edition_id = v.numbered) = f.n
from fl_editie v join fl_fotos_voor f using (edition_id);

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'lettered', 'ALLE', 900, 'CONTROLE subedities in de hele database', t.subs::text,
       (select count(*) from public.sub_editions)::text,
       (select count(*) from public.sub_editions) = t.subs + (select count(*) from fl_param)
from fl_totaal_voor t
union all
select now(), 'lettered', 'ALLE', 901, 'CONTROLE foto''s ongewijzigd', t.fotos::text,
       (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos
from fl_totaal_voor t;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten; end if;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'lettered' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'lettered')
-- order by groep, nr;
`;
}

export function letteredHerstelSql() {
  return `${KOP}
-- Herstel van datacorrectie-folio-lettered.sql: verwijdert de Lettered uit het logboek en zet de Numbered en de editie
-- terug uit de back-up. Gegenereerd door scripts/genereer-lettered.mjs.
-- Stopt (alles teruggedraaid) als een Lettered intussen foto's heeft of als een andere tabel ernaar verwijst.
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
${KOP}

begin;

create temp table herstel_fl on commit drop as
select x.edition_id, x.numbered, x.lettered from public.datacorrectie_fs_lettered x;
-- delete from herstel_fl where edition_id <> 3010;   -- alleen deze editie herstellen

do $$
declare
  fk record;
  n int;
begin
  if not exists (select 1 from herstel_fl) then raise exception 'Niets te herstellen.'; end if;
  if exists (select 1 from public.photos ph join herstel_fl h on h.lettered = ph.sub_edition_id) then
    raise exception 'Een Lettered heeft intussen foto''s.';
  end if;
  if exists (select 1 from herstel_fl h where not exists (select 1 from public.datacorrectie_fs_backup_editions b
                                                          where b.groep = 'E' || h.edition_id and b.rol = 'lettered')
                                         or not exists (select 1 from public.datacorrectie_fs_backup_sub_editions b
                                                          where b.groep = 'E' || h.edition_id and (b.r).id = h.numbered)) then
    raise exception 'Back-up ontbreekt voor een editie.';
  end if;
  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I t join herstel_fl h on h.lettered = t.%I', fk.tabel, fk.kolom) into n;
    if n > 0 then raise exception 'Tabel % verwijst nog naar een Lettered.', fk.tabel; end if;
  end loop;
end $$;

delete from public.sub_editions s using herstel_fl h where s.id = h.lettered;

update public.sub_editions s
set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count
from herstel_fl h join public.datacorrectie_fs_backup_sub_editions b on b.groep = 'E' || h.edition_id and (b.r).id = h.numbered
where s.id = h.numbered;

update public.editions e
set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from herstel_fl h join public.datacorrectie_fs_backup_editions b on b.groep = 'E' || h.edition_id and b.rol = 'lettered'
where e.id = h.edition_id;

delete from public.datacorrectie_fs_backup_sub_editions b using herstel_fl h where b.groep = 'E' || h.edition_id and (b.r).id = h.numbered;
delete from public.datacorrectie_fs_backup_editions b using herstel_fl h where b.groep = 'E' || h.edition_id and b.rol = 'lettered';
delete from public.datacorrectie_fs_lettered x using herstel_fl h where x.edition_id = h.edition_id;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'lettered-herstel', 'E' || h.edition_id, 101, 'CONTROLE weer één subeditie, editie limited', null,
       x.n || ' / ' || e.is_limited_edition, x.n = 1 and e.is_limited_edition
from herstel_fl h join public.editions e on e.id = h.edition_id
cross join lateral (select count(*) as n from public.sub_editions s where s.edition_id = h.edition_id) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\\n') into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten; end if;
end $$;

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, '-') || case when ok then '  ok' else '  FOUT' end, E'\\n')
  into rapport from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok from public.datacorrectie_fs_rapport
-- where script = 'lettered-herstel' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'lettered-herstel');
`;
}

function main() {
  const { values: a } = parseArgs({ options: { map: { type: 'string', default: 'docs/design' } } });
  const f = path.join(a.map, 'datacorrectie-folio-lettered.sql');
  const h = path.join(a.map, 'datacorrectie-folio-lettered-herstel.sql');
  fs.writeFileSync(f, letteredSql());
  fs.writeFileSync(h, letteredHerstelSql());
  console.log(`The Folio Society: Numbered en Lettered voor ${EDITIES.length} edities.\n  geschreven:\n    ${f}\n    ${h}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); } catch (e) { console.error(e.message); process.exit(1); }
}
