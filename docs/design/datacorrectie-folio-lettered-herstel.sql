-- =====================================================================================================
-- Herstel van datacorrectie-folio-lettered.sql: verwijdert de Lettered uit het logboek en zet de Numbered en de editie
-- terug uit de back-up. Gegenereerd door scripts/genereer-lettered.mjs.
-- Stopt (alles teruggedraaid) als een Lettered intussen foto's heeft of als een andere tabel ernaar verwijst.
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- =====================================================================================================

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
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n') into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, '-') || case when ok then '  ok' else '  FOUT' end, E'\n')
  into rapport from public.datacorrectie_fs_rapport where run_at = now() and script = 'lettered-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, na, ok from public.datacorrectie_fs_rapport
-- where script = 'lettered-herstel' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'lettered-herstel');
