-- =====================================================================================================
-- Herstel van ronde D, portie 01 (datacorrectie-folio-d-01.sql). Gegenereerd door scripts/genereer-folio-d.mjs.
-- Zet elke gewijzigde rij terug uit de back-up (datacorrectie_fs_d_backup_*), zet weggehaalde subedities terug met hun
-- id, en verwijdert wat de portie nieuw maakte (subedities, edities met hun werk- en bijdragerkoppelingen).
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
  if to_regclass('public.datacorrectie_fs_d_log') is null or not exists (select 1 from public.datacorrectie_fs_d_log where portie = '01') then
    raise exception 'Portie 01 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_d_log where portie = '01' and tabel is not null;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> 0 then
    fouten := fouten || E'\n' || 'het logboek heeft niet 0 nieuwe rijen';
  end if;
  if not exists (select 1 from public.editions where id = 796) then
    fouten := fouten || E'\n' || 'E796 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 796) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E796 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 796), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 1277) then
    fouten := fouten || E'\n' || 'E1277 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 1277) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E1277 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 1277) is distinct from null::text then
      fouten := fouten || E'\n' || 'E1277 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 327) then
    fouten := fouten || E'\n' || 'E327 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 327) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E327 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 327) is distinct from null::text then
      fouten := fouten || E'\n' || 'E327 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 2003) then
    fouten := fouten || E'\n' || 'E2003 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 2003) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2003 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 2003), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3400) then
    fouten := fouten || E'\n' || 'E3400 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3400) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3400 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3400) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3400 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 95) then
    fouten := fouten || E'\n' || 'S95 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 95) is distinct from ($nt$Limited Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S95 name: verwacht Limited Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 4361) then
    fouten := fouten || E'\n' || 'S4361 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 4361) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'S4361 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 4361) is distinct from ($nt$Limited Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S4361 name: verwacht Limited Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7328) then
    fouten := fouten || E'\n' || 'S7328 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7328) is distinct from ($nt$Limited Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7328 name: verwacht Limited Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7328) is distinct from ($nt$Limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7328 impression_label: verwacht Limited to 1000 copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
  end if;







  if exists (select 1 from public.sub_editions where id in (7329)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------




update public.sub_editions x set name = (b.r).name
from public.datacorrectie_fs_d_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 95;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name
from public.datacorrectie_fs_d_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 4361;
update public.sub_editions x set name = (b.r).name, impression_label = (b.r).impression_label
from public.datacorrectie_fs_d_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 7328;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_d_backup_subs b where b.portie = '01' and (b.r).id in (7329);
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_d_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 796;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_d_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 1277;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_d_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 327;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_d_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 2003;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_d_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 3400;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'd-herstel', 'P01', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_d_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (796, 1277, 327, 2003, 3400) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'd-herstel', 'P01', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_d_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (95, 4361, 7328, 7329) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'd-herstel', 'P01', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select 0 as n) x
union all
select now(), 'd-herstel', 'P01', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_d_log where portie = '01';
delete from public.datacorrectie_fs_d_backup_editions where portie = '01';
delete from public.datacorrectie_fs_d_backup_subs where portie = '01';
delete from public.datacorrectie_fs_d_backup_photos where portie = '01';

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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
