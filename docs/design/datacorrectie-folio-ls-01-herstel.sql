-- =====================================================================================================
-- Herstel van de Letterpress Shakespeare, portie 01 (datacorrectie-folio-ls-01.sql). Gegenereerd door
-- scripts/genereer-folio-ls.mjs. Zet elke gewijzigde rij terug uit de back-up (datacorrectie_fs_ls_backup_*), zet de
-- begeleidingsdelen terug met hun id en verwijdert de nieuwe Lettered.
--
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- Het script stopt (alles teruggedraaid) als de portie niet gedraaid is, als een gewijzigd veld, een doorverwijzing of
-- een toegevoegde bijdrager intussen weer
-- veranderd is, als een nieuwe rij intussen foto's, subedities of verwijzingen uit een andere tabel kreeg, of als na
-- het herstel een rij niet exact gelijk is aan de back-up. Wat er dan moet gebeuren, beslist Eric eerst.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Wat deze portie maakte
-- -----------------------------------------------------------------------------------------------------
do $$
begin
  if to_regclass('public.datacorrectie_fs_ls_log') is null or not exists (select 1 from public.datacorrectie_fs_ls_log where portie = '01') then
    raise exception 'Portie 01 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_ls_log where portie = '01' and tabel is not null;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> 1 then
    fouten := fouten || E'\n' || 'het logboek heeft niet 1 nieuwe rijen';
  end if;
  if not exists (select 1 from public.editions where id = 3052) then
    fouten := fouten || E'\n' || 'E3052 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3052) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3052 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3052) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3052 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6849) then
    fouten := fouten || E'\n' || 'S6849 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6849) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6849 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6849) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6849 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6849) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6849 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6849) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6849 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3052-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3052)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1426.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3052-lettered bestaat niet meer of is gewijzigd';
  end if;
  if (select count(*) from public.photos where sub_edition_id = 6849 and edition_id is null and id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624)) <> 9 then
    fouten := fouten || E'\n' || 'de 9 foto''s staan niet meer op S6849';
  end if;
  if exists (select 1 from public.photos where sub_edition_id in ((select id from hs_nieuw where sleutel = 'E3052-lettered'))) then
    fouten := fouten || E'\n' || 'een nieuwe subeditie heeft intussen foto''s';
  end if;

  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public'
      and cl.relname not in ('photos')
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n
      using array(select id from hs_nieuw where tabel = 'sub_editions');
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een nieuwe rij van sub_editions'; end if;
  end loop;


  if exists (select 1 from public.sub_editions where id in (6850)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------


update public.photos ph
set edition_id = (b.r).edition_id, sub_edition_id = (b.r).sub_edition_id, is_main = (b.r).is_main
from public.datacorrectie_fs_ls_backup_photos b where b.portie = '01' and ph.id = (b.r).id;
delete from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions');
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 6849;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_ls_backup_subs b where b.portie = '01' and (b.r).id in (6850);
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 3052;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls-herstel', 'P01', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (3052) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P01', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (6849, 6850) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P01', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_photos b left join public.photos x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P01', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_ls_log where portie = '01';
delete from public.datacorrectie_fs_ls_backup_editions where portie = '01';
delete from public.datacorrectie_fs_ls_backup_subs where portie = '01';
delete from public.datacorrectie_fs_ls_backup_photos where portie = '01';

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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
