-- =====================================================================================================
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
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke edities
-- -----------------------------------------------------------------------------------------------------
do $$
begin
  if to_regclass('public.datacorrectie_fs_c2') is null then
    raise exception 'Geen logboek datacorrectie_fs_c2: er is niets te herstellen.';
  end if;
end $$;

create temp table herstel_param on commit drop as
select distinct edition_id from public.datacorrectie_fs_c2;
-- delete from herstel_param where edition_id <> 3084;   -- alleen deze editie herstellen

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

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel
-- -----------------------------------------------------------------------------------------------------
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
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2-herstel' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'c2-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'c2-herstel'
--   and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'c2-herstel')
-- order by groep, nr;
