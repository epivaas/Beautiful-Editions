-- =====================================================================================================
-- Herstel van datacorrectie-folio-first-printing.sql: verwijdert de First printings uit het logboek
-- datacorrectie_fs_first_printing. Gegenereerd door scripts/genereer-first-printing.mjs.
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als een te verwijderen subeditie intussen foto's heeft, een ander label of
-- nummer kreeg, limited werd, of als een andere tabel ernaar verwijst. Wat er dan met die printing moet gebeuren,
-- beslist Eric eerst.
-- Standaard alle edities uit het logboek; om er één te herstellen: haal de delete-regel in blok 1 uit commentaar.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities
-- -----------------------------------------------------------------------------------------------------
create temp table herstel_param on commit drop as
select distinct edition_id from public.datacorrectie_fs_first_printing;
-- delete from herstel_param where edition_id <> 4092;   -- alleen deze editie herstellen

create temp table herstel_sub on commit drop as
select x.edition_id, x.sub_edition_id, x.catalogue_number
from public.datacorrectie_fs_first_printing x join herstel_param p using (edition_id);

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel
-- -----------------------------------------------------------------------------------------------------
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
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, '-') || case when ok then '  ok' else '  FOUT' end,
                    E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'first-printing-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'first-printing-herstel'
--   and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'first-printing-herstel')
-- order by groep, nr;
