-- =====================================================================================================
-- Herstel van B3, portie 01 (datacorrectie-folio-b3-01.sql). Gegenereerd door scripts/genereer-folio-b3.mjs.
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
  if to_regclass('public.datacorrectie_fs_b3_log') is null or not exists (select 1 from public.datacorrectie_fs_b3_log where portie = '01') then
    raise exception 'Portie 01 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_b3_log where portie = '01' and tabel is not null;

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
  if not exists (select 1 from public.editions where id = 3179) then
    fouten := fouten || E'\n' || 'E3179 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3179) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3179 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3179) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3179 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3179), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 5593) then
    fouten := fouten || E'\n' || 'S5593 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 5593) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S5593 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 5593) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'S5593 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Limited Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 name: verwacht Limited Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 5593) is distinct from (1250)::text then
      fouten := fouten || E'\n' || 'S5593 limited_edition_count: verwacht 1250, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Limited to 1250 copies$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 impression_label: verwacht Limited to 1250 copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.publication_year::text from public.sub_editions x where x.id = 5593) is distinct from (2005)::text then
      fouten := fouten || E'\n' || 'S5593 publication_year: verwacht 2005, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 5593) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S5593 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$263 × 167 × 55 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 size_dimensions: verwacht 263 × 167 × 55 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Full morocco$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 binding_type: verwacht Full morocco, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Ehrhardt with Caslon for display (pamphlet)$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 typeface: verwacht Ehrhardt with Caslon for display (pamphlet), nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.pages_description::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$[1] As item 817. [2] Pp. [1–4] 5–15 [16].$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 pages_description: verwacht [1] As item 817. [2] Pp. [1–4] 5–15 [16]., nu ' || coalesce(left((select x.pages_description::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Memminger MedienCentrum$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 printer: verwacht Memminger MedienCentrum, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$Real Lachenmaier$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 binder: verwacht Real Lachenmaier, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 5593) is distinct from ($nt$[1] The History and Adventures of the Renowned Don Quixote... Fourth printing. As catalogue number 817, but measuring 263 × 167 × 55 mm. Printed by Memminger MedienCentrum. Bound by Real Lachenmaier in full orange-brown morocco with a design in black, red and gold by Quentin Blake; dark red endleaves. An additional leaf bearing a colophon has been tipped in before the frontispiece. It reads in part 'This edition... has been published... to mark the 400th anniversary of Cervantes's masterpiece. It is limited to 1250 copies...' [2] Reading Don Quixote, comprising 'the windmills of his mind' – an essay by Miranda France, and a selection of comments by other writers... Sewn into red card wrappers, cover-label.$nt$ || chr(10) || $nt$u/wcarter: there is a six-page introduction by Robin Chapman and a 16-page 'Life of Cervantes' (by Tobias Smollett) preceding the text. The set is housed in a deep red Solander box (28 x 19.1 x 7.7 cm); the book's page tops are gilt, with dark red endleaves and a black ribbon page marker.$nt$)::text then
      fouten := fouten || E'\n' || 'S5593 notes: verwacht [1] The History and Adventures of the Renowned Don Quixot…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 5593), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7051) then
    fouten := fouten || E'\n' || 'S7051 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7051) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7051 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7051) is distinct from ($nt$Two volumes in a black clamshell box: [1] the text, 240 × 178 × 57 mm, pp. [i–vi] vii–xxxii, [1–2] 3–730 [731–736]; [2] Moby-Dick, a commentary by Harold Beaver, 241 × 176 × 27 mm, pp. [i–ii], [1–6] 7–306 [307–310].$nt$)::text then
      fouten := fouten || E'\n' || 'S7051 notes: verwacht Two volumes in a black clamshell box: [1] the text, 240 ×…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7051), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7052) then
    fouten := fouten || E'\n' || 'S7052 bestaat niet';
  else
    if (select x.publication_year::text from public.sub_editions x where x.id = 7052) is distinct from (2017)::text then
      fouten := fouten || E'\n' || 'S7052 publication_year: verwacht 2017, nu ' || coalesce(left((select x.publication_year::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.printer::text from public.sub_editions x where x.id = 7052) is distinct from ($nt$C & C Offset$nt$)::text then
      fouten := fouten || E'\n' || 'S7052 printer: verwacht C & C Offset, nu ' || coalesce(left((select x.printer::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.binder::text from public.sub_editions x where x.id = 7052) is distinct from ($nt$C & C Offset$nt$)::text then
      fouten := fouten || E'\n' || 'S7052 binder: verwacht C & C Offset, nu ' || coalesce(left((select x.binder::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7052) is distinct from ($nt$Moby-Dick, or the whale, Herman Melville, illustrations by Rockwell Kent. As catalogue number 1551 but with a new binding and without limitation. Printed and bound by C & C Offset in full dark gold buckram blocked in black and white with a new design; black endleaves decorated with gold strands. Black cloth slip case blocked in dark gold. u/wcarter: the 2009 limited edition was reproduced as a fine edition in 2017. The LibraryThing wiki describes it as grey metallic buckram blocked in white and black, black cloth slip case blocked in silver, 768 pp., 9½" × 6¾" (Folio 78: dark gold buckram, slip case blocked in dark gold).$nt$)::text then
      fouten := fouten || E'\n' || 'S7052 notes: verwacht Moby-Dick, or the whale, Herman Melville, illustrations b…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
    if (select x.publisher_url::text from public.sub_editions x where x.id = 7052) is distinct from ($nt$https://www.foliosociety.com/usa/moby-dick$nt$)::text then
      fouten := fouten || E'\n' || 'S7052 publisher_url: verwacht https://www.foliosociety.com/usa/moby-dick, nu ' || coalesce(left((select x.publisher_url::text from public.sub_editions x where x.id = 7052), 60), 'leeg');
    end if;
  end if;

  if (select count(*) from public.photos where sub_edition_id = 5593 and edition_id is null and id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412)) <> 26 then
    fouten := fouten || E'\n' || 'de 26 foto''s staan niet meer op S5593';
  end if;
  if (select count(*) from public.photos where sub_edition_id = 7052 and edition_id is null and id in (20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649)) <> 14 then
    fouten := fouten || E'\n' || 'de 14 foto''s staan niet meer op S7052';
  end if;




  if exists (select 1 from public.editions where id = 2889) then
    fouten := fouten || E'\n' || 'E2889 bestaat intussen weer';
  end if;
  if (select count(*) from public.edition_redirects where old_edition_id = 2889) <> 1
     or not exists (select 1 from public.edition_redirects where old_edition_id = 2889 and new_edition_id = 2506 and old_catalogue_number = '1259.0' and reason = 'Folio patroon B ronde 3: E2889') then
    fouten := fouten || E'\n' || 'de doorverwijzing van E2889 naar E2506 is niet meer die van de portie';
  end if;
  if exists (select 1 from public.editions where id = 3763) then
    fouten := fouten || E'\n' || 'E3763 bestaat intussen weer';
  end if;
  if (select count(*) from public.edition_redirects where old_edition_id = 3763) <> 1
     or not exists (select 1 from public.edition_redirects where old_edition_id = 3763 and new_edition_id = 3179 and old_catalogue_number = '2132' and reason = 'Folio patroon B ronde 3: FS-004') then
    fouten := fouten || E'\n' || 'de doorverwijzing van E3763 naar E3179 is niet meer die van de portie';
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
delete from public.edition_redirects where old_edition_id in (2889, 3763);
insert into public.editions overriding system value
select (b.r).* from public.datacorrectie_fs_b3_backup_editions b where b.portie = '01' and (b.r).id in (2889, 3763);
insert into public.work_editions overriding system value
select (b.r).* from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '01';
insert into public.edition_contributors
select (b.r).* from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '01';

update public.photos ph
set edition_id = (b.r).edition_id, sub_edition_id = (b.r).sub_edition_id, is_main = (b.r).is_main
from public.datacorrectie_fs_b3_backup_photos b where b.portie = '01' and ph.id = (b.r).id;

update public.sub_editions x set is_limited_edition = (b.r).is_limited_edition, limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, publication_year = (b.r).publication_year, clamshell = (b.r).clamshell, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, pages_description = (b.r).pages_description, printer = (b.r).printer, binder = (b.r).binder, notes = (b.r).notes
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 5593;
update public.sub_editions x set name = (b.r).name, notes = (b.r).notes
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 7051;
update public.sub_editions x set publication_year = (b.r).publication_year, printer = (b.r).printer, binder = (b.r).binder, notes = (b.r).notes, publisher_url = (b.r).publisher_url
from public.datacorrectie_fs_b3_backup_subs b where b.portie = '01' and (b.r).id = x.id and x.id = 7052;

update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_b3_backup_editions b where b.portie = '01' and (b.r).id = x.id and x.id = 3179;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'b3-herstel', 'P01', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (3179, 2889, 3763) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P01', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (5593, 7051, 7052) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P01', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_photos b left join public.photos x on x.id = (b.r).id
          where b.portie = '01' and (b.r).id in (14387, 14388, 14389, 14390, 14391, 14392, 14393, 14394, 14395, 14396, 14397, 14398, 14399, 14400, 14401, 14402, 14403, 14404, 14405, 14406, 14407, 14408, 14409, 14410, 14411, 14412, 20636, 20637, 20638, 20639, 20640, 20641, 20642, 20643, 20644, 20645, 20646, 20647, 20648, 20649) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'b3-herstel', 'P01', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x
union all
select now(), 'b3-herstel', 'P01', 105, 'CONTROLE werken, bijdragers en doorverwijzingen van de teruggezette edities (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '01'
                and not exists (select 1 from public.work_editions w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.work_editions w where w.edition_id in (2889, 3763))
           - (select count(*) from public.datacorrectie_fs_b3_backup_work_editions b where b.portie = '01')
           + (select count(*) from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '01'
                and not exists (select 1 from public.edition_contributors w where to_jsonb(w) = to_jsonb(b.r)))
           + (select count(*) from public.edition_contributors w where w.edition_id in (2889, 3763))
           - (select count(*) from public.datacorrectie_fs_b3_backup_edition_contributors b where b.portie = '01')
           + (select count(*) from public.edition_redirects where old_edition_id in (2889, 3763)) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'b3-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_b3_log where portie = '01';
delete from public.datacorrectie_fs_b3_backup_editions where portie = '01';
delete from public.datacorrectie_fs_b3_backup_subs where portie = '01';
delete from public.datacorrectie_fs_b3_backup_photos where portie = '01';
delete from public.datacorrectie_fs_b3_backup_work_editions where portie = '01';
delete from public.datacorrectie_fs_b3_backup_edition_contributors where portie = '01';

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
