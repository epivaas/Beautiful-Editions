-- =====================================================================================================
-- Herstel van B3, portie 02 (datacorrectie-folio-b3-02.sql). Gegenereerd door scripts/genereer-folio-b3.mjs.
-- Zet de opgeheven edities terug met hun id, werken en bijdragers (en haalt hun doorverwijzing weg), zet elke gewijzigde
-- rij terug uit de back-up (datacorrectie_fs_b3_backup_*), zet weggehaalde subedities terug met hun id, en verwijdert
-- wat de portie nieuw maakte (subedities, bijdrager).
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
  if to_regclass('public.datacorrectie_fs_b3_log') is null or not exists (select 1 from public.datacorrectie_fs_b3_log where portie = '02') then
    raise exception 'Portie 02 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_b3_log where portie = '02' and tabel is not null;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> 2 then
    fouten := fouten || E'\n' || 'het logboek heeft niet 2 nieuwe rijen';
  end if;
  if not exists (select 1 from public.editions where id = 3326) then
    fouten := fouten || E'\n' || 'E3326 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3326) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3326 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3326), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3708) then
    fouten := fouten || E'\n' || 'E3708 bestaat niet';
  else
    if (select x.series_id::text from public.editions x where x.id = 3708) is distinct from (63)::text then
      fouten := fouten || E'\n' || 'E3708 series_id: verwacht 63, nu ' || coalesce(left((select x.series_id::text from public.editions x where x.id = 3708), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7242) then
    fouten := fouten || E'\n' || 'S7242 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7242) is distinct from (3326)::text then
      fouten := fouten || E'\n' || 'S7242 edition_id: verwacht 3326, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7242) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7242 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7242 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7242) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7242 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$2011 limited edition: two volumes in full blue-grey goatskin leather blocked in gold with a design by Stephen Raw, gilded edges, in a two-volume wooden slip case covered in dark blue-grey buckram; limited to 1000 copies (+20 lettered copies not for sale)$nt$)::text then
      fouten := fouten || E'\n' || 'S7242 impression_label: verwacht 2011 limited edition: two volumes in full blue-grey goats…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7242) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7242 slipcase: verwacht true, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$280 × 192 × 63–68 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7242 size_dimensions: verwacht 280 × 192 × 63–68 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$Full leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7242 binding_type: verwacht Full leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7242) is distinct from ($nt$Swift$nt$)::text then
      fouten := fouten || E'\n' || 'S7242 typeface: verwacht Swift, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7242), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7319) then
    fouten := fouten || E'\n' || 'S7319 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$Lettered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7319 name: verwacht Lettered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7319) is distinct from (20)::text then
      fouten := fouten || E'\n' || 'S7319 limited_edition_count: verwacht 20, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7319) is distinct from ($nt$20 lettered copies, not for sale$nt$)::text then
      fouten := fouten || E'\n' || 'S7319 impression_label: verwacht 20 lettered copies, not for sale, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.sub_editions x where x.id = 7319) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'S7319 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7319) is distinct from null::text then
      fouten := fouten || E'\n' || 'S7319 size_dimensions: verwacht leeg, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7319) is distinct from null::text then
      fouten := fouten || E'\n' || 'S7319 binding_type: verwacht leeg, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7319) is distinct from null::text then
      fouten := fouten || E'\n' || 'S7319 typeface: verwacht leeg, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7319), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7320) then
    fouten := fouten || E'\n' || 'S7320 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7320) is distinct from (10)::text then
      fouten := fouten || E'\n' || 'S7320 limited_state_id: verwacht 10, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7320) is distinct from ($nt$The Jubilee Bible$nt$)::text then
      fouten := fouten || E'\n' || 'S7320 name: verwacht The Jubilee Bible, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 7320) is distinct from (2012)::text then
      fouten := fouten || E'\n' || 'S7320 publication_year: verwacht 2012, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 7320) is distinct from ($nt$Shepherds Sangorski & Sutcliffe$nt$)::text then
      fouten := fouten || E'\n' || 'S7320 binder: verwacht Shepherds Sangorski & Sutcliffe, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 7320) is distinct from ($nt$2 vols, continuous pagination (see notes)$nt$)::text then
      fouten := fouten || E'\n' || 'S7320 pages_description: verwacht 2 vols, continuous pagination (see notes), nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7320) is distinct from ($nt$1793 The Bible, with the Apocrypha, King James version. [The Jubilee Bible]. 280 × 190 × 65–70 mm. As catalogue number 1696 but with a special binding based on the one used at Elizabeth II’s coronation in 1953. Bound in full red and cream Nigerian goatskin leather blocked in gold leaf. White silk endleaves. Red, white and blue ribbon markers. Individual slip cases in dark red canvas with dark red leather; crushed red velvet lining. Leaf preceding the title-pages reads in part ‘This Bible has been bound by Shepherds Sangorski & Sutcliffe to commemorate the Diamond Jubilee of Her Majesty Queen Elizabeth II in an edition limited to sixty copies.’ Some of the tools used for the original binding had survived at the firm and were used here again. The two volumes are now as follows: [1] . . . From Genesis to Solomon. Pp. [1–6], [i–v] vi–xxxv [xxxvi], [1–2] 3–884, [1–10]. [2] . . . From Isaiah to Revelation. Pp. [1–6], [i–v] vi, 885–1868 [1869–1872]. The text is that of catalogue number 1696 (2011). The LibraryThing wiki: 1904pp, 28x19x7cm, price on issue £5000.$nt$)::text then
      fouten := fouten || E'\n' || 'S7320 notes: verwacht 1793 The Bible, with the Apocrypha, King James version. […, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7320), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6899) then
    fouten := fouten || E'\n' || 'S6899 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6899) is distinct from (3708)::text then
      fouten := fouten || E'\n' || 'S6899 edition_id: verwacht 3708, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6899) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6899 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 6899) is distinct from (2008)::text then
      fouten := fouten || E'\n' || 'S6899 publication_year: verwacht 2008, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp. [i–iv] v–viii, 1–247 [248].$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 pages_description: verwacht Vol. [1]: Pp. [i–ii], [1–11] 12–87 [88–90]. Vol. [2]: Pp.…, nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Offizin Haag-Drugulin$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 printer: verwacht Offizin Haag-Drugulin, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Real Lachenmaier$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 binder: verwacht Real Lachenmaier, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6899) is distinct from ($nt$Dark green two-volume clamshell box, leather spine-label titled (as above) in gold. The two volumes are as follows: [1] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 354 × 255 × 19 mm. Pp. [i–ii], [1–11] 12–87 [88–90]. Type: Baskerville with Caslon for display. Typeset by Typostudio SchumacherGebler. Printed by Offizin Haag-Drugulin on Zerkall mould-made paper. Bound by hand at Real Lachenmaier in quarter dark green Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark green endleaves. Leaf following the title-page reads in part ‘The edition is limited to 3750 numbered copies for sale to members of the Folio Society, and 25 lettered copies which are not for sale’. The text is based on the edition originally published by the Clarendon Press in 1994. [2] William Shakespeare, twelfth night, or what you will, edited by Roger Warren and Stanley Wells. 222 × 143 × 27 mm. Pp. [i–iv] v–viii, 1–247 [248]. Published ‘By arrangement with Oxford University Press this edition in a special binding has been produced by The Folio Society in 2008 to accompany the Letterpress Shakespeare’, p. [iv]. Printed by the Saint Edmundsbury Press. Bound in full dark green buckram with paper label on front board; dark green endleaves. This volume is inserted in a recess in the box, beneath the first volume and a loose board papered in dark green. Available to purchase separately in 2016. 3750 copies; Oxford University Press commentary volume (22.2x14.3cm); solander box with leather label (38.8x28x7.3cm). Folio 78 catalogue number 2077: the unsold sheets of volume [1] were issued in 2016 without limitation, with the addition of an illustration and a new binding.$nt$)::text then
      fouten := fouten || E'\n' || 'S6899 notes: verwacht Dark green two-volume clamshell box, leather spine-label …, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6899), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3708-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1459.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3708-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3708-first-printing') and concat_ws(', ', case when x.edition_id::text is distinct from (3708)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$2077.1$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3708-first-printing bestaat niet meer of is gewijzigd';
  end if;
  if (select count(*) from public.photos where sub_edition_id = 7242 and edition_id is null and id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554)) <> 15 then
    fouten := fouten || E'\n' || 'de 15 foto''s staan niet meer op S7242';
  end if;
  if exists (select 1 from public.photos where sub_edition_id in ((select id from hs_nieuw where sleutel = 'E3708-lettered'), (select id from hs_nieuw where sleutel = 'E3708-first-printing'))) then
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

  if exists (select 1 from public.editions where id = 3423) then
    fouten := fouten || E'\n' || 'E3423 bestaat intussen weer';
  end if;
  if (select count(*) from public.edition_redirects where old_edition_id = 3423) <> 1
     or not exists (select 1 from public.edition_redirects where old_edition_id = 3423 and new_edition_id = 3326 and old_catalogue_number = '1793' and reason = 'Folio patroon B ronde 3: FS-003') then
    fouten := fouten || E'\n' || 'de doorverwijzing van E3423 naar E3326 is niet meer die van de portie';
  end if;
  if exists (select 1 from public.editions where id = 3085) then
    fouten := fouten || E'\n' || 'E3085 bestaat intussen weer';
  end if;
  if (select count(*) from public.edition_redirects where old_edition_id = 3085) <> 1
     or not exists (select 1 from public.edition_redirects where old_edition_id = 3085 and new_edition_id = 3708 and old_catalogue_number = '1459.0' and reason = 'Folio patroon B ronde 3: E3085') then
    fouten := fouten || E'\n' || 'de doorverwijzing van E3085 naar E3708 is niet meer die van de portie';
  end if;
  if (select count(*) from public.edition_contributors where edition_id = 3326 and contributor_id = 1543) <> 1
     or not exists (select 1 from public.edition_contributors where edition_id = 3326 and contributor_id = 1543 and role::text = 'Editor') then
    fouten := fouten || E'\n' || 'bijdrager 1543 op E3326 is niet meer die van de portie';
  end if;
  if exists (select 1 from public.sub_editions where id in (6900, 7566)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------
-- eerst de edities die weg waren, met hun id (overriding system value: ook als editions.id een identity-kolom is),
-- werken en bijdragers; hun subedities en foto's verwijzen er straks weer naar
delete from public.edition_redirects where old_edition_id in (3423, 3085);
insert into public.editions overriding system value
select (b.r).* from public.datacorrectie_fs_b3_backup_editions b where b.portie = '02' and (b.r).id in (3423, 3085);
insert into public.work_editions overriding system value
select (b.r).* from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '02';
insert into public.edition_contributors
select (b.r).* from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '02';
delete from public.edition_contributors where edition_id = 3326 and contributor_id = 1543 and role::text = 'Editor';
update public.photos ph
set edition_id = (b.r).edition_id, sub_edition_id = (b.r).sub_edition_id, is_main = (b.r).is_main
from public.datacorrectie_fs_b3_backup_photos b where b.portie = '02' and ph.id = (b.r).id;
delete from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions');
update public.sub_editions x set edition_id = (b.r).edition_id, limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, slipcase = (b.r).slipcase, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7242;
update public.sub_editions x set name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, slipcase = (b.r).slipcase, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7319;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, publication_year = (b.r).publication_year, binder = (b.r).binder, pages_description = (b.r).pages_description, notes = (b.r).notes
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 7320;
update public.sub_editions x set edition_id = (b.r).edition_id, limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, publication_year = (b.r).publication_year, pages_description = (b.r).pages_description, printer = (b.r).printer, binder = (b.r).binder, notes = (b.r).notes
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6899;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_b3_backup_subs b where b.portie = '02' and (b.r).id in (6900, 7566);
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_b3_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3326;
update public.editions x set series_id = (b.r).series_id
from public.datacorrectie_fs_b3_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3708;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'b3-herstel', 'P02', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (3326, 3708, 3423, 3085) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P02', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (7242, 7319, 7320, 6899, 6900, 7566) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P02', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_photos b left join public.photos x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (18540, 18541, 18542, 18543, 18544, 18545, 18546, 18547, 18548, 18549, 18550, 18551, 18552, 18553, 18554) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P02', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x
union all
select now(), 'b3-herstel', 'P02', 105, 'CONTROLE werken, bijdragers en doorverwijzingen van de teruggezette edities (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '02'
                and not exists (select 1 from public.work_editions w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.work_editions w where w.edition_id in (3423, 3085))
           - (select count(*) from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '02')
           + (select count(*) from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '02'
                and not exists (select 1 from public.edition_contributors w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.edition_contributors w where w.edition_id in (3423, 3085))
           - (select count(*) from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '02')
           + (select count(*) from public.edition_redirects where old_edition_id in (3423, 3085)) as n) x
union all
select now(), 'b3-herstel', 'P02', 106, 'CONTROLE toegevoegde bijdragers weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.edition_contributors where edition_id = 3326 and contributor_id = 1543) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'b3-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_b3_log where portie = '02';
delete from public.datacorrectie_fs_b3_backup_editions where portie = '02';
delete from public.datacorrectie_fs_b3_backup_subs where portie = '02';
delete from public.datacorrectie_fs_b3_backup_photos where portie = '02';
delete from public.datacorrectie_fs_b3_backup_work_editions where portie = '02';
delete from public.datacorrectie_fs_b3_backup_edition_contributors where portie = '02';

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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'b3-herstel';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
