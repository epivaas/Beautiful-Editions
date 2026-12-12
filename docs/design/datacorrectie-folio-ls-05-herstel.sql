-- =====================================================================================================
-- Herstel van de Letterpress Shakespeare, portie 05 (datacorrectie-folio-ls-05.sql). Gegenereerd door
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
  if to_regclass('public.datacorrectie_fs_ls_log') is null or not exists (select 1 from public.datacorrectie_fs_ls_log where portie = '05') then
    raise exception 'Portie 05 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_ls_log where portie = '05' and tabel is not null;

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
  if not exists (select 1 from public.editions where id = 3478) then
    fouten := fouten || E'\n' || 'E3478 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3478) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3478 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3478), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3491) then
    fouten := fouten || E'\n' || 'E3491 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3491) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3491 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3491), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3492) then
    fouten := fouten || E'\n' || 'E3492 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3492) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3492 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3492), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3521) then
    fouten := fouten || E'\n' || 'E3521 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3521) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3521 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3521), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3522) then
    fouten := fouten || E'\n' || 'E3522 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3522) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3522 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3522), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3548) then
    fouten := fouten || E'\n' || 'E3548 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3548) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3548 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3548) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3548 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3548), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3549) then
    fouten := fouten || E'\n' || 'E3549 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3549) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3549 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3549) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3549 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3549), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3550) then
    fouten := fouten || E'\n' || 'E3550 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3550) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3550 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3550) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3550 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3550), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3551) then
    fouten := fouten || E'\n' || 'E3551 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3551) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3551 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3551) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3551 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3551), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7387) then
    fouten := fouten || E'\n' || 'S7387 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7387) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7387 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7387) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7387 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7387) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7387 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7387) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7387 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7387), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7392) then
    fouten := fouten || E'\n' || 'S7392 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7392) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7392 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7392) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7392 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7392) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7392 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7392) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7392 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7392), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7394) then
    fouten := fouten || E'\n' || 'S7394 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7394) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7394 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7394) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7394 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7394) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7394 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7394) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7394 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7394), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7426) then
    fouten := fouten || E'\n' || 'S7426 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7426) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7426 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7426) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7426 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7426) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7426 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7426) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7426 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7426), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7428) then
    fouten := fouten || E'\n' || 'S7428 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7428) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7428 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7428) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7428 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7428) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7428 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7428) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7428 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7428), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7457) then
    fouten := fouten || E'\n' || 'S7457 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7457) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7457 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7457) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7457 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7457) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7457 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7457) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7457 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7457), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7459) then
    fouten := fouten || E'\n' || 'S7459 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7459) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7459 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7459) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7459 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7459) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7459 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7459) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7459 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7459), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7461) then
    fouten := fouten || E'\n' || 'S7461 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7461) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7461 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7461) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7461 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7461) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7461 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7461) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7461 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7461), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7463) then
    fouten := fouten || E'\n' || 'S7463 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7463) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7463 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7463) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7463 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7463) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7463 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7463) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7463 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7463), 60), 'leeg');
    end if;
  end if;







  if exists (select 1 from public.sub_editions where id in (7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------




update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7387;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7392;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7394;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7426;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7428;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7457;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7459;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7461;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id = x.id and x.id = 7463;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_ls_backup_subs b where b.portie = '05' and (b.r).id in (7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464);
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3478;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3491;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3492;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3521;
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3522;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3548;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3549;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3550;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '05' and (b.r).id = x.id and x.id = 3551;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls-herstel', 'P05', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '05' and (b.r).id in (3478, 3491, 3492, 3521, 3522, 3548, 3549, 3550, 3551) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P05', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '05' and (b.r).id in (7387, 7392, 7394, 7426, 7428, 7457, 7459, 7461, 7463, 7388, 7393, 7395, 7427, 7429, 7458, 7460, 7462, 7464) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P05', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select 0 as n) x
union all
select now(), 'ls-herstel', 'P05', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_ls_log where portie = '05';
delete from public.datacorrectie_fs_ls_backup_editions where portie = '05';
delete from public.datacorrectie_fs_ls_backup_subs where portie = '05';
delete from public.datacorrectie_fs_ls_backup_photos where portie = '05';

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
