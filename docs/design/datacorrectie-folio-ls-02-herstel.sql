-- =====================================================================================================
-- Herstel van de Letterpress Shakespeare, portie 02 (datacorrectie-folio-ls-02.sql). Gegenereerd door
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
  if to_regclass('public.datacorrectie_fs_ls_log') is null or not exists (select 1 from public.datacorrectie_fs_ls_log where portie = '02') then
    raise exception 'Portie 02 staat niet in het logboek: er is niets te herstellen.';
  end if;
end $$;

create temp table hs_nieuw on commit drop as
select sleutel, tabel, id from public.datacorrectie_fs_ls_log where portie = '02' and tabel is not null;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  fk record;
  n int;
begin
  if (select count(*) from hs_nieuw) <> 10 then
    fouten := fouten || E'\n' || 'het logboek heeft niet 10 nieuwe rijen';
  end if;
  if not exists (select 1 from public.editions where id = 2984) then
    fouten := fouten || E'\n' || 'E2984 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 2984) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2984 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 2984) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E2984 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 2984) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2984 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 2984) is distinct from ($nt$The letterpress Shakespeare, Hamlet: dark red two-volume clamshell box, leather spine-label. Vol. [1]: edited by G.R. Hibbard, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 1987. A small number of members opted for a slip case instead of the clamshell box, an option offered throughout the Letterpress Shakespeare series. Vol. [2]: a special-binding trade edition to accompany the Letterpress Shakespeare, printed by the Saint Edmundsbury Press, full dark red buckram with paper label on front board, inserted in a recess beneath the first volume; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 30 mm (Folio 78).$nt$)::text then
      fouten := fouten || E'\n' || 'E2984 notes: verwacht The letterpress Shakespeare, Hamlet: dark red two-volume …, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 2984), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3003) then
    fouten := fouten || E'\n' || 'E3003 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3003) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3003 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3003) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3003 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3003) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3003 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3003) is distinct from ($nt$The letterpress Shakespeare, King Lear: dark red two-volume clamshell box. Vol. [1]: edited by Stanley Wells on the basis of a text prepared by Gary Taylor, typeset by Gloucester Typesetting Services, printed letterpress by Hand and Eye on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; dark red endleaves; text based on the edition originally published by the Clarendon Press in 2000. Vol. [2]: accompanying trade-binding volume 'the history of King Lear', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 31 mm (Folio 78).$nt$)::text then
      fouten := fouten || E'\n' || 'E3003 notes: verwacht The letterpress Shakespeare, King Lear: dark red two-volu…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3003), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3011) then
    fouten := fouten || E'\n' || 'E3011 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3011) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3011 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3011) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3011 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3011) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3011 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3011) is distinct from ($nt$The letterpress Shakespeare, Macbeth: dark red two-volume clamshell box. Vol. [1]: edited by Nicholas Brooke, typeset by Gloucester Typesetting Services, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by the Clarendon Press in 1990. Vol. [2]: accompanying trade-binding volume 'the tragedy of Macbeth', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 143 × 26 mm (Folio 78).$nt$)::text then
      fouten := fouten || E'\n' || 'E3011 notes: verwacht The letterpress Shakespeare, Macbeth: dark red two-volume…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3011), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3038) then
    fouten := fouten || E'\n' || 'E3038 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3038) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3038 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.slipcase::text from public.editions x where x.id = 3038) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3038 slipcase: verwacht false, nu ' || coalesce(left((select x.slipcase::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.editions x where x.id = 3038) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3038 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
    if (select x.notes::text from public.editions x where x.id = 3038) is distinct from ($nt$The letterpress Shakespeare, Othello: dark red two-volume clamshell box. Vol. [1]: edited by Michael Neill, typeset by Gloucester Typesetting Services and Offizin Haag-Drugulin, printed by Offizin Haag-Drugulin on Zerkall mould-made paper, bound by hand at Real Lachenmaier in quarter dark red Nigerian goatskin leather with marbled paper boards by Ann Muir and top edge gilding; text based on the edition originally published by Oxford University Press in 2006. Vol. [2]: accompanying trade-binding volume 'Othello, the Moor of Venice', printed by the Saint Edmundsbury Press, full dark red buckram; produced 2007 to accompany the Letterpress Shakespeare; available to purchase separately from 2016. Vol. [2] measures 222 × 142 × 31 mm (Folio 78).$nt$)::text then
      fouten := fouten || E'\n' || 'E3038 notes: verwacht The letterpress Shakespeare, Othello: dark red two-volume…, nu ' || coalesce(left((select x.notes::text from public.editions x where x.id = 3038), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3063) then
    fouten := fouten || E'\n' || 'E3063 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3063) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3063 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3063) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3063 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3063), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3072) then
    fouten := fouten || E'\n' || 'E3072 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3072) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3072 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3072) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3072 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3072), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3110) then
    fouten := fouten || E'\n' || 'E3110 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3110) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3110 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3110) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3110 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3110), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3111) then
    fouten := fouten || E'\n' || 'E3111 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3111) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3111 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3111) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3111 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3111), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3125) then
    fouten := fouten || E'\n' || 'E3125 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3125) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3125 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3125) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3125 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3125), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3132) then
    fouten := fouten || E'\n' || 'E3132 bestaat niet';
  else
    if (select x.is_limited_edition::text from public.editions x where x.id = 3132) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3132 is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3132) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3132 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3132), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6732) then
    fouten := fouten || E'\n' || 'S6732 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6732) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6732 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6732) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'S6732 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$355 × 255 × 23 mm$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 size_dimensions: verwacht 355 × 255 × 23 mm, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Quarter goatskin leather$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 binding_type: verwacht Quarter goatskin leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6732) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S6732 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6732) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S6732 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6732), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6748) then
    fouten := fouten || E'\n' || 'S6748 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6748) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6748 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6748) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'S6748 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$355 × 255 × 21 mm$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 size_dimensions: verwacht 355 × 255 × 21 mm, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Quarter goatskin leather$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 binding_type: verwacht Quarter goatskin leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6748) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S6748 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6748) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S6748 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6748), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6761) then
    fouten := fouten || E'\n' || 'S6761 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6761) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6761 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6761) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'S6761 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$355 × 255 × 19 mm$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 size_dimensions: verwacht 355 × 255 × 19 mm, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Quarter goatskin leather$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 binding_type: verwacht Quarter goatskin leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6761) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S6761 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6761) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S6761 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6761), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6786) then
    fouten := fouten || E'\n' || 'S6786 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6786) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6786 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 6786) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'S6786 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.size_dimensions::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$355 × 258 × 21 mm$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 size_dimensions: verwacht 355 × 258 × 21 mm, nu ' || coalesce(left((select x.size_dimensions::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.binding_type::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Quarter goatskin leather$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 binding_type: verwacht Quarter goatskin leather, nu ' || coalesce(left((select x.binding_type::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.typeface::text from public.sub_editions x where x.id = 6786) is distinct from ($nt$Baskerville$nt$)::text then
      fouten := fouten || E'\n' || 'S6786 typeface: verwacht Baskerville, nu ' || coalesce(left((select x.typeface::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
    if (select x.clamshell::text from public.sub_editions x where x.id = 6786) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'S6786 clamshell: verwacht true, nu ' || coalesce(left((select x.clamshell::text from public.sub_editions x where x.id = 6786), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6868) then
    fouten := fouten || E'\n' || 'S6868 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6868) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6868 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6868) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6868 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6868) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6868 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6868) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6868 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6868), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6877) then
    fouten := fouten || E'\n' || 'S6877 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6877) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6877 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6877) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6877 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6877) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6877 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6877) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6877 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6877), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6940) then
    fouten := fouten || E'\n' || 'S6940 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6940) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6940 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6940) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6940 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6940) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6940 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6940) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6940 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6940), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6942) then
    fouten := fouten || E'\n' || 'S6942 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6942) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6942 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6942) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6942 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6942) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6942 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6942) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6942 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6942), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6957) then
    fouten := fouten || E'\n' || 'S6957 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6957) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6957 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6957) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6957 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6957) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6957 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6957) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6957 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6957), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6963) then
    fouten := fouten || E'\n' || 'S6963 bestaat niet';
  else
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6963) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'S6963 limited_state_id: verwacht 2, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6963) is distinct from ($nt$Numbered Edition$nt$)::text then
      fouten := fouten || E'\n' || 'S6963 name: verwacht Numbered Edition, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6963) is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then
      fouten := fouten || E'\n' || 'S6963 impression_label: verwacht Limited to 3750 numbered copies, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6963) is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then
      fouten := fouten || E'\n' || 'S6963 notes: verwacht Issued in a two-volume clamshell box with a companion vol…, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6963), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E2984-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (2984)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1358.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E2984-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3003-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3003)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1377.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3003-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3011-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3011)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1385.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3011-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3038-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3038)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1412.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3038-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3063-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3063)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1437.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3063-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3072-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3072)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1446.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3072-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3110-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3110)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1484.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3110-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3111-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3111)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1485.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3111-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3125-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3125)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1499.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3125-lettered bestaat niet meer of is gewijzigd';
  end if;
  if not exists (select 1 from public.sub_editions x where x.id = (select id from hs_nieuw where sleutel = 'E3132-lettered') and concat_ws(', ', case when x.edition_id::text is distinct from (3132)::text then 'edition_id' end, case when x.catalogue_number::text is distinct from ($nt$1506.2$nt$)::text then 'catalogue_number' end) = '') then
    fouten := fouten || E'\n' || 'E3132-lettered bestaat niet meer of is gewijzigd';
  end if;

  if exists (select 1 from public.photos where sub_edition_id in ((select id from hs_nieuw where sleutel = 'E2984-lettered'), (select id from hs_nieuw where sleutel = 'E3003-lettered'), (select id from hs_nieuw where sleutel = 'E3011-lettered'), (select id from hs_nieuw where sleutel = 'E3038-lettered'), (select id from hs_nieuw where sleutel = 'E3063-lettered'), (select id from hs_nieuw where sleutel = 'E3072-lettered'), (select id from hs_nieuw where sleutel = 'E3110-lettered'), (select id from hs_nieuw where sleutel = 'E3111-lettered'), (select id from hs_nieuw where sleutel = 'E3125-lettered'), (select id from hs_nieuw where sleutel = 'E3132-lettered'))) then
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


  if exists (select 1 from public.sub_editions where id in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964)) then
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
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6732;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6748;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6761;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, limited_edition_count = (b.r).limited_edition_count, impression_label = (b.r).impression_label, notes = (b.r).notes, size_dimensions = (b.r).size_dimensions, binding_type = (b.r).binding_type, typeface = (b.r).typeface, clamshell = (b.r).clamshell
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6786;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6868;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6877;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6940;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6942;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6957;
update public.sub_editions x set limited_state_id = (b.r).limited_state_id, name = (b.r).name, impression_label = (b.r).impression_label, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id = x.id and x.id = 6963;
insert into public.sub_editions overriding system value
select (b.r).* from public.datacorrectie_fs_ls_backup_subs b where b.portie = '02' and (b.r).id in (6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964);
update public.editions x set is_limited_edition = (b.r).is_limited_edition, slipcase = (b.r).slipcase, clamshell = (b.r).clamshell, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 2984;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, slipcase = (b.r).slipcase, clamshell = (b.r).clamshell, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3003;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, slipcase = (b.r).slipcase, clamshell = (b.r).clamshell, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3011;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, slipcase = (b.r).slipcase, clamshell = (b.r).clamshell, notes = (b.r).notes
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3038;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3063;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3072;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3110;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3111;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3125;
update public.editions x set is_limited_edition = (b.r).is_limited_edition, limited_edition_count = (b.r).limited_edition_count
from public.datacorrectie_fs_ls_backup_editions b where b.portie = '02' and (b.r).id = x.id and x.id = 3132;


-- -----------------------------------------------------------------------------------------------------
-- 4. Controles achteraf: alles weer exact zoals in de back-up
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls-herstel', 'P02', 101, 'CONTROLE edities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_editions b left join public.editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (2984, 3003, 3011, 3038, 3063, 3072, 3110, 3111, 3125, 3132) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P02', 102, 'CONTROLE subedities gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select (select count(*) from public.datacorrectie_fs_ls_backup_subs b left join public.sub_editions x on x.id = (b.r).id
          where b.portie = '02' and (b.r).id in (6732, 6748, 6761, 6786, 6868, 6877, 6940, 6942, 6957, 6963, 6733, 6749, 6762, 6787, 6869, 6878, 6941, 6943, 6958, 6964) and (x.id is null or to_jsonb(x) is distinct from to_jsonb(b.r))) as n) x
union all
select now(), 'ls-herstel', 'P02', 103, 'CONTROLE foto''s gelijk aan de back-up (afwijkend)', null, x.n::text, x.n = 0
from (select 0 as n) x
union all
select now(), 'ls-herstel', 'P02', 104, 'CONTROLE nieuwe rijen weg (nog aanwezig)', null, x.n::text, x.n = 0
from (select (select count(*) from public.sub_editions where id in (select id from hs_nieuw where tabel = 'sub_editions'))
           + (select count(*) from public.editions where id in (select id from hs_nieuw where tabel = 'editions')) as n) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' → ' || coalesce(na, ''), E'\n' order by groep, nr) into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls-herstel' and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

delete from public.datacorrectie_fs_ls_log where portie = '02';
delete from public.datacorrectie_fs_ls_backup_editions where portie = '02';
delete from public.datacorrectie_fs_ls_backup_subs where portie = '02';
delete from public.datacorrectie_fs_ls_backup_photos where portie = '02';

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
