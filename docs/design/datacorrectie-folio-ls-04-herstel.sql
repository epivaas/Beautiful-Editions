-- =====================================================================================================
-- Herstel van de Letterpress Shakespeare, portie 04 (datacorrectie-folio-ls-04.sql). Gegenereerd door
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
  if to_regclass('public.datacorrectie_fs_ls_log') is null or not exists (select 1 from public.datacorrectie_fs_ls_log where portie = '04') then
    raise exception 'Portie 04 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_ls_log where portie = '04' and tabel is not null;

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
  if not exists (select 1 from public.editions where id = 3309) then
    fouten := fouten || E'\n' || 'E3309 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3309) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3309 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3309), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3310) then
    fouten := fouten || E'\n' || 'E3310 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3310) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3310 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3310), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3331) then
    fouten := fouten || E'\n' || 'E3331 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3331) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3331 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3331), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3332) then
    fouten := fouten || E'\n' || 'E3332 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3332) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3332 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3332), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3405) then
    fouten := fouten || E'\n' || 'E3405 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3405) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3405 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3405), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3406) then
    fouten := fouten || E'\n' || 'E3406 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3406) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3406 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3406), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3407) then
    fouten := fouten || E'\n' || 'E3407 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3407) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3407 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3407), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3409) then
    fouten := fouten || E'\n' || 'E3409 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3409) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3409 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3409), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3477) then
    fouten := fouten || E'\n' || 'E3477 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3477) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3477 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3477), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7246) then
    fouten := fouten || E'\n' || 'S7246 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7246) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7246 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7246) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7246 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 notes: verwacht Only 1000 copies printed, numbered in harmony with earlie…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$355 × 257 × 22 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 size_dimensions: verwacht 355 × 257 × 22 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Quarter leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 binding_type: verwacht Quarter leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7246) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S7246 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7246) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7246 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7246), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7248) then
    fouten := fouten || E'\n' || 'S7248 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7248) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7248 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7248) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7248 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 notes: verwacht Only 1000 copies printed, numbered in harmony with earlie…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$355 × 257 × 20 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 size_dimensions: verwacht 355 × 257 × 20 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Quarter leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 binding_type: verwacht Quarter leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7248) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S7248 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7248) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7248 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7248), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7263) then
    fouten := fouten || E'\n' || 'S7263 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7263) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7263 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7263) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7263 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 notes: verwacht Only 1000 copies printed, numbered in harmony with earlie…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 size_dimensions: verwacht 355 × 256 × 20 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Quarter leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 binding_type: verwacht Quarter leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7263) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S7263 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7263) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7263 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7263), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7265) then
    fouten := fouten || E'\n' || 'S7265 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7265) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7265 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7265) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'S7265 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Only 1000 copies printed, numbered in harmony with earlier volumes in the series. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 notes: verwacht Only 1000 copies printed, numbered in harmony with earlie…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$355 × 256 × 20 mm.$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 size_dimensions: verwacht 355 × 256 × 20 mm., nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Quarter leather$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 binding_type: verwacht Quarter leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 7265) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S7265 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 7265) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S7265 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 7265), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7330) then
    fouten := fouten || E'\n' || 'S7330 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7330) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7330 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7330) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7330 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7330) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7330 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7330) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7330 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7330), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7332) then
    fouten := fouten || E'\n' || 'S7332 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7332) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7332 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7332) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7332 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7332) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7332 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7332) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7332 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7332), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7334) then
    fouten := fouten || E'\n' || 'S7334 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7334) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7334 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7334) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7334 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7334) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7334 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7334) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7334 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7334), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7336) then
    fouten := fouten || E'\n' || 'S7336 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7336) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7336 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7336) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7336 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7336) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7336 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7336) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7336 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7336), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7385) then
    fouten := fouten || E'\n' || 'S7385 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7385) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7385 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7385) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7385 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7385) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7385 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7385) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7385 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7385), 60), 'leeg');
    end if;
  end if;







  if exists (select 1 from public.sub_editions where id in (7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------




update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7246;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7248;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7263;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7265;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7330;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7332;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7334;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7336;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id = x.id and x.id = 7385;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_ls_backup_subs b where b.portie = '04' and (b.r).id in (7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386);
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3309;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3310;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3331;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3332;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3405;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3406;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3407;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3409;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '04' and (b.r).id = x.id and x.id = 3477;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls-herstel', 'P04', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '04' and (b.r).id in (3309, 3310, 3331, 3332, 3405, 3406, 3407, 3409, 3477) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P04', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '04' and (b.r).id in (7246, 7248, 7263, 7265, 7330, 7332, 7334, 7336, 7385, 7247, 7249, 7264, 7266, 7331, 7333, 7335, 7337, 7386) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P04', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select 0 as n) x
union all
select now(), 'ls-herstel', 'P04', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_ls_log where portie = '04';
delete from public.datacorrectie_fs_ls_backup_editions where portie = '04';
delete from public.datacorrectie_fs_ls_backup_subs where portie = '04';
delete from public.datacorrectie_fs_ls_backup_photos where portie = '04';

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
