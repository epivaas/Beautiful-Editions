-- =====================================================================================================
-- Herstel van de Letterpress Shakespeare, portie 03 (datacorrectie-folio-ls-03.sql). Gegenereerd door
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
  if to_regclass('public.datacorrectie_fs_ls_log') is null or not exists (select 1 from public.datacorrectie_fs_ls_log where portie = '03') then
    raise exception 'Portie 03 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_ls_log where portie = '03' and tabel is not null;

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
  if not exists (select 1 from public.editions where id = 3180) then
    fouten := fouten || E'\n' || 'E3180 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3180) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3180 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3180), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3193) then
    fouten := fouten || E'\n' || 'E3193 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3193) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3193 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3193) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3193 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3193), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3197) then
    fouten := fouten || E'\n' || 'E3197 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3197) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3197 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3197) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3197 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3197), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3205) then
    fouten := fouten || E'\n' || 'E3205 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3205) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3205 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3205) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3205 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3205), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3212) then
    fouten := fouten || E'\n' || 'E3212 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3212) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3212 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3212) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3212 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3212), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3250) then
    fouten := fouten || E'\n' || 'E3250 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3250) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3250 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3250) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3250 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3250), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3265) then
    fouten := fouten || E'\n' || 'E3265 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3265) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3265 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3265) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3265 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3265), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3280) then
    fouten := fouten || E'\n' || 'E3280 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3280) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3280 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3280) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3280 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3280), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3281) then
    fouten := fouten || E'\n' || 'E3281 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3281) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3281 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3281) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3281 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3281), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7053) then
    fouten := fouten || E'\n' || 'S7053 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7053) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7053 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7053) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7053 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7053) is distinct from (1980)::text then
      fouten := fouten || E'\n' || 'S7053 limited_edition_count: verwacht 1980, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7053) is distinct from ($nt$Limited to 1980 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7053 impression_label: verwacht Limited to 1980 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7053) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7053 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7053), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7066) then
    fouten := fouten || E'\n' || 'S7066 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7066) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7066 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7066) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7066 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7066) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7066 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7066) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7066 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7066), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7071) then
    fouten := fouten || E'\n' || 'S7071 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7071) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7071 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7071) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7071 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7071) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7071 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7071) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7071 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7071), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7090) then
    fouten := fouten || E'\n' || 'S7090 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7090) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7090 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7090) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7090 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7090) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7090 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7090) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7090 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7090), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7106) then
    fouten := fouten || E'\n' || 'S7106 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7106) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S7106 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7106) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7106 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7106) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7106 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7106) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7106 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7106), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7166) then
    fouten := fouten || E'\n' || 'S7166 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7166) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7166 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7166) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7166 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7166) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7166 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7166), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7183) then
    fouten := fouten || E'\n' || 'S7183 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7183) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7183 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7183) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7183 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7183) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7183 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7183), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7197) then
    fouten := fouten || E'\n' || 'S7197 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7197) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7197 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7197) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7197 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7197) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7197 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7197), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7199) then
    fouten := fouten || E'\n' || 'S7199 bestaat niet';
  else
    if (select x.name::text from public.sub_editions x where x.id = 7199) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S7199 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7199) is distinct from ($nt$Limited to 1000 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S7199 impression_label: verwacht Limited to 1000 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 7199) is distinct from ($nt$The leaf following the title-page reads in part ‘Only 1000 copies of this edition have been printed, but they are numbered in harmony with earlier volumes in the series, and therefore may bear a higher number’. Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S7199 notes: verwacht The leaf following the title-page reads in part ‘Only 100…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 7199), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3180-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3180)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1552.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3180-lettered bestaat niet meer of is gewijzigd';
  end if;

  if exists (select 1 from public.photos where sub_edition_id in ((select id from hs_nieuw where sleutel = 'E3180-lettered'))) then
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


  if exists (select 1 from public.sub_editions where id in (7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200)) then
    fouten := fouten || E'\n' || 'een subeditie die weg was, bestaat weer';
  end if;
  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Herstel (omgekeerde volgorde)
-- -----------------------------------------------------------------------------------------------------



delete from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions');
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7053;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7066;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7071;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7090;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7106;
update public.sub_editions x set name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7166;
update public.sub_editions x set name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7183;
update public.sub_editions x set name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7197;
update public.sub_editions x set name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id = x.id and x.id = 7199;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_ls_backup_subs b where b.portie = '03' and (b.r).id in (7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200);
update public.editions x set is_limited_edition = (b.r).is_limited_edition
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3180;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3193;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3197;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3205;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3212;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3250;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3265;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3280;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '03' and (b.r).id = x.id and x.id = 3281;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls-herstel', 'P03', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '03' and (b.r).id in (3180, 3193, 3197, 3205, 3212, 3250, 3265, 3280, 3281) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P03', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '03' and (b.r).id in (7053, 7066, 7071, 7090, 7106, 7166, 7183, 7197, 7199, 7054, 7067, 7072, 7091, 7107, 7167, 7184, 7198, 7200) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P03', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select 0 as n) x
union all
select now(), 'ls-herstel', 'P03', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_ls_log where portie = '03';
delete from public.datacorrectie_fs_ls_backup_editions where portie = '03';
delete from public.datacorrectie_fs_ls_backup_subs where portie = '03';
delete from public.datacorrectie_fs_ls_backup_photos where portie = '03';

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
