-- =====================================================================================================
-- Herstel van ronde D, portie 02 (datacorrectie-folio-d-02.sql). Gegenereerd door scripts/genereer-folio-d.mjs.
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
  if to_regclass('public.datacorrectie_fs_d_log') is null or not exists (select 1 from public.datacorrectie_fs_d_log where portie = '02') then
    raise exception 'Portie 02 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_d_log where portie = '02' and tabel is not null;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> 4 then
    fouten := fouten || E'\n' || 'het logboek heeft niet 4 nieuwe rijen';
  end if;
  if not exists (select 1 from public.editions where id = 3267) then
    fouten := fouten || E'\n' || 'E3267 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3267) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3267 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3267), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3348) then
    fouten := fouten || E'\n' || 'E3348 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3348) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3348 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3348), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7185) then
    fouten := fouten || E'\n' || 'S7185 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7185) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7185 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7185) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7185 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7185) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7185 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7185) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7185 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7185), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7186) then
    fouten := fouten || E'\n' || 'S7186 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7186) is distinct from (select id from hs_nieuw where sleutel = 'E3267-2014')::text then
      fouten := fouten || E'\n' || 'S7186 edition_id: verwacht de nieuwe editie E3267-2014, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
    if (select x.sequence_number::text from public.sub_editions x where x.id = 7186) is distinct from (1)::text then
      fouten := fouten || E'\n' || 'S7186 sequence_number: verwacht 1, nu ' || coalesce(left((select x.sequence_number::text from public.sub_editions x where x.id = 7186), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7275) then
    fouten := fouten || E'\n' || 'S7275 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7275) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'S7275 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$Limited Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7275 name: verwacht Limited Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7275) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7275 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$Limited to 1000 copies, each signed by Quentin Blake$nt$)::text then
      fouten := fouten || E'\n' || 'S7275 impression_label: verwacht Limited to 1000 copies, each signed by Quentin Blake, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$Full leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7275 binding_type: verwacht Full leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7275) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7275 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$266 × 222 × 27 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7275 size_dimensions: verwacht 266 × 222 × 27 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7275) is distinct from ($nt$Garamond$nt$)::text then
      fouten := fouten || E'\n' || 'S7275 typeface: verwacht Garamond, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7275), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7276) then
    fouten := fouten || E'\n' || 'S7276 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7276) is distinct from (select id from hs_nieuw where sleutel = 'E3348-2016')::text then
      fouten := fouten || E'\n' || 'S7276 edition_id: verwacht de nieuwe editie E3348-2016, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
    if (select x.sequence_number::text from public.sub_editions x where x.id = 7276) is distinct from (1)::text then
      fouten := fouten || E'\n' || 'S7276 sequence_number: verwacht 1, nu ' || coalesce(left((select x.sequence_number::text from public.sub_editions x where x.id = 7276), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3267-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3267)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1637.3$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3267-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3348-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3348)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1718.3$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3348-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.editions x where x.id = (select id from hs_nieuw where sleutel = 'E3267-2014') and concat_ws(', ', case when x.title::text is distinct from ($nt$The Holy Land, Egypt and Nubia$nt$)::text then 'title' end) = '') then
    fouten := fouten || E'\n' || 'E3267-2014 bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.editions x where x.id = (select id from hs_nieuw where sleutel = 'E3348-2016') and concat_ws(', ', case when x.title::text is distinct from ($nt$Candide or Optimism$nt$)::text then 'title' end) = '') then
    fouten := fouten || E'\n' || 'E3348-2016 bestaat niet meer of is gewijzigd';
  end if;
  if (select count(*) from public.photos where sub_edition_id = 7185 and edition_id is null and id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626)) <> 14 then
    fouten := fouten || E'\n' || 'de 14 foto''s staan niet meer op S7185';
  end if;
  if exists (select 1 from public.photos where sub_edition_id in ((select id from hs_nieuw where sleutel = 'E3267-lettered'), (select id from hs_nieuw where sleutel = 'E3348-lettered'))) then
    fouten := fouten || E'\n' || 'een nieuwe subeditie heeft intussen foto''s';
  end if;
  if exists (select 1 from public.photos where edition_id in ((select id from hs_nieuw where sleutel = 'E3267-2014'), (select id from hs_nieuw where sleutel = 'E3348-2016'))) then
    fouten := fouten || E'\n' || 'een nieuwe editie heeft intussen foto''s';
  end if;
  if exists (select 1 from public.sub_editions where edition_id in ((select id from hs_nieuw where sleutel = 'E3267-2014'), (select id from hs_nieuw where sleutel = 'E3348-2016'))
             and id not in (7186, 7276, 0)) then
    fouten := fouten || E'\n' || 'een nieuwe editie heeft intussen een andere subeditie';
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
  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.editions'::regclass and ns.nspname = 'public'
      and cl.relname not in ('photos', 'sub_editions', 'work_editions', 'edition_contributors')
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n
      using array(select id from hs_nieuw where tabel = 'editions');
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een nieuwe rij van editions'; end if;
  end loop;


  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------


update public.photos ph
set edition_id = (b.r).edition_id, sub_edition_id = (b.r).sub_edition_id, is_main = (b.r).is_main
from public.datacorrectie_fs_d_backup_photos b where b.portie = '02' and ph.id = (b.r).id;
delete from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions');
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label
from public.datacorrectie_fs_d_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7185;
update public.sub_editions x set edition_id = (b.r).edition_id, sequence_number = (b.r).sequence_number
from public.datacorrectie_fs_d_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7186;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, binding_type = (b.r).binding_type, slipcase = (b.r).slipcase, size_dimensions = (b.r).size_dimensions, typeface = (b.r).typeface
from public.datacorrectie_fs_d_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7275;
update public.sub_editions x set edition_id = (b.r).edition_id, sequence_number = (b.r).sequence_number
from public.datacorrectie_fs_d_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7276;

update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_d_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3267;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_d_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3348;
delete from public.edition_contributors where edition_id in (select id from hs_nieuw where tabel = 'editions');
delete from public.work_editions where edition_id in (select id from hs_nieuw where tabel = 'editions');
delete from public.editions where id in (select id from hs_nieuw where tabel = 'editions');

-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'd-herstel', 'P02', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_d_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (3267, 3348) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'd-herstel', 'P02', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_d_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (7185, 7186, 7275, 7276) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'd-herstel', 'P02', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_d_backup_photos b left join public.photos x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (19613, 19614, 19615, 19616, 19617, 19618, 19619, 19620, 19621, 19622, 19623, 19624, 19625, 19626) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'd-herstel', 'P02', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_d_log where portie = '02';
delete from public.datacorrectie_fs_d_backup_editions where portie = '02';
delete from public.datacorrectie_fs_d_backup_subs where portie = '02';
delete from public.datacorrectie_fs_d_backup_photos where portie = '02';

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
