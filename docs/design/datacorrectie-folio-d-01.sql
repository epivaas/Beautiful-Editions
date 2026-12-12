-- =====================================================================================================
-- Datacorrectie The Folio Society, ronde D, portie 01 van 02: de vijf eenvoudige (E796, E1277, E327, E2003, E3400).
-- Gegenereerd door scripts/genereer-folio-d.mjs uit de momentopname folio-d-stand.json. Niet met de hand aanpassen;
-- lees de database opnieuw (--lees-database) en genereer opnieuw. Besluiten van Eric: folio-ronde-47-66.md, ronde D.
--
-- E796 en E1277: vlag false (E1277 ook de oplage 1000 leeg), geen subeditie. E327: vlag false, oplage 1100 leeg, S95
-- krijgt de naam "Limited Edition" (S94 en het label van S95 blijven). E2003: vlag false, S4361 wordt Limited "Limited
-- Edition" zonder oplage. E3400: vlag false, oplage leeg, S7328 "Limited Edition" met label "Limited to 1000 copies";
-- S7329 (2168.0, dubbel van E3799) verdwijnt.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport:
--      dat is de bedoeling, alles is teruggedraaid. Er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar. Faalt een controle achteraf, dan
--      stopt het script met "CONTROLE MISLUKT" en is alles teruggedraaid.
--   3. Nakijken: /edition/327 en /edition/2003 (Standard-kaart en Limited Edition), /edition/3400 (één Limited Edition, geen standard-kaart), /edition/796 en /edition/1277 (gewone edities).
--   Terugzetten: datacorrectie-folio-d-01-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als deze portie al gedraaid is, als een waarde vooraf niet meer exact die
-- van de momentopname is, als een nieuw nummer al in gebruik is, als een subeditie die weggaat foto's heeft of een
-- andere tabel ernaar verwijst, als een editie die weggaat nog iets heeft dat de portie niet verhuist, of als een
-- controle achteraf faalt (elk veld zoals bedoeld, de rest van elke rij
-- ongewijzigd, de totalen).
--
-- Wat deze portie doet:
--   E796: E796 is_limited_edition true → false
--   E1277: E1277 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E327: E327 is_limited_edition true → false; limited_edition_count 1100 → leeg
--   E2003: E2003 is_limited_edition true → false
--   E3400: E3400 is_limited_edition true → false; limited_edition_count 1000 → leeg
--   E327: S95 name leeg → Limited Edition
--   E2003: S4361 limited_state_id leeg → 8; name leeg → Limited Edition
--   E3400: S7328 name leeg → Limited Edition; impression_label 2012 limited edition: 12 facsimile issues in grey cloth b… → Limited to 1000 copies
--   E3400: S7329 (2168.0) weg
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek, back-ups en rapport (blijven na commit; het herstelscript gebruikt ze). RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_d_log (
  run_at timestamptz not null, portie text not null, groep text not null, sleutel text not null, tabel text, id int
);
create table if not exists public.datacorrectie_fs_d_backup_editions as
  select now() as backup_at, ''::text as portie, ''::text as groep, e as r from public.editions e with no data;
create table if not exists public.datacorrectie_fs_d_backup_subs as
  select now() as backup_at, ''::text as portie, ''::text as groep, s as r from public.sub_editions s with no data;
create table if not exists public.datacorrectie_fs_d_backup_photos as
  select now() as backup_at, ''::text as portie, ''::text as groep, ph as r from public.photos ph with no data;
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_d_log enable row level security;
alter table public.datacorrectie_fs_d_backup_editions enable row level security;
alter table public.datacorrectie_fs_d_backup_subs enable row level security;
alter table public.datacorrectie_fs_d_backup_photos enable row level security;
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
  if exists (select 1 from public.datacorrectie_fs_d_log where portie = '01') then
    raise exception 'Portie 01 is al gedraaid (staat in het logboek). Eerst herstellen.';
  end if;
  if not exists (select 1 from public.editions where id = 796) then
    fouten := fouten || E'\n' || 'E796: E796 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 796) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E796: E796 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 796), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 796) is distinct from ($nt$342.7$nt$)::text then
      fouten := fouten || E'\n' || 'E796: E796 catalogue_number: verwacht 342.7, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 796), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 796) is distinct from null::text then
      fouten := fouten || E'\n' || 'E796: E796 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 796), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 796) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E796: E796 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 796), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 1277) then
    fouten := fouten || E'\n' || 'E1277: E1277 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 1277) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E1277: E1277 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 1277) is distinct from ($nt$481.5$nt$)::text then
      fouten := fouten || E'\n' || 'E1277: E1277 catalogue_number: verwacht 481.5, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 1277) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E1277: E1277 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 1277) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E1277: E1277 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 1277), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 327) then
    fouten := fouten || E'\n' || 'E327: E327 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 327) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E327: E327 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 327) is distinct from ($nt$12.5$nt$)::text then
      fouten := fouten || E'\n' || 'E327: E327 catalogue_number: verwacht 12.5, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 327) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E327: E327 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 327) is distinct from (1100)::text then
      fouten := fouten || E'\n' || 'E327: E327 limited_edition_count: verwacht 1100, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 327), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 2003) then
    fouten := fouten || E'\n' || 'E2003: E2003 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 2003) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E2003: E2003 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 2003), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 2003) is distinct from ($nt$1087.7$nt$)::text then
      fouten := fouten || E'\n' || 'E2003: E2003 catalogue_number: verwacht 1087.7, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 2003), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 2003) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2003: E2003 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 2003), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 2003) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2003: E2003 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 2003), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.editions where id = 3400) then
    fouten := fouten || E'\n' || 'E3400: E3400 bestaat niet';
  else
    if (select x.publisher_id::text from public.editions x where x.id = 3400) is distinct from (2)::text then
      fouten := fouten || E'\n' || 'E3400: E3400 publisher_id: verwacht 2, nu ' || coalesce(left((select x.publisher_id::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.editions x where x.id = 3400) is distinct from ($nt$1770$nt$)::text then
      fouten := fouten || E'\n' || 'E3400: E3400 catalogue_number: verwacht 1770, nu ' || coalesce(left((select x.catalogue_number::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.editions x where x.id = 3400) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3400: E3400 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.editions x where x.id = 3400) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3400: E3400 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.editions x where x.id = 3400), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 95) then
    fouten := fouten || E'\n' || 'E327: S95 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 95) is distinct from (327)::text then
      fouten := fouten || E'\n' || 'E327: S95 edition_id: verwacht 327, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 95) is distinct from ($nt$12.5.2$nt$)::text then
      fouten := fouten || E'\n' || 'E327: S95 catalogue_number: verwacht 12.5.2, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 95) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E327: S95 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 95) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E327: S95 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 95) is distinct from (100)::text then
      fouten := fouten || E'\n' || 'E327: S95 limited_edition_count: verwacht 100, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 95) is distinct from null::text then
      fouten := fouten || E'\n' || 'E327: S95 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 95), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 4361) then
    fouten := fouten || E'\n' || 'E2003: S4361 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 4361) is distinct from (2003)::text then
      fouten := fouten || E'\n' || 'E2003: S4361 edition_id: verwacht 2003, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 4361) is distinct from ($nt$1087.7.1$nt$)::text then
      fouten := fouten || E'\n' || 'E2003: S4361 catalogue_number: verwacht 1087.7.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 4361) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E2003: S4361 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 4361) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2003: S4361 limited_edition_count: verwacht leeg, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 4361) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2003: S4361 limited_state_id: verwacht leeg, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 4361) is distinct from null::text then
      fouten := fouten || E'\n' || 'E2003: S4361 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 4361), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7328) then
    fouten := fouten || E'\n' || 'E3400: S7328 bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7328) is distinct from (3400)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 edition_id: verwacht 3400, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7328) is distinct from ($nt$1770.1$nt$)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 catalogue_number: verwacht 1770.1, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7328) is distinct from (true)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 is_limited_edition: verwacht true, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.limited_state_id::text from public.sub_editions x where x.id = 7328) is distinct from (8)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 limited_state_id: verwacht 8, nu ' || coalesce(left((select x.limited_state_id::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.limited_edition_count::text from public.sub_editions x where x.id = 7328) is distinct from (1000)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 limited_edition_count: verwacht 1000, nu ' || coalesce(left((select x.limited_edition_count::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.name::text from public.sub_editions x where x.id = 7328) is distinct from null::text then
      fouten := fouten || E'\n' || 'E3400: S7328 name: verwacht leeg, nu ' || coalesce(left((select x.name::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
    if (select x.impression_label::text from public.sub_editions x where x.id = 7328) is distinct from ($nt$2012 limited edition: 12 facsimile issues in grey cloth box with magnetic clasp plus commentary volume in slip case; limited to 1000 copies$nt$)::text then
      fouten := fouten || E'\n' || 'E3400: S7328 impression_label: verwacht 2012 limited edition: 12 facsimile issues in grey cloth b…, nu ' || coalesce(left((select x.impression_label::text from public.sub_editions x where x.id = 7328), 60), 'leeg');
    end if;
  end if;
  if not exists (select 1 from public.sub_editions where id = 7329) then
    fouten := fouten || E'\n' || 'E3400: S7329 (gaat weg) bestaat niet';
  else
    if (select x.edition_id::text from public.sub_editions x where x.id = 7329) is distinct from (3400)::text then
      fouten := fouten || E'\n' || 'E3400: S7329 (gaat weg) edition_id: verwacht 3400, nu ' || coalesce(left((select x.edition_id::text from public.sub_editions x where x.id = 7329), 60), 'leeg');
    end if;
    if (select x.catalogue_number::text from public.sub_editions x where x.id = 7329) is distinct from ($nt$2168.0$nt$)::text then
      fouten := fouten || E'\n' || 'E3400: S7329 (gaat weg) catalogue_number: verwacht 2168.0, nu ' || coalesce(left((select x.catalogue_number::text from public.sub_editions x where x.id = 7329), 60), 'leeg');
    end if;
    if (select x.is_limited_edition::text from public.sub_editions x where x.id = 7329) is distinct from (false)::text then
      fouten := fouten || E'\n' || 'E3400: S7329 (gaat weg) is_limited_edition: verwacht false, nu ' || coalesce(left((select x.is_limited_edition::text from public.sub_editions x where x.id = 7329), 60), 'leeg');
    end if;
  end if;

  if exists (select 1 from public.photos where sub_edition_id = 7329) then
    fouten := fouten || E'\n' || 'E3400: S7329 (gaat weg) heeft foto''s';
  end if;

  if (select name from public.limited_states where id = 8) is distinct from 'Limited' then
    fouten := fouten || E'\n' || 'limited_states 8 is niet "Limited"';
  end if;

  for fk in
    select cl.relname as tabel, att.attname as kolom
    from pg_constraint c
    join pg_class cl on cl.oid = c.conrelid
    join pg_namespace ns on ns.oid = cl.relnamespace
    join pg_attribute att on att.attrelid = c.conrelid and att.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.sub_editions'::regclass and ns.nspname = 'public' and cl.relname <> 'photos'
  loop
    execute format('select count(*) from public.%I where %I = any ($1)', fk.tabel, fk.kolom) into n using array[7329];
    if n > 0 then fouten := fouten || E'\n' || 'tabel ' || fk.tabel || ' verwijst naar een subeditie die weggaat'; end if;
  end loop;


  if fouten <> '' then
    raise exception E'GESTOPT, er is niets gewijzigd. Dit klopt niet meer met de momentopname:%', fouten;
  end if;
end $$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Back-up en stand vooraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_d_backup_editions (backup_at, portie, groep, r)
select now(), '01', 'd', e from public.editions e where e.id in (796, 1277, 327, 2003, 3400);
insert into public.datacorrectie_fs_d_backup_subs (backup_at, portie, groep, r)
select now(), '01', 'd', s from public.sub_editions s where s.id in (95, 4361, 7328, 7329);


insert into public.datacorrectie_fs_d_log (run_at, portie, groep, sleutel, tabel, id) values (now(), '01', 'ALLE', '*portie*', null, null);

create temp table fd_totaal_voor on commit drop as
select (select count(*) from public.sub_editions) as subs, (select count(*) from public.editions) as edities,
       (select count(*) from public.photos) as fotos;

-- -----------------------------------------------------------------------------------------------------
-- 4. De wijziging
-- -----------------------------------------------------------------------------------------------------
-- subedities die weggaan (eerst, zodat hun nummers vrij zijn)
delete from public.sub_editions where id in (7329);

update public.editions set is_limited_edition = false
where id = 796;   -- E796

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 1277;   -- E1277

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 327;   -- E327

update public.editions set is_limited_edition = false
where id = 2003;   -- E2003

update public.editions set is_limited_edition = false,
    limited_edition_count = null
where id = 3400;   -- E3400

update public.sub_editions set name = $nt$Limited Edition$nt$
where id = 95;   -- E327

update public.sub_editions set limited_state_id = 8,
    name = $nt$Limited Edition$nt$
where id = 4361;   -- E2003

update public.sub_editions set name = $nt$Limited Edition$nt$,
    impression_label = $nt$Limited to 1000 copies$nt$
where id = 7328;   -- E3400

insert into public.datacorrectie_fs_d_log (run_at, portie, groep, sleutel, tabel, id)
select now(), '01', groep, sleutel, tabel, id from fd_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 5. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'd', 'ALLE', 1, 'overzicht', null, (select string_agg(groep || ' ' || sleutel || ' → ' || tabel || ' ' || id, '; ' order by groep, sleutel) from fd_nieuw), true
union all
select now(), 'd', 'E796', 101, 'CONTROLE E796: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 796), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 796) is true
union all
select now(), 'd', 'E796', 102, 'CONTROLE E796: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 796), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 796) is true
union all
select now(), 'd', 'E1277', 101, 'CONTROLE E1277: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 1277), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 1277) is true
union all
select now(), 'd', 'E1277', 102, 'CONTROLE E1277: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 1277), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 1277) is true
union all
select now(), 'd', 'E327', 101, 'CONTROLE E327: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 327), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 327) is true
union all
select now(), 'd', 'E327', 102, 'CONTROLE E327: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 327), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 327) is true
union all
select now(), 'd', 'E2003', 101, 'CONTROLE E2003: is_limited_edition zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end), ''), 'ok') from public.editions x where x.id = 2003), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end) = '' from public.editions x where x.id = 2003) is true
union all
select now(), 'd', 'E2003', 102, 'CONTROLE E2003: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 2003), (select (to_jsonb(x) - array['is_limited_edition']::text[]) = (to_jsonb(b.r) - array['is_limited_edition']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 2003) is true
union all
select now(), 'd', 'E3400', 101, 'CONTROLE E3400: is_limited_edition, limited_edition_count zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end), ''), 'ok') from public.editions x where x.id = 3400), (select concat_ws(', ', case when x.is_limited_edition::text is distinct from (false)::text then 'is_limited_edition' end, case when x.limited_edition_count::text is distinct from null::text then 'limited_edition_count' end) = '' from public.editions x where x.id = 3400) is true
union all
select now(), 'd', 'E3400', 102, 'CONTROLE E3400: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3400), (select (to_jsonb(x) - array['is_limited_edition', 'limited_edition_count']::text[]) = (to_jsonb(b.r) - array['is_limited_edition', 'limited_edition_count']::text[])
        from public.editions x join public.datacorrectie_fs_d_backup_editions b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 3400) is true
union all
select now(), 'd', 'E327', 101, 'CONTROLE S95: name zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end), ''), 'ok') from public.sub_editions x where x.id = 95), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end) = '' from public.sub_editions x where x.id = 95) is true
union all
select now(), 'd', 'E327', 102, 'CONTROLE S95: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name']::text[]) = (to_jsonb(b.r) - array['name']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 95), (select (to_jsonb(x) - array['name']::text[]) = (to_jsonb(b.r) - array['name']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 95) is true
union all
select now(), 'd', 'E2003', 101, 'CONTROLE S4361: limited_state_id, name zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end), ''), 'ok') from public.sub_editions x where x.id = 4361), (select concat_ws(', ', case when x.limited_state_id::text is distinct from (8)::text then 'limited_state_id' end, case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end) = '' from public.sub_editions x where x.id = 4361) is true
union all
select now(), 'd', 'E2003', 102, 'CONTROLE S4361: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['limited_state_id', 'name']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 4361), (select (to_jsonb(x) - array['limited_state_id', 'name']::text[]) = (to_jsonb(b.r) - array['limited_state_id', 'name']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 4361) is true
union all
select now(), 'd', 'E3400', 101, 'CONTROLE S7328: name, impression_label zoals bedoeld', null, (select coalesce(nullif(concat_ws(', ', case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 copies$nt$)::text then 'impression_label' end), ''), 'ok') from public.sub_editions x where x.id = 7328), (select concat_ws(', ', case when x.name::text is distinct from ($nt$Limited Edition$nt$)::text then 'name' end, case when x.impression_label::text is distinct from ($nt$Limited to 1000 copies$nt$)::text then 'impression_label' end) = '' from public.sub_editions x where x.id = 7328) is true
union all
select now(), 'd', 'E3400', 102, 'CONTROLE S7328: de rest van de rij ongewijzigd', null, (select case when (to_jsonb(x) - array['name', 'impression_label']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label']::text[]) then 'gelijk' else 'GEWIJZIGD' end
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7328), (select (to_jsonb(x) - array['name', 'impression_label']::text[]) = (to_jsonb(b.r) - array['name', 'impression_label']::text[])
        from public.sub_editions x join public.datacorrectie_fs_d_backup_subs b on (b.r).id = x.id and b.portie = '01' and b.backup_at = now() where x.id = 7328) is true
union all
select now(), 'd', 'E3400', 105, 'CONTROLE S7329 is weg', 'bestond', case when exists (select 1 from public.sub_editions where id = 7329) then 'BESTAAT NOG' else 'weg' end, not exists (select 1 from public.sub_editions where id = 7329)
union all
select now(), 'd', 'ALLE', 900, 'CONTROLE subedities in de hele database (voor + nieuw − weg)', t.subs::text, (select count(*) from public.sub_editions)::text, (select count(*) from public.sub_editions) = t.subs + 0 - 1 from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 901, 'CONTROLE edities in de hele database (voor + nieuw − weg)', t.edities::text, (select count(*) from public.editions)::text, (select count(*) from public.editions) = t.edities + 0 - 0 from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 902, 'CONTROLE foto''s in de hele database', t.fotos::text, (select count(*) from public.photos)::text, (select count(*) from public.photos) = t.fotos from fd_totaal_voor t
union all
select now(), 'd', 'ALLE', 903, 'CONTROLE foto''s zonder eigenaar (hele database)', null, (select count(*) from public.photos where edition_id is null and sub_edition_id is null)::text, not exists (select 1 from public.photos where edition_id is null and sub_edition_id is null);

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by groep, nr)
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd' and not ok;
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
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'd';
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Rapport (portie 01):\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'd' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'd')
-- order by groep, nr;
