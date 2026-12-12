-- =====================================================================================================
-- Datacorrectie The Folio Society, Letterpress Shakespeare, portie 01 van 05 (proef): 1 editie, 1 nieuwe Lettered.
-- Gegenereerd door scripts/genereer-folio-ls.mjs uit de momentopname folio-ls-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten: folio-letterpress-shakespeare.md.
--
-- Per editie: de editie wordt een container (vlag false, oplage leeg; de vier van 2007 ook clamshell true, slipcase
-- false en de maat van het begeleidingsdeel in de notes). .1 wordt Numbered met label "Limited to N numbered copies",
-- lege fysieke velden van de editie en notes (nummering "in harmony" bij de 1000, en het begeleidingsdeel). .2, het
-- begeleidingsdeel, verdwijnt; waar de bron lettered noemt, komt een nieuwe Lettered .2 in dezelfde transactie.
--
--   E3052 The Tempest
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/3052 (Numbered Edition en Lettered Edition, geen standard-kaart, geen printings).
--   Terugzetten: datacorrectie-folio-ls-01-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E3052: E3052 is_limited_edition true → false; limited_edition_count 3750 → leeg
--   E3052: S6849 limited_state_id leeg → 2; name leeg → Numbered Edition; impression_label Volume [1]: the limited letterpress edition of the play (… → Limited to 3750 numbered copies; notes leeg → Issued in a two-volume clamshell box with a companion vol…
--   E3052: nieuwe subeditie 1426.2 Lettered Edition (25)
--   E3052: S6850 (1426.2) weg
--   E3052: 9 foto's E3052 → S6849
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_ls_log (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists public.datacorrectie_fs_ls_backup_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_ls_backup_subs as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_ls_backup_photos as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_ls_log enable row level security;
alter table public.datacorrectie_fs_ls_backup_editions enable row level security;
alter table public.datacorrectie_fs_ls_backup_subs enable row level security;
alter table public.datacorrectie_fs_ls_backup_photos enable row level security;
alter table public.datacorrectie_fs_rapport enable row level security;

create temp table fd_nieuw (sleutel text primary key, tabel text not null, id int not null, groep text not null) on commit drop;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf (stoppen met een fout; er is dan nog niets gewijzigd)
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  fouten text := '';
  bezet text;
  fk record;
  n int;
begin
  if exists (select 1 from public.datacorrectie_fs_ls_log where portie = '01') then
    raise exception 'Portie 01 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 3052) then
    fouten := fouten || E'\n' || 'E3052: E3052 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3052) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3052: E3052 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3052) is distinct from ($nt$1426.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3052: E3052 catalogue_number: verwacht 1426.0, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3052) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3052: E3052 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3052) is distinct from (3750)::text then
      fouten := fouten || E'\n' || 'E3052: E3052 limited_edition_count: verwacht 3750, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3052), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6849) then
    fouten := fouten || E'\n' || 'E3052: S6849 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6849) is distinct from (3052)::text then
      fouten := fouten || E'\n' || 'E3052: S6849 edition_id: verwacht 3052, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6849) is distinct from ($nt$1426.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3052: S6849 catalogue_number: verwacht 1426.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6849) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3052: S6849 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 6849) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3052: S6849 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 6849) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3052: S6849 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 6849) is distinct from ($nt$Volume [1]: the limited letterpress edition of the play (3750 numbered copies for sale to members and 25 lettered copies not for sale), quarter goatskin with marbled paper boards, in a two-volume clamshell box$nt$)::text then
      fouten := fouten || E'\n' || 'E3052: S6849 impression_label: verwacht Volume [1]: the limited letterpress edition of the play (…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
    if (select x.notes::text from public.sub_editions x where x.id = 6849) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3052: S6849 notes: verwacht leeg, nu ' || coalesce(left((select x.notes::text from public.sub_editions x where x.id = 6849), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 6850) then
    fouten := fouten || E'\n' || 'E3052: S6850 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 6850) is distinct from (3052)::text then
      fouten := fouten || E'\n' || 'E3052: S6850 (gaat weg) edition_id: verwacht 3052, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 6850), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 6850) is distinct from ($nt$1426.2$nt$)::text then
      fouten := fouten || E'\n' || 'E3052: S6850 (gaat weg) catalogue_number: verwacht 1426.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 6850), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 6850) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3052: S6850 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 6850), 60), 'leeg');
    end if;
  end if;
  if (select count(*) from public.photos where edition_id = 3052 and sub_edition_id is null) <> 9
     or exists (select 1 from public.photos where edition_id = 3052 and sub_edition_id is null and id not in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624)) then
    fouten := fouten || E'\n' || 'E3052: E3052 heeft niet precies de 9 foto''s van de momentopname';
  end if;
  if exists (select 1 from public.photos where edition_id = 3052 and sub_edition_id is not null) then
    fouten := fouten || E'\n' || 'E3052: E3052 heeft foto''s die aan een editie én een subeditie hangen';
  end if;
  if (select count(*) filter (where is_main) from public.photos where sub_edition_id = 6849) <> 0 then
    fouten := fouten || E'\n' || 'E3052: S6849 heeft niet 0 hoofdfoto''s zoals in de momentopname';
  end if;
  if exists (select 1 from public.photos where sub_edition_id = 6850) then
    fouten := fouten || E'\n' || 'E3052: S6850 (gaat weg) heeft foto''s';
  end if;
  select string_agg(x.wat, '; ') into bezet from (
    select 'subeditie S' || s.id || ' van E' || s.edition_id as wat from public.sub_editions s
    where regexp_replace(trim(s.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1426.2$nt$::text), '\.0$', '') and s.id not in (6850)
    union all
    select 'editie E' || e.id from public.editions e where regexp_replace(trim(e.catalogue_number::text), '\.0$', '') = regexp_replace(trim($nt$1426.2$nt$::text), '\.0$', '')
  ) x;
  if bezet is not null then
    fouten := fouten || E'\n' || 'E3052: nummer 1426.2 is al in gebruik: ' || bezet;
  end if;
  if (select name from public.limited_states where id = 2) is distinct from 'Numbered' then
    fouten := fouten || E'\n' || 'limited_states 2 is niet "Numbered"';
  end if;
  if (select name from public.limited_states where id = 1) is distinct from 'Lettered' then
    fouten := fouten || E'\n' || 'limited_states 1 is niet "Lettered"';
  end if;

  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[6850];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een subeditie die weggaat'; end if;
  end loop;


  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_ls_backup_editions (backup_at, portie, groep, r)
select now(), '01', 'ls', e from public.editions e where e.id in (3052);
insert into public.datacorrectie_fs_ls_backup_subs (backup_at, portie, groep, r)
select now(), '01', 'ls', s from public.sub_editions s where s.id in (6849, 6850);
insert into public.datacorrectie_fs_ls_backup_photos (backup_at, portie, groep, r)
select now(), '01', 'ls', ph from public.photos ph where ph.id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624);

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '01', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (6850);

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3052;   -- E3052

update public.sub_editions set limited_state_id = 2,
    name = $nt$Numbered Edition$nt$,
    impression_label = $nt$Limited to 3750 numbered copies$nt$,
    notes = $nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$
where id = 6849;   -- E3052

-- E3052: nieuwe subeditie E3052-lettered (1426.2)
with x as (
  insert into public.sub_editions (edition_id, is_limited_edition, limited_state_id, name, limited_edition_count, impression_label, catalogue_number, sequence_number, slipcase, dustjacket, clamshell)
  values (3052, true, 1, $nt$Lettered Edition$nt$, 25, $nt$25 lettered copies not for sale$nt$, $nt$1426.2$nt$, 2, false, false, false)
  returning id
)
insert into fd_nieuw (sleutel, tabel, id, groep) select 'E3052-lettered', 'sub_editions', id, 'E3052' from x;

-- E3052: de 9 eigen foto's van E3052 naar S6849; is_main blijft alleen als S6849 er nog geen heeft
update public.photos ph
set sub_edition_id = 6849,
    edition_id = null,
    is_main = case when 0 > 0 then false else ph.is_main end
where ph.edition_id = 3052 and sub_edition_id is null and ph.id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624);

insert into public.datacorrectie_fs_ls_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '01', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'ls', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'ls', 'E3052', 101, 'CONTROLE E3052: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3052), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3052) is true
union all
select now(), 'ls', 'E3052', 102, 'CONTROLE E3052: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3052), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_ls_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3052) is true
union all
select now(), 'ls', 'E3052', 101, 'CONTROLE S6849: limited_state_id, name, impression_label, notes zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end), ''), 'ok') from public.sub_editions x where x.id = 6849), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (2)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Numbered Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 3750 numbered copies$nt$)::text then 'impression_label' end, case when x.notes::text is distinct from ($nt$Issued in a two-volume clamshell box with a companion volume: the Oxford University Press edition of the same text in a special Folio binding, which was available to purchase separately in 2016.$nt$)::text then 'notes' end) = '' from public.sub_editions x where x.id = 6849) is true
union all
select now(), 'ls', 'E3052', 102, 'CONTROLE S6849: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 6849), (select (to_jsonb(x) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name', 'impression_label', 'notes']::text[])
        from public.sub_editions x join public.datacorrectie_fs_ls_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 6849) is true
union all
select now(), 'ls', 'E3052', 103, 'CONTROLE nieuwe subeditie E3052-lettered: alle velden', null, (select coalesce(nullif(concat_ws(', ', case when x.edition_id::text is distinct from (3052)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1426.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end), ''), 'ok') from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3052-lettered')), (select concat_ws(', ', case when x.edition_id::text is distinct from (3052)::text then 'edition_id' end, case when x.is_limited_edition::text is distinct from (true)::text then 'is_limited_edition' end, case when x.limited_state_id::text is distinct from (1)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Lettered Edition$nt$)::text then 'name' end, case when x.limited_edition_count::text is distinct from (25)::text then 'limited_edition_count' end, case when x.impression_label::text is distinct from ($nt$25 lettered copies not for sale$nt$)::text then 'impression_label' end, case when x.catalogue_number::text is distinct from ($nt$1426.2$nt$)::text then 'catalogue_number' end, case when x.sequence_number::text is distinct from (2)::text then 'sequence_number' end, case when x.slipcase::text is distinct from (false)::text then 'slipcase' end, case when x.dustjacket::text is distinct from (false)::text then 'dustjacket' end, case when x.clamshell::text is distinct from (false)::text then 'clamshell' end) = '' from public.sub_editions x where x.id = (select id from fd_nieuw where sleutel = 'E3052-lettered')) is true
union all
select now(), 'ls', 'E3052', 105, 'CONTROLE S6850 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 6850) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 6850)
union all
select now(), 'ls', 'E3052', 106, 'CONTROLE foto''s: 9 van E3052 op S6849, geen meer op E3052 (op S6849 / op E3052 / hoofd op S6849)', '9 op E3052', (select count(*) from public.photos where sub_edition_id = 6849 and id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624)) || ' / ' || (select count(*) from public.photos where edition_id = 3052) || ' / ' || (select count(*) from public.photos where sub_edition_id = 6849 and is_main), (select count(*) from public.photos where sub_edition_id = 6849 and edition_id is null and id in (16616, 16617, 16618, 16619, 16620, 16621, 16622, 16623, 16624)) = 9
       and (select count(*) from public.photos where edition_id = 3052) = 0
       and (select count(*) from public.photos where sub_edition_id = 6849 and is_main) = 1
union all
select now(), 'ls', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 1 - 1 from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', t.edities::text, (select count(*) from public.editions)::text, (select count(*) from public.editions) = t.edities + 0 - 0 from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 902, 'CONTROLE foto''s in de hele database', t.fotos::text, (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos from fd_totaal_voor t
union all
select now(), 'ls', 'ALLE', 903, 'CONTROLE foto''s zonder eigenaar (hele database)', null, (select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text, not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null);

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || case when nr >= 100 then case when ok then '  ok' else '  FOUT' end else '' end
                    || coalesce(E'\n    na: ' || na, ''), E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'ls';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 01):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'ls' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'ls')
-- order by groep, nr;
