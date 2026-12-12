// Gedeelde SQL-generator voor kleine, exacte ingrepen in editions, sub_editions en photos (Folio ronde D en de
// Letterpress Shakespeare). Een portie is een lijst groepen; elke groep een lijst ingrepen met de waarde vooraf
// (uit een momentopname van de database) en de waarde erna:
//
//   { soort: 'editie', id, velden: { veld: { voor, na } }, verwacht: { veld: waarde } }
//   { soort: 'sub', id, velden: { veld: { voor, na } }, verwacht: { veld: waarde } }
//       na mag { nieuw: 'sleutel' } zijn (edition_id van een nieuwe editie uit dezelfde portie)
//   { soort: 'nieuweEditie', sleutel, velden: { veld: waarde }, werken: [work_id], bijdragers: [{ contributor_id, role }] }
//   { soort: 'nieuweSub', sleutel, velden: { veld: waarde } }          (edition_id mag { nieuw: 'sleutel' } zijn)
//   { soort: 'weg', id, verwacht: { veld: waarde } }                     (een subeditie verdwijnt; 0 foto's)
//   { soort: 'fotos', van, naar, ids: [photo_id], hoofd, hoofdNaar }     (eigen foto's van editie van → subeditie naar)
//       vanSub: true → van is een subeditie; zonderWoord: 'lettered' → stop als bron of bijschrift dat woord bevat
//   { soort: 'wegEditie', id, naar, oudNummer, reden, verwacht, werken: [work_id], bijdragers: [{ contributor_id, role }] }
//       (patroon B: de editie verdwijnt met haar werk- en bijdragerkoppelingen, edition_redirects id → naar; als laatste,
//       na het verhuizen van haar subedities en foto's)
//   { soort: 'bijdrager', edition_id, contributor_id, role }            (een bijdrager erbij)
//
// Het script: één transactie, controles vooraf (elke "voor" exact, nummers vrij, geen verwijzingen naar wat weggaat),
// back-up in eigen tabellen per ronde, de wijziging, controles achteraf (elke "na" exact, de rest van elke rij
// ongewijzigd, totalen), droogloop als standaard. Het herstelscript per portie zet alles terug uit de back-up.
import { sqlTekst } from './genereer-notes-opruimen-2.mjs';

export const KOP = '-- =====================================================================================================';
export const LIJN = '-- -----------------------------------------------------------------------------------------------------';
const NORM = (x) => `regexp_replace(trim(${x}::text), '\\.0$', '')`;

/** Een waarde als SQL-uitdrukking (tekst zonder letterlijke regeleinden). */
export function lit(v) {
  if (v === null || v === undefined) return 'null';
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'number') {
    if (!Number.isFinite(v)) throw new Error(`Getal ${v}?`);
    return String(v);
  }
  if (typeof v === 'string') return sqlTekst(v);
  throw new Error(`Waarde ${JSON.stringify(v)} kan niet in SQL.`);
}

/** Vergelijkbare tekstvorm van een waarde in SQL: null blijft null. */
const alsTekst = (v) => (v === null || v === undefined ? 'null::text' : `(${lit(v)})::text`);
/** Korte weergave in een foutmelding of rapport. */
export function kort(v) {
  if (v === null || v === undefined) return 'leeg';
  const s = String(v).replace(/\s+/g, ' ');
  return s.length > 60 ? `${s.slice(0, 57)}…` : s;
}
const msg = (s) => `'${String(s).replace(/'/g, "''")}'`;
const isNieuw = (v) => v !== null && typeof v === 'object' && typeof v.nieuw === 'string';
const tabelVan = (soort) => (['editie', 'nieuweEditie', 'wegEditie'].includes(soort) ? 'editions' : 'sub_editions');
const naam = (i) => `${i.soort === 'editie' ? 'E' : 'S'}${i.id}`;

export const tabellen = (ronde) => ({
  log: `public.datacorrectie_fs_${ronde}_log`,
  editions: `public.datacorrectie_fs_${ronde}_backup_editions`,
  subs: `public.datacorrectie_fs_${ronde}_backup_subs`,
  photos: `public.datacorrectie_fs_${ronde}_backup_photos`,
  werken: `public.datacorrectie_fs_${ronde}_backup_work_editions`,
  bijdragers: `public.datacorrectie_fs_${ronde}_backup_edition_contributors`,
  rapport: 'public.datacorrectie_fs_rapport',
});

/** Basiscontrole van een portie: elke ingreep volledig, sleutels en nummers uniek, nieuwe verwijzingen bestaan. */
export function controleerPortie(p) {
  if (!/^[a-z0-9]+$/.test(p.ronde)) throw new Error(`Ronde "${p.ronde}"?`);
  if (!/^\d\d$/.test(p.portie)) throw new Error(`Portie "${p.portie}"?`);
  if (!p.groepen.length) throw new Error('Geen groepen.');
  const sleutels = new Set(), rijen = new Set(), nrs = new Set();
  const nieuweEdities = new Set();
  for (const g of p.groepen) {
    if (!/^[A-Za-z0-9-]+$/.test(g.groep)) throw new Error(`Groep "${g.groep}"?`);
    for (const i of g.ingrepen) {
      if (i.soort === 'nieuweEditie') nieuweEdities.add(i.sleutel);
    }
  }
  for (const g of p.groepen) {
    for (const i of g.ingrepen) {
      if (['editie', 'sub', 'weg', 'wegEditie'].includes(i.soort)) {
        if (!Number.isInteger(i.id)) throw new Error(`${g.groep}: ${i.soort} zonder id.`);
        const k = `${tabelVan(i.soort)}:${i.id}`;
        if (rijen.has(k)) throw new Error(`${g.groep}: ${k} staat twee keer in de portie.`);
        rijen.add(k);
      }
      if (i.soort === 'editie' || i.soort === 'sub') {
        if (!Object.keys(i.velden ?? {}).length) throw new Error(`${g.groep}: ${naam(i)} verandert niets.`);
        for (const [veld, w] of Object.entries(i.velden)) {
          if (!('voor' in w) || !('na' in w)) throw new Error(`${g.groep}: ${naam(i)}.${veld} zonder voor of na.`);
          if (JSON.stringify(w.voor) === JSON.stringify(w.na)) throw new Error(`${g.groep}: ${naam(i)}.${veld} verandert niet.`);
          if (isNieuw(w.na) && !nieuweEdities.has(w.na.nieuw)) throw new Error(`${g.groep}: onbekende nieuwe editie ${w.na.nieuw}.`);
          if (veld === 'catalogue_number' || veld === 'id') throw new Error(`${g.groep}: ${veld} verandert hier nooit.`);
        }
      }
      if (i.soort === 'nieuweSub' || i.soort === 'nieuweEditie') {
        if (!i.sleutel || sleutels.has(i.sleutel)) throw new Error(`${g.groep}: sleutel ${i.sleutel} ontbreekt of is dubbel.`);
        sleutels.add(i.sleutel);
        if ('id' in i.velden) throw new Error(`${g.groep}: een nieuwe rij krijgt geen id.`);
      }
      if (i.soort === 'nieuweSub') {
        const ed = i.velden.edition_id;
        if (!(Number.isInteger(ed) || (isNieuw(ed) && nieuweEdities.has(ed.nieuw)))) throw new Error(`${g.groep}: ${i.sleutel} zonder editie.`);
        const nr = i.velden.catalogue_number;
        if (!nr) throw new Error(`${g.groep}: ${i.sleutel} zonder nummer.`);
        if (nrs.has(nr)) throw new Error(`Nummer ${nr} staat twee keer in de portie.`);
        nrs.add(nr);
      }
      if (i.soort === 'fotos') {
        if (!Number.isInteger(i.van) || !Number.isInteger(i.naar) || !i.ids.length) throw new Error(`${g.groep}: foto-ingreep onvolledig.`);
        if (i.zonderWoord !== undefined && !/^[a-z]+$/.test(i.zonderWoord)) throw new Error(`${g.groep}: zonderWoord "${i.zonderWoord}"?`);
      }
      if (i.soort === 'wegEditie') {
        if (!Number.isInteger(i.naar) || i.naar === i.id) throw new Error(`${g.groep}: E${i.id} zonder geldige doorverwijzing.`);
        if (!i.oudNummer || !i.reden) throw new Error(`${g.groep}: E${i.id} zonder oud nummer of reden.`);
        if (!Array.isArray(i.werken) || !Array.isArray(i.bijdragers)) throw new Error(`${g.groep}: E${i.id} zonder werken of bijdragers.`);
        if (!i.verwacht || !Object.keys(i.verwacht).length) throw new Error(`${g.groep}: E${i.id} zonder verwachting.`);
      }
      if (i.soort === 'bijdrager') {
        if (!Number.isInteger(i.edition_id) || !Number.isInteger(i.contributor_id) || !i.role) throw new Error(`${g.groep}: bijdrager onvolledig.`);
      }
      if (!['editie', 'sub', 'nieuweEditie', 'nieuweSub', 'weg', 'fotos', 'wegEditie', 'bijdrager'].includes(i.soort)) throw new Error(`Soort ${i.soort}?`);
    }
  }
}

const alle = (p, soort) => p.groepen.flatMap((g) => g.ingrepen.filter((i) => i.soort === soort).map((i) => ({ ...i, groep: g.groep })));

/** De waarde "na" als SQL; een nieuwe editie via de tijdelijke tabel (correctie) of het logboek (herstel). */
const naSql = (v, bron) => (isNieuw(v) ? `(select id from ${bron} where sleutel = ${msg(v.nieuw)})` : lit(v));
const naTekst = (v, bron) => (isNieuw(v) ? `${naSql(v, bron)}::text` : alsTekst(v));

/** PL/pgSQL: vergelijk velden van één rij met verwachte waarden; voegt regels toe aan de variabele fouten. */
function vergelijkBlok(tabel, id, label, verwachting, bron) {
  const regels = [];
  regels.push(`  if not exists (select 1 from public.${tabel} where id = ${id}) then`);
  regels.push(`    fouten := fouten || E'\\n' || ${msg(`${label} bestaat niet`)};`);
  regels.push('  else');
  for (const [veld, waarde] of Object.entries(verwachting)) {
    const huidig = `(select x.${veld}::text from public.${tabel} x where x.id = ${id})`;
    regels.push(`    if ${huidig} is distinct from ${naTekst(waarde, bron)} then`);
    regels.push(`      fouten := fouten || E'\\n' || ${msg(`${label} ${veld}: verwacht ${isNieuw(waarde) ? `de nieuwe editie ${waarde.nieuw}` : kort(waarde)}, nu `)} || coalesce(left(${huidig}, 60), 'leeg');`);
    regels.push('    end if;');
  }
  regels.push('  end if;');
  return regels.join('\n');
}

/** Lijst van velden die afwijken, als SQL-uitdrukking ('' als alles klopt). */
function afwijkendSql(alias, verwachting, bron) {
  const delen = Object.entries(verwachting).map(([veld, w]) => `case when ${alias}.${veld}::text is distinct from ${naTekst(w, bron)} then ${msg(veld)} end`);
  return delen.length ? `concat_ws(', ', ${delen.join(', ')})` : "''";
}

/** Waar de foto's van een foto-ingreep nu staan (SQL-voorwaarde) en hoe die eigenaar heet. */
const vanWaar = (i) => (i.vanSub ? `sub_edition_id = ${i.van}` : `edition_id = ${i.van} and sub_edition_id is null`);
const vanNaam = (i) => `${i.vanSub ? 'S' : 'E'}${i.van}`;
/** Edities met een back-up: gewijzigd, bron van foto's, of weg. */
const backupEdities = (edities, fotos, wegEd) =>
  [...new Set([...edities.map((i) => i.id), ...fotos.filter((i) => !i.vanSub).map((i) => i.van), ...wegEd.map((i) => i.id)])];
/** Subedities van editie id die de portie verhuist (edition_id voor = id) of weghaalt. */
function blijvendeSubs(p, id) {
  return p.groepen.flatMap((g) => g.ingrepen).filter((i) =>
    (i.soort === 'sub' && i.velden.edition_id && i.velden.edition_id.voor === id) || (i.soort === 'weg' && i.verwacht.edition_id === id)).map((i) => i.id);
}

const pgArray = (xs) => `array[${xs.map(msg).join(', ')}]::text[]`;

export function portieSql(p, { kopTekst, nakijken, herstelBestand }) {
  controleerPortie(p);
  const T = tabellen(p.ronde);
  const script = p.ronde;
  const P = p.portie;
  const edities = alle(p, 'editie'), subs = alle(p, 'sub'), weg = alle(p, 'weg'), fotos = alle(p, 'fotos');
  const nieuweEd = alle(p, 'nieuweEditie'), nieuweSub = alle(p, 'nieuweSub');
  const wegEd = alle(p, 'wegEditie'), bijdr = alle(p, 'bijdrager');
  const backupEd = backupEdities(edities, fotos, wegEd);
  const backupSub = [...new Set([...subs.map((i) => i.id), ...weg.map((i) => i.id)])];
  const wegIds = weg.map((i) => i.id);
  const wegEdIds = wegEd.map((i) => i.id);
  const states = [...new Set([...subs.map((i) => i.velden.limited_state_id?.na), ...nieuweSub.map((i) => i.velden.limited_state_id)].filter((x) => Number.isInteger(x)))];
  const stateNamen = p.limitedStates ?? {};
  const nullVelden = [...new Set(nieuweEd.flatMap((i) => Object.entries(i.velden).filter(([, v]) => v === null).map(([k]) => k)))];

  const voorCheck = [
    ...edities.map((i) => vergelijkBlok('editions', i.id, `${i.groep}: E${i.id}`, { ...i.verwacht, ...Object.fromEntries(Object.entries(i.velden).map(([k, w]) => [k, w.voor])) }, 'fd_nieuw')),
    ...subs.map((i) => vergelijkBlok('sub_editions', i.id, `${i.groep}: S${i.id}`, { ...i.verwacht, ...Object.fromEntries(Object.entries(i.velden).map(([k, w]) => [k, w.voor])) }, 'fd_nieuw')),
    ...weg.map((i) => vergelijkBlok('sub_editions', i.id, `${i.groep}: S${i.id} (gaat weg)`, i.verwacht, 'fd_nieuw')),
    ...wegEd.map((i) => vergelijkBlok('editions', i.id, `${i.groep}: E${i.id} (gaat weg)`, i.verwacht, 'fd_nieuw')),
  ].join('\n');

  const fotoCheck = fotos.map((i) => `  if (select count(*) from public.photos where ${vanWaar(i)}) <> ${i.ids.length}
     or exists (select 1 from public.photos where ${vanWaar(i)} and id not in (${i.ids.join(', ')})) then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: ${vanNaam(i)} heeft niet precies de ${i.ids.length} foto's van de momentopname`)};
  end if;
  if exists (select 1 from public.photos where ${i.vanSub ? `sub_edition_id = ${i.van} and edition_id is not null` : `edition_id = ${i.van} and sub_edition_id is not null`}) then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: ${vanNaam(i)} heeft foto's die aan een editie én een subeditie hangen`)};
  end if;${i.zonderWoord ? `
  select string_agg(id::text, ', ' order by id) into bezet from public.photos
  where id in (${i.ids.join(', ')}) and (coalesce(source, '') ilike ${msg(`%${i.zonderWoord}%`)} or coalesce(caption, '') ilike ${msg(`%${i.zonderWoord}%`)});
  if bezet is not null then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: bron of bijschrift noemt "${i.zonderWoord}" bij foto `)} || bezet || ' (eerst beslissen of die foto meegaat)';
  end if;` : ''}
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = ${i.naar}) <> ${i.hoofdNaar} then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: S${i.naar} heeft niet ${i.hoofdNaar} hoofdfoto's zoals in de momentopname`)};
  end if;`).join('\n');

  const wegFotoCheck = weg.map((i) => `  if exists (select 1 from public.photos where sub_edition_id = ${i.id}) then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: S${i.id} (gaat weg) heeft foto's`)};
  end if;`).join('\n');

  const nummerCheck = nieuweSub.map((i) => {
    const nr = i.velden.catalogue_number;
    return `  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where ${NORM('s.catalogue_number')} = ${NORM(lit(nr))}${wegIds.length ? ` and s.id not in (${wegIds.join(', ')})` : ''}
    union all
    select 'editie E' || e.id from public.editions e where ${NORM('e.catalogue_number')} = ${NORM(lit(nr))}
  ) x;
  if bezet is not null then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: nummer ${nr} is al in gebruik: `)} || bezet;
  end if;`;
  }).join('\n');

  const stateCheck = states.map((id) => `  if (select name from public.limited_states where id = ${id}) is distinct from ${msg(stateNamen[id])} then
    fouten := fouten || E'\\n' || ${msg(`limited_states ${id} is niet "${stateNamen[id]}"`)};
  end if;`).join('\n');

  const nullCheck = nullVelden.length ? `  select string_agg(column_name, ', ') into bezet from information_schema.columns
  where table_schema = 'public' and table_name = 'editions' and is_nullable = 'NO' and column_name = any (${pgArray(nullVelden)});
  if bezet is not null then
    fouten := fouten || E'\\n' || 'editions: deze kolommen mogen niet leeg zijn, maar de nieuwe editie laat ze leeg: ' || bezet;
  end if;` : '';

  const fkCheck = wegIds.length ? `  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[${wegIds.join(', ')}];
    if n > 0 then fouten := fouten || E'\\n' || 'tabel ' || fk.tabel || ' verwijst naar een subeditie die weggaat'; end if;
  end loop;` : '';

  const wegEdCheck = wegEd.length ? `  if to_regclass('public.edition_redirects') is null then
    fouten := fouten || E'\\n' || 'tabel edition_redirects bestaat niet (eerst datacorrectie-schema-folio.sql)';
  else
${wegEd.map((i) => {
    const blijft = blijvendeSubs(p, i.id);
    const fotoIds = fotos.filter((f) => !f.vanSub && f.van === i.id).flatMap((f) => f.ids);
    return `    if exists (select 1 from public.edition_redirects where old_edition_id = ${i.id} or new_edition_id = ${i.id}) then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: er is al een doorverwijzing van of naar E${i.id}`)};
    end if;
    if not exists (select 1 from public.editions where id = ${i.naar}) then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: doel E${i.naar} bestaat niet`)};
    end if;
    if exists (select 1 from public.sub_editions where edition_id = ${i.id} and id not in (${[...blijft, 0].join(', ')})) then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: E${i.id} heeft een subeditie die deze portie niet verhuist of weghaalt`)};
    end if;
    if exists (select 1 from public.photos where edition_id = ${i.id} and id not in (${[...fotoIds, 0].join(', ')})) then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: E${i.id} heeft een foto die deze portie niet verhuist`)};
    end if;
    if (select count(*) from public.work_editions where edition_id = ${i.id}) <> ${i.werken.length}
       or (select count(*) from public.work_editions where edition_id = ${i.id} and work_id in (${[...i.werken, 0].join(', ')})) <> ${i.werken.length} then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: de werken van E${i.id} zijn niet meer ${i.werken.join(', ') || 'geen'}`)};
    end if;
    if (select count(*) from public.edition_contributors where edition_id = ${i.id}) <> ${i.bijdragers.length}${i.bijdragers.map((b) => `
       or not exists (select 1 from public.edition_contributors where edition_id = ${i.id} and contributor_id = ${b.contributor_id} and role::text = ${msg(b.role)})`).join('')} then
      fouten := fouten || E'\\n' || ${msg(`${i.groep}: de bijdragers van E${i.id} zijn niet meer die van de momentopname`)};
    end if;`;
  }).join('\n')}
  end if;
  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.editions'::regclass and ns.nspname = 'public'
      and cl.relname not in ('sub_editions', 'photos', 'work_editions', 'edition_contributors', 'edition_redirects')
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[${wegEdIds.join(', ')}];
    if n > 0 then fouten := fouten || E'\\n' || 'tabel ' || fk.tabel || ' verwijst naar een editie die weggaat'; end if;
  end loop;` : '';

  const bijdrCheck = bijdr.map((i) => `  if not exists (select 1 from public.editions where id = ${i.edition_id}) then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: E${i.edition_id} bestaat niet`)};
  end if;
  if exists (select 1 from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id}) then
    fouten := fouten || E'\\n' || ${msg(`${i.groep}: bijdrager ${i.contributor_id} staat al op E${i.edition_id}`)};
  end if;`).join('\n');

  // --- de wijziging
  const wijzigNieuweEd = nieuweEd.map((i) => {
    const cols = Object.keys(i.velden);
    return `-- ${i.groep}: nieuwe editie ${i.sleutel}
with x as (
  insert into public.editions (${cols.join(', ')})
  values (${cols.map((c) => lit(i.velden[c])).join(',\n          ')})
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select ${msg(i.sleutel)}, 'editions', id, ${msg(i.groep)} from x;
${(i.werken ?? []).map((w) => `insert into public.work_editions (work_id, edition_id) select ${w}, id from fd_nieuw where sleutel = ${msg(i.sleutel)};`).join('\n')}
${(i.bijdragers ?? []).map((b) => `insert into public.edition_contributors (edition_id, contributor_id, role) select id, ${b.contributor_id}, ${msg(b.role)} from fd_nieuw where sleutel = ${msg(i.sleutel)};`).join('\n')}`;
  }).join('\n\n');

  const wijzigWeg = weg.length ? `delete from public.sub_editions where id in (${wegIds.join(', ')});` : '';

  const wijzigRij = (i) => `update public.${tabelVan(i.soort)} set ${Object.entries(i.velden).map(([k, w]) => `${k} = ${naSql(w.na, 'fd_nieuw')}`).join(',\n    ')}
where id = ${i.id};   -- ${i.groep}`;

  const wijzigNieuweSub = nieuweSub.map((i) => {
    const cols = Object.keys(i.velden);
    return `-- ${i.groep}: nieuwe subeditie ${i.sleutel} (${i.velden.catalogue_number})
with x as (
  insert into public.sub_editions (${cols.join(', ')})
  values (${cols.map((c) => naSql(i.velden[c], 'fd_nieuw')).join(', ')})
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select ${msg(i.sleutel)}, 'sub_editions', id, ${msg(i.groep)} from x;`;
  }).join('\n\n');

  const wijzigFotos = fotos.map((i) => `-- ${i.groep}: de ${i.ids.length} eigen foto's van ${vanNaam(i)} naar S${i.naar}; is_main blijft alleen als S${i.naar} er nog geen heeft
update public.photos ph
set sub_edition_id = ${i.naar},
    edition_id = null,
    is_main = case when ${i.hoofdNaar} > 0 then false else ph.is_main end
where ph.${vanWaar(i)} and ph.id in (${i.ids.join(', ')});`).join('\n\n');

  const wijzigBijdr = bijdr.map((i) => `-- ${i.groep}: bijdrager ${i.contributor_id} (${i.role}) erbij op E${i.edition_id}
insert into public.edition_contributors (edition_id, contributor_id, role) values (${i.edition_id}, ${i.contributor_id}, ${msg(i.role)});`).join('\n\n');

  const wijzigWegEd = wegEd.map((i) => `-- ${i.groep}: E${i.id} verdwijnt (patroon B), /edition/${i.id} verwijst door naar E${i.naar}
insert into public.edition_redirects (old_edition_id, new_edition_id, old_catalogue_number, reason)
values (${i.id}, ${i.naar}, ${msg(i.oudNummer)}, ${msg(i.reden)});
delete from public.edition_contributors where edition_id = ${i.id};
delete from public.work_editions where edition_id = ${i.id};
delete from public.editions where id = ${i.id};`).join('\n\n');

  // --- controles achteraf
  const rap = (groep, nr, onderdeel, voor, na, ok) => `select now(), ${msg(script)}, ${msg(groep)}, ${nr}, ${msg(onderdeel)}, ${voor}, ${na}, ${ok}`;
  const naControles = [];
  for (const i of [...edities, ...subs]) {
    const t = tabelVan(i.soort);
    const verw = Object.fromEntries(Object.entries(i.velden).map(([k, w]) => [k, w.na]));
    const b = i.soort === 'editie' ? T.editions : T.subs;
    naControles.push(rap(i.groep, 101, `CONTROLE ${naam(i)}: ${Object.keys(i.velden).join(', ')} zoals bedoeld`, 'null',
      `(select coalesce(nullif(${afwijkendSql('x', verw, 'fd_nieuw')}, ''), 'ok') from public.${t} x where x.id = ${i.id})`,
      `(select ${afwijkendSql('x', verw, 'fd_nieuw')} = '' from public.${t} x where x.id = ${i.id}) is true`));
    naControles.push(rap(i.groep, 102, `CONTROLE ${naam(i)}: de rest van de rij ongewijzigd`, 'null',
      `(select case when (to_jsonb(x) - ${pgArray(Object.keys(i.velden))}) = (to_jsonb(b.r) - ${pgArray(Object.keys(i.velden))}) then 'gelijk' else 'GEWIJZIGD' end
        from public.${t} x join ${b} b on (b.r).id = x.id and b.portie = ${msg(P)} and b.backup_at = now() where x.id = ${i.id})`,
      `(select (to_jsonb(x) - ${pgArray(Object.keys(i.velden))}) = (to_jsonb(b.r) - ${pgArray(Object.keys(i.velden))})
        from public.${t} x join ${b} b on (b.r).id = x.id and b.portie = ${msg(P)} and b.backup_at = now() where x.id = ${i.id}) is true`));
  }
  for (const i of [...nieuweEd, ...nieuweSub]) {
    const t = tabelVan(i.soort);
    naControles.push(rap(i.groep, 103, `CONTROLE nieuwe ${i.soort === 'nieuweEditie' ? 'editie' : 'subeditie'} ${i.sleutel}: alle velden`, 'null',
      `(select coalesce(nullif(${afwijkendSql('x', i.velden, 'fd_nieuw')}, ''), 'ok') from public.${t} x where x.id = (select id from fd_nieuw where sleutel = ${msg(i.sleutel)}))`,
      `(select ${afwijkendSql('x', i.velden, 'fd_nieuw')} = '' from public.${t} x where x.id = (select id from fd_nieuw where sleutel = ${msg(i.sleutel)})) is true`));
  }
  for (const i of nieuweEd) {
    const sel = `(select id from fd_nieuw where sleutel = ${msg(i.sleutel)})`;
    naControles.push(rap(i.groep, 104, `CONTROLE nieuwe editie ${i.sleutel}: werken en bijdragers`, `'${(i.werken ?? []).length} / ${(i.bijdragers ?? []).length}'`,
      `(select count(*) from public.work_editions where edition_id = ${sel}) || ' / ' || (select count(*) from public.edition_contributors where edition_id = ${sel})`,
      `(select count(*) from public.work_editions where edition_id = ${sel} and work_id in (${(i.werken ?? [0]).join(', ') || 0})) = ${(i.werken ?? []).length}
       and (select count(*) from public.work_editions where edition_id = ${sel}) = ${(i.werken ?? []).length}
       and (select count(*) from public.edition_contributors where edition_id = ${sel}) = ${(i.bijdragers ?? []).length}`));
  }
  for (const i of weg) {
    naControles.push(rap(i.groep, 105, `CONTROLE S${i.id} is weg`, `'bestond'`,
      `case when exists (select 1 from public.sub_editions where id = ${i.id}) then 'BESTAAT NOG' else 'weg' end`,
      `not exists (select 1 from public.sub_editions where id = ${i.id})`));
  }
  for (const i of fotos) {
    const hoofdNa = i.hoofdNaar > 0 ? i.hoofdNaar : i.hoofdNaar + i.hoofd;
    const opVan = `(select count(*) from public.photos where ${i.vanSub ? 'sub_edition_id' : 'edition_id'} = ${i.van})`;
    naControles.push(rap(i.groep, 106, `CONTROLE foto's: ${i.ids.length} van ${vanNaam(i)} op S${i.naar}, geen meer op ${vanNaam(i)} (op S${i.naar} / op ${vanNaam(i)} / hoofd op S${i.naar})`, `'${i.ids.length} op ${vanNaam(i)}'`,
      `(select count(*) from public.photos where sub_edition_id = ${i.naar} and id in (${i.ids.join(', ')})) || ' / ' || ${opVan} || ' / ' || (select count(*) from public.photos where sub_edition_id = ${i.naar} and is_main)`,
      `(select count(*) from public.photos where sub_edition_id = ${i.naar} and edition_id is null and id in (${i.ids.join(', ')})) = ${i.ids.length}
       and ${opVan} = 0
       and (select count(*) from public.photos where sub_edition_id = ${i.naar} and is_main) = ${hoofdNa}`));
  }
  for (const i of wegEd) {
    naControles.push(rap(i.groep, 107, `CONTROLE E${i.id} weg met werken en bijdragers; doorverwijzing naar E${i.naar}, oud nummer ${i.oudNummer}`, `'bestond'`,
      `case when exists (select 1 from public.editions where id = ${i.id}) then 'BESTAAT NOG' else 'weg' end || ' / werken ' ||
       (select count(*) from public.work_editions where edition_id = ${i.id}) || ' / bijdragers ' ||
       (select count(*) from public.edition_contributors where edition_id = ${i.id}) || ' / doorverwijzing ' ||
       (select count(*) from public.edition_redirects where old_edition_id = ${i.id} and new_edition_id = ${i.naar}
          and old_catalogue_number = ${msg(i.oudNummer)} and reason = ${msg(i.reden)})`,
      `not exists (select 1 from public.editions where id = ${i.id})
       and not exists (select 1 from public.work_editions where edition_id = ${i.id})
       and not exists (select 1 from public.edition_contributors where edition_id = ${i.id})
       and (select count(*) from public.edition_redirects where old_edition_id = ${i.id} and new_edition_id = ${i.naar}
              and old_catalogue_number = ${msg(i.oudNummer)} and reason = ${msg(i.reden)}) = 1`));
  }
  for (const i of bijdr) {
    naControles.push(rap(i.groep, 108, `CONTROLE bijdrager ${i.contributor_id} (${i.role}) op E${i.edition_id}`, `'0'`,
      `(select count(*) from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id} and role::text = ${msg(i.role)})::text`,
      `(select count(*) from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id}) = 1
       and exists (select 1 from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id} and role::text = ${msg(i.role)})`));
  }
  const nNieuweSub = nieuweSub.length, nNieuweEd = nieuweEd.length;
  naControles.push(rap('ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', 't.subs::text',
    '(select count(*) from public.sub_editions)::text', `(select count(*) from public.sub_editions) = t.subs + ${nNieuweSub} - ${weg.length}`).replace('select now()', 'select now()') + ' from fd_totaal_voor t');
  naControles.push(rap('ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', 't.edities::text',
    '(select count(*) from public.editions)::text', `(select count(*) from public.editions) = t.edities + ${nNieuweEd} - ${wegEd.length}`) + ' from fd_totaal_voor t');
  naControles.push(rap('ALLE', 902, 'CONTROLE foto\'s in de hele database', 't.fotos::text',
    '(select count(*) from public.photos)::text', '(select count(*) from public.photos) = t.fotos') + ' from fd_totaal_voor t');
  naControles.push(rap('ALLE', 903, 'CONTROLE foto\'s zonder eigenaar (hele database)', 'null',
    '(select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text',
    'not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null)'));

  const overzicht = [
    ...edities.map((i) => `${i.groep}: E${i.id} ${Object.entries(i.velden).map(([k, w]) => `${k} ${kort(w.voor)} → ${isNieuw(w.na) ? w.na.nieuw : kort(w.na)}`).join('; ')}`),
    ...subs.map((i) => `${i.groep}: S${i.id} ${Object.entries(i.velden).map(([k, w]) => `${k} ${kort(w.voor)} → ${isNieuw(w.na) ? w.na.nieuw : kort(w.na)}`).join('; ')}`),
    ...nieuweEd.map((i) => `${i.groep}: nieuwe editie ${i.sleutel} (${kort(i.velden.title)}, ${i.velden.publication_year})`),
    ...nieuweSub.map((i) => `${i.groep}: nieuwe subeditie ${i.velden.catalogue_number} ${kort(i.velden.name)} (${i.velden.limited_edition_count ?? '-'})`),
    ...weg.map((i) => `${i.groep}: S${i.id} (${i.verwacht.catalogue_number}) weg`),
    ...fotos.map((i) => `${i.groep}: ${i.ids.length} foto's ${vanNaam(i)} → S${i.naar}`),
    ...bijdr.map((i) => `${i.groep}: bijdrager ${i.contributor_id} (${i.role}) erbij op E${i.edition_id}`),
    ...wegEd.map((i) => `${i.groep}: E${i.id} (${i.oudNummer}) weg, doorverwijzing naar E${i.naar}`),
  ];

  return `${KOP}
${kopTekst.map((r) => `-- ${r}`.trimEnd()).join('\n')}
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: ${nakijken}.
--   Terugzetten: ${herstelBestand}.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
${overzicht.map((r) => `--   ${r}`).join('\n')}
${KOP}

begin;

${LIJN}
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
${LIJN}
create table if not exists ${T.log} (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists ${T.editions} as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists ${T.subs} as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists ${T.photos} as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists ${T.rapport} (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);${wegEd.length ? `
create table if not exists ${T.werken} as
  select now() as backup_at, ''::text as portie, ''::text as groep, w as r from public.work_editions w with no data;
create table if not exists ${T.bijdragers} as
  select now() as backup_at, ''::text as portie, ''::text as groep, ec as r from public.edition_contributors ec with no data;
alter table ${T.werken} enable row level security;
alter table ${T.bijdragers} enable row level security;` : ''}
alter table ${T.log} enable row level security;
alter table ${T.editions} enable row level security;
alter table ${T.subs} enable row level security;
alter table ${T.photos} enable row level security;
alter table ${T.rapport} enable row level security;

create temp table fd_nieuw (sleutel text primary key, tabel text not null, id int not null, groep text not null) on commit drop;

${LIJN}
-- 2. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
${LIJN}
do $$
declare
  fouten text := '';
  bezet text;
  fk record;
  n int;
begin
  if exists (select 1 from ${T.log} where portie = ${msg(P)}) then
    raise exception 'Portie ${P} is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
${voorCheck}
${fotoCheck}
${wegFotoCheck}
${nummerCheck}
${stateCheck}
${nullCheck}
${fkCheck}
${wegEdCheck}
${bijdrCheck}
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

${LIJN}
-- 3. Back-up en stand vooraf
${LIJN}
${backupEd.length ? `insert into ${T.editions} (backup_at, portie, groep, r)
select now(), ${msg(P)}, ${msg(p.ronde)}, e from public.editions e where e.id in (${backupEd.join(', ')});` : ''}
${backupSub.length ? `insert into ${T.subs} (backup_at, portie, groep, r)
select now(), ${msg(P)}, ${msg(p.ronde)}, s from public.sub_editions s where s.id in (${backupSub.join(', ')});` : ''}
${fotos.length ? `insert into ${T.photos} (backup_at, portie, groep, r)
select now(), ${msg(P)}, ${msg(p.ronde)}, ph from public.photos ph where ph.id in (${fotos.flatMap((i) => i.ids).join(', ')});` : ''}
${wegEd.length ? `insert into ${T.werken} (backup_at, portie, groep, r)
select now(), ${msg(P)}, ${msg(p.ronde)}, w from public.work_editions w where w.edition_id in (${wegEdIds.join(', ')});
insert into ${T.bijdragers} (backup_at, portie, groep, r)
select now(), ${msg(P)}, ${msg(p.ronde)}, ec from public.edition_contributors ec where ec.edition_id in (${wegEdIds.join(', ')});` : ''}
insert into ${T.log} (run_at, portie, groep, sleutel, tabel, id) values (now(), ${msg(P)}, 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

${LIJN}
-- 4. De wijziging
${LIJN}
${[wijzigNieuweEd, wijzigWeg && `-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)\n${wijzigWeg}`,
  edities.map(wijzigRij).join('\n\n'), subs.map(wijzigRij).join('\n\n'), wijzigNieuweSub, wijzigFotos, wijzigBijdr,
  wijzigWegEd && `-- edities die weggaan (als laatste: hun subedities en foto's zijn verhuisd)\n${wijzigWegEd}`].filter(Boolean).join('\n\n')}

insert into ${T.log} (run_at, portie, groep, sleutel, tabel, id)
select now(), ${msg(P)}, groep, sleutel, tabel, id from fd_nieuw;

${LIJN}
-- 5. Rapport en controles achteraf
${LIJN}
insert into ${T.rapport} (run_at, script, groep, nr, onderdeel, voor, na, ok)
${rap('ALLE', 1, 'overzicht', 'null', `(select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw)`, 'true')}
union all
${naControles.join('\nunion all\n')};

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr)
  into fouten
  from ${T.rapport} where run_at = now() and script = ${msg(script)} and not ok;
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
                    || coalesce(E'\\n    na: ' || na, ''), E'\\n' order by groep, nr)
  into rapport
  from ${T.rapport} where run_at = now() and script = ${msg(script)};
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie ${P}):\\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from ${T.rapport}
-- where script = ${msg(script)} and run_at = (select max(run_at) from ${T.rapport} where script = ${msg(script)})
-- order by groep, nr;
`;
}

export function herstelSql(p, { kopTekst }) {
  controleerPortie(p);
  const T = tabellen(p.ronde);
  const script = `${p.ronde}-herstel`;
  const P = p.portie;
  const edities = alle(p, 'editie'), subs = alle(p, 'sub'), weg = alle(p, 'weg'), fotos = alle(p, 'fotos');
  const nieuweEd = alle(p, 'nieuweEditie'), nieuweSub = alle(p, 'nieuweSub');
  const wegEd = alle(p, 'wegEditie'), bijdr = alle(p, 'bijdrager');
  const wegEdIds = wegEd.map((i) => i.id);
  const nieuwSel = (s) => `(select id from hs_nieuw where sleutel = ${msg(s)})`;
  const backupEd = backupEdities(edities, fotos, wegEd);
  const backupSub = [...new Set([...subs.map((i) => i.id), ...weg.map((i) => i.id)])];
  const fotoIds = fotos.flatMap((i) => i.ids);

  const naCheck = [
    ...edities.map((i) => vergelijkBlok('editions', i.id, `E${i.id}`, Object.fromEntries(Object.entries(i.velden).map(([k, w]) => [k, w.na])), 'hs_nieuw')),
    ...subs.map((i) => vergelijkBlok('sub_editions', i.id, `S${i.id}`, Object.fromEntries(Object.entries(i.velden).map(([k, w]) => [k, w.na])), 'hs_nieuw')),
  ].join('\n');

  const nieuwCheck = [...nieuweSub, ...nieuweEd].map((i) => {
    const t = tabelVan(i.soort);
    const sleutelVelden = i.soort === 'nieuweSub' ? { edition_id: i.velden.edition_id, catalogue_number: i.velden.catalogue_number } : { title: i.velden.title };
    return `  if not exists (select 1 from public.${t} x where x.id = ${nieuwSel(i.sleutel)} and ${afwijkendSql('x', sleutelVelden, 'hs_nieuw')} = '') then
    fouten := fouten || E'\\n' || ${msg(`${i.sleutel} bestaat niet meer of is gewijzigd`)};
  end if;`;
  }).join('\n');

  const nieuwSubIds = nieuweSub.map((i) => nieuwSel(i.sleutel));
  const nieuwEdIds = nieuweEd.map((i) => nieuwSel(i.sleutel));
  const fotoCheck = `${fotos.map((i) => `  if (select count(*) from public.photos where sub_edition_id = ${i.naar} and edition_id is null and id in (${i.ids.join(', ')})) <> ${i.ids.length} then
    fouten := fouten || E'\\n' || ${msg(`de ${i.ids.length} foto's staan niet meer op S${i.naar}`)};
  end if;`).join('\n')}
${nieuwSubIds.length ? `  if exists (select 1 from public.photos where sub_edition_id in (${nieuwSubIds.join(', ')})) then
    fouten := fouten || E'\\n' || 'een nieuwe subeditie heeft intussen foto''s';
  end if;` : ''}
${nieuwEdIds.length ? `  if exists (select 1 from public.photos where edition_id in (${nieuwEdIds.join(', ')})) then
    fouten := fouten || E'\\n' || 'een nieuwe editie heeft intussen foto''s';
  end if;
  if exists (select 1 from public.sub_editions where edition_id in (${nieuwEdIds.join(', ')})
             and id not in (${[...subs.filter((i) => isNieuw(i.velden.edition_id?.na)).map((i) => i.id), 0].join(', ')})) then
    fouten := fouten || E'\\n' || 'een nieuwe editie heeft intussen een andere subeditie';
  end if;` : ''}`;

  const redirectIs = (i) => `old_edition_id = ${i.id} and new_edition_id = ${i.naar} and old_catalogue_number = ${msg(i.oudNummer)} and reason = ${msg(i.reden)}`;
  const wegEdCheck = [
    ...wegEd.map((i) => `  if exists (select 1 from public.editions where id = ${i.id}) then
    fouten := fouten || E'\\n' || ${msg(`E${i.id} bestaat intussen weer`)};
  end if;
  if (select count(*) from public.edition_redirects where old_edition_id = ${i.id}) <> 1
     or not exists (select 1 from public.edition_redirects where ${redirectIs(i)}) then
    fouten := fouten || E'\\n' || ${msg(`de doorverwijzing van E${i.id} naar E${i.naar} is niet meer die van de portie`)};
  end if;`),
    ...bijdr.map((i) => `  if (select count(*) from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id}) <> 1
     or not exists (select 1 from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id} and role::text = ${msg(i.role)}) then
    fouten := fouten || E'\\n' || ${msg(`bijdrager ${i.contributor_id} op E${i.edition_id} is niet meer die van de portie`)};
  end if;`),
  ].join('\n');

  const fkLus = (doel, uitgezonderd) => `  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.${doel}'::regclass and ns.nspname = 'public'
      and cl.relname not in (${uitgezonderd.map(msg).join(', ')})
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n
      using array(select id from hs_nieuw where tabel = ${msg(doel)});
    if n > 0 then fouten := fouten || E'\\n' || 'tabel ' || fk.tabel || ' verwijst naar een nieuwe rij van ${doel}'; end if;
  end loop;`;

  const terugRij = (i) => {
    const b = i.soort === 'editie' ? T.editions : T.subs;
    return `update public.${tabelVan(i.soort)} x set ${Object.keys(i.velden).map((k) => `${k} = (b.r).${k}`).join(', ')}
from ${b} b where b.portie = ${msg(P)} and (b.r).id = x.id and x.id = ${i.id};`;
  };

  const vergelijkBackup = (t, b, ids) => `(select count(*) from ${b} b left join public.${t} x on x.id = (b.r).id
          where b.portie = ${msg(P)} and (b.r).id in (${ids.join(', ')}) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r)))`;

  return `${KOP}
${kopTekst.map((r) => `-- ${r}`.trimEnd()).join('\n')}
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als de portie niet gedraaid is, als een gewijzigd veld, een doorverwijzing of
-- een toegevoegde bijdrager intussen weer
-- veranderd is, als een nieuwe rij intussen foto's, subedities of verwijzingen uit een andere tabel kreeg, of als na
-- het herstel een rij niet exact gelijk is aan de back-up. Wat er dan moet gebeuren, beslist Eric eerst.
${KOP}

begin;

${LIJN}
-- 1. Wat deze portie maakte
${LIJN}
do $$
begin
  if to_regclass(${msg(T.log)}) is null or not exists (select 1 from ${T.log} where portie = ${msg(P)}) then
    raise exception 'Portie ${P} staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from ${T.log} where portie = ${msg(P)} and tabel is not null;

${LIJN}
-- 2. Controles vooraf
${LIJN}
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> ${nieuweSub.length + nieuweEd.length} then
    fouten := fouten || E'\\n' || 'het logboek heeft niet ${nieuweSub.length + nieuweEd.length} nieuwe rijen';
  end if;
${naCheck}
${nieuwCheck}
${fotoCheck}
${nieuweSub.length ? fkLus('sub_editions', ['photos']) : ''}
${nieuweEd.length ? fkLus('editions', ['photos', 'sub_editions', 'work_editions', 'edition_contributors']) : ''}
${wegEdCheck}
${weg.length ? `  if exists (select 1 from public.sub_editions where id in (${weg.map((i) => i.id).join(', ')})) then
    fouten := fouten || E'\\n' || 'een subeditie die weg was, bestaat weer';
  end if;` : ''}
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

${LIJN}
-- 3. Herstel (omgekeerde volgorde)
${LIJN}
${wegEd.length ? `-- eerst de edities die weg waren, met hun id (overriding system value: ook als editions.id een identity-kolom is),
-- werken en bijdragers; hun subedities en foto's verwijzen er straks weer naar
delete from public.edition_redirects where old_edition_id in (${wegEdIds.join(', ')});
insert into public.editions overriding system value
select (b.r).* from ${T.editions} b where b.portie = ${msg(P)} and (b.r).id in (${wegEdIds.join(', ')});
insert into public.work_editions overriding system value
select (b.r).* from ${T.werken} b where b.portie = ${msg(P)};
insert into public.edition_contributors
select (b.r).* from ${T.bijdragers} b where b.portie = ${msg(P)};` : ''}
${bijdr.map((i) => `delete from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id} and role::text = ${msg(i.role)};`).join('\n')}
${fotoIds.length ? `update public.photos ph
set edition_id = (b.r).edition_id, sub_edition_id = (b.r).sub_edition_id, is_main = (b.r).is_main
from ${T.photos} b where b.portie = ${msg(P)} and ph.id = (b.r).id;` : ''}
${nieuweSub.length ? `delete from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions');` : ''}
${subs.map(terugRij).join('\n')}
${weg.length ? `insert into public.sub_editions overriding system value
select (b.r).* from ${T.subs} b where b.portie = ${msg(P)} and (b.r).id in (${weg.map((i) => i.id).join(', ')});` : ''}
${edities.map(terugRij).join('\n')}
${nieuweEd.length ? `delete from public.edition_contributors where edition_id in (select id from hs_nieuw where tabel = 'editions');
delete from public.work_editions where edition_id in (select id from hs_nieuw where tabel = 'editions');
delete from public.editions where id in (select id from hs_nieuw where tabel = 'editions');` : ''}

${LIJN}
-- 4. Controles achteraf: alles weer exact zoals in de back-up
${LIJN}
insert into ${T.rapport} (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), ${msg(script)}, ${msg(`P${P}`)}, 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select ${backupEd.length ? vergelijkBackup('editions', T.editions, backupEd) : '0'} as n) x
union all
select now(), ${msg(script)}, ${msg(`P${P}`)}, 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select ${backupSub.length ? vergelijkBackup('sub_editions', T.subs, backupSub) : '0'} as n) x
union all
select now(), ${msg(script)}, ${msg(`P${P}`)}, 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select ${fotoIds.length ? vergelijkBackup('photos', T.photos, fotoIds) : '0'} as n) x
union all
select now(), ${msg(script)}, ${msg(`P${P}`)}, 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x${wegEd.length ? `
union all
select now(), ${msg(script)}, ${msg(`P${P}`)}, 105, 'CONTROLE werken, bijdragers en doorverwijzingen van de teruggezette edities (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from ${T.werken} b where b.portie = ${msg(P)}
                and not exists (select 1 from public.work_editions w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.work_editions w where w.edition_id in (${wegEdIds.join(', ')}))
           - (select count(*) from ${T.werken} b where b.portie = ${msg(P)})
           + (select count(*) from ${T.bijdragers} b where b.portie = ${msg(P)}
                and not exists (select 1 from public.edition_contributors w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.edition_contributors w where w.edition_id in (${wegEdIds.join(', ')}))
           - (select count(*) from ${T.bijdragers} b where b.portie = ${msg(P)})
           + (select count(*) from public.edition_redirects where old_edition_id in (${wegEdIds.join(', ')})) as n) x` : ''}${bijdr.length ? `
union all
select now(), ${msg(script)}, ${msg(`P${P}`)}, 106, 'CONTROLE toegevoegde bijdragers weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select ${bijdr.map((i) => `(select count(*) from public.edition_contributors where edition_id = ${i.edition_id} and contributor_id = ${i.contributor_id})`).join(' + ')} as n) x` : ''};

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\\n' order by groep, nr) into fouten
  from ${T.rapport} where run_at = now() and script = ${msg(script)} and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\\n%', fouten; end if;
end $$;

delete from ${T.log} where portie = ${msg(P)};
delete from ${T.editions} where portie = ${msg(P)};
delete from ${T.subs} where portie = ${msg(P)};
delete from ${T.photos} where portie = ${msg(P)};${wegEd.length ? `
delete from ${T.werken} where portie = ${msg(P)};
delete from ${T.bijdragers} where portie = ${msg(P)};` : ''}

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
  from ${T.rapport} where run_at = now() and script = ${msg(script)};
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
`;
}

/** Leest .env.local zonder iets te tonen en geeft een Supabase-client (alleen lezen, anon key). */
export async function leesClient() {
  const fs = await import('node:fs');
  const env = fs.readFileSync('.env.local', 'utf8');
  for (const l of env.split(/\r?\n/)) {
    const m = l.match(/^\s*([A-Z0-9_]+)=(.*)$/i);
    if (m) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
  const { createClient } = await import('@supabase/supabase-js');
  return createClient(process.env.NEXT_PUBLIC_SUPABASE_URL, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY);
}

/** Momentopname van edities, hun subedities, foto's, werken en bijdragers (alleen lezen). */
export async function momentopname(sb, editieIds) {
  const neem = async (q) => {
    const { data, error } = await q;
    if (error) throw new Error(error.message);
    return data;
  };
  const editions = await neem(sb.from('editions').select('*').in('id', editieIds).order('id'));
  const subs = await neem(sb.from('sub_editions').select('*').in('edition_id', editieIds).order('id'));
  const subIds = subs.map((s) => s.id);
  const fotosE = await neem(sb.from('photos').select('id, edition_id, sub_edition_id, is_main').in('edition_id', editieIds).order('id'));
  const fotosS = subIds.length ? await neem(sb.from('photos').select('id, edition_id, sub_edition_id, is_main').in('sub_edition_id', subIds).order('id')) : [];
  const work_editions = await neem(sb.from('work_editions').select('work_id, edition_id').in('edition_id', editieIds).order('edition_id'));
  const contributors = await neem(sb.from('edition_contributors').select('edition_id, contributor_id, role').in('edition_id', editieIds).order('edition_id'));
  const limited_states = await neem(sb.from('limited_states').select('id, name').order('id'));
  return { gelezen_op: new Date().toISOString(), editions, subs, photos: [...fotosE, ...fotosS], work_editions, contributors, limited_states };
}
