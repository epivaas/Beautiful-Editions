-- =====================================================================================================
-- Herstel The Folio Society, patroon B: zet groepen terug uit de back-uptabellen van datacorrectie-folio-ronde2-NN.sql
-- (alle porties delen dezelfde back-uptabellen). Gegenereerd door scripts/genereer-patroon-b.mjs.
--
-- Per groep:
--   - de limited editierij L komt terug met hetzelfde id en al haar velden (de hele rij uit de back-up),
--     met haar werk- en bijdragerkoppelingen;
--   - de subedities gaan terug naar L met hun oude velden (edition_id, is_limited_edition, limited_state_id, ...);
--   - de foto's krijgen hun oude eigenaar en is_main terug;
--   - C krijgt zijn oude taal terug; toegevoegde bijdragers verdwijnen van C;
--   - de doorverwijzing van L verdwijnt.
-- Daarna verdwijnen de back-uprijen van die groepen, zodat het correctiescript ze opnieuw kan verwerken.
-- Het rapport (datacorrectie_fs_rapport) blijft staan.
--
-- Gebruik: zoals het correctiescript. Eerst blok A (droogloop), dan blok B (commit).
-- Standaard herstelt het script ALLE groepen in de back-up; beperk dat in blok 1 als het om één groep gaat.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Welke groepen
-- -----------------------------------------------------------------------------------------------------
create temp table herstel_param on commit drop as
select distinct groep from public.datacorrectie_fs_backup_editions;
-- Alleen bepaalde groepen, bv. alleen FS-019: haal de volgende regel uit commentaar.
-- delete from herstel_param where groep not in ('FS-019');

create temp table herstel_groep on commit drop as
select b.groep,
       max((b.r).id) filter (where b.rol = 'C') as c,
       max((b.r).id) filter (where b.rol = 'L') as l
from public.datacorrectie_fs_backup_editions b join herstel_param p using (groep)
group by b.groep;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
declare n int;
begin
  if not exists (select 1 from herstel_groep) then
    raise exception 'Niets te herstellen: de back-up is leeg (of blok 1 laat niets over).';
  end if;
  select count(*) into n from herstel_groep where c is null or l is null;
  if n > 0 then raise exception '% groepen hebben geen C of geen L in de back-up.', n; end if;
  select count(*) into n from (select groep from public.datacorrectie_fs_backup_editions b join herstel_param using (groep)
                               group by groep, rol having count(*) > 1) x;
  if n > 0 then raise exception '% groepen staan meer dan één keer in de back-up.', n; end if;

  select count(*) into n from herstel_groep h join public.editions e on e.id = h.l;
  if n > 0 then raise exception '% limited editierijen bestaan nog: die groepen zijn niet (meer) verwerkt.', n; end if;
  select count(*) into n from herstel_groep h where not exists (select 1 from public.editions e where e.id = h.c);
  if n > 0 then raise exception '% containers bestaan niet meer.', n; end if;
  select count(*) into n from public.datacorrectie_fs_backup_sub_editions b join herstel_param using (groep)
  where not exists (select 1 from public.sub_editions s where s.id = (b.r).id);
  if n > 0 then raise exception '% subedities uit de back-up bestaan niet meer.', n; end if;
  select count(*) into n from public.datacorrectie_fs_backup_photos b join herstel_param using (groep)
  where not exists (select 1 from public.photos ph where ph.id = (b.r).id);
  if n > 0 then raise exception '% foto''s uit de back-up bestaan niet meer.', n; end if;
end $$;

create temp table herstel_voor on commit drop as
select h.groep,
  (select count(*) from public.datacorrectie_fs_backup_editions b
     where b.groep = h.groep and b.rol = 'L' and not exists (select 1 from public.editions e where e.id = (b.r).id)) as l,
  (select count(*) from public.datacorrectie_fs_backup_sub_editions b join public.sub_editions s on s.id = (b.r).id
     where b.groep = h.groep and (s.edition_id, s.is_limited_edition, s.limited_state_id, s.name, s.pages_description, s.printer, s.binder, s.publisher_url, s.notes, s.publication_year) is distinct from ((b.r).edition_id, (b.r).is_limited_edition, (b.r).limited_state_id, (b.r).name, (b.r).pages_description, (b.r).printer, (b.r).binder, (b.r).publisher_url, (b.r).notes, (b.r).publication_year)) as subs,
  (select count(*) from public.datacorrectie_fs_backup_photos b join public.photos ph on ph.id = (b.r).id
     where b.groep = h.groep and (ph.edition_id, ph.sub_edition_id, ph.is_main) is distinct from ((b.r).edition_id, (b.r).sub_edition_id, (b.r).is_main)) as fotos,
  (select count(*) from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = (b.r).id
     where b.groep = h.groep and b.rol = 'C' and e.language is distinct from (b.r).language) as taal,
  (select count(*) from public.datacorrectie_fs_backup_work_editions b
     where b.groep = h.groep and not exists (select 1 from public.work_editions w where w.id = (b.r).id)) as we,
  ((select count(*) from public.edition_contributors ec where ec.edition_id in (h.c, h.l))
     - (select count(*) from public.datacorrectie_fs_backup_edition_contributors b where b.groep = h.groep)) as ec,
  (select count(*) from public.edition_redirects r where r.old_edition_id = h.l) as redirect
from herstel_groep h;

-- -----------------------------------------------------------------------------------------------------
-- 3. Terugzetten
-- -----------------------------------------------------------------------------------------------------
-- 3a. L terug met hetzelfde id (overriding system value: ook als editions.id een identity-kolom is)
insert into public.editions overriding system value
select (b.r).* from public.datacorrectie_fs_backup_editions b join herstel_param using (groep) where b.rol = 'L';

-- 3b. Koppelingen van L terug; bijdragers die aan C zijn toegevoegd weer weg
insert into public.work_editions overriding system value
select (b.r).* from public.datacorrectie_fs_backup_work_editions b join herstel_groep h using (groep) where (b.r).edition_id = h.l;

insert into public.edition_contributors
select (b.r).* from public.datacorrectie_fs_backup_edition_contributors b join herstel_groep h using (groep) where (b.r).edition_id = h.l;

delete from public.edition_contributors ec
using herstel_groep h
where ec.edition_id = h.c
  and not exists (select 1 from public.datacorrectie_fs_backup_edition_contributors b
                  where b.groep = h.groep and (b.r).edition_id = h.c
                    and (b.r).contributor_id = ec.contributor_id and (b.r).role = ec.role);

-- 3c. Subedities en foto's: hun oude velden
update public.sub_editions s
set edition_id = (b.r).edition_id,
    is_limited_edition = (b.r).is_limited_edition,
    limited_state_id = (b.r).limited_state_id,
    name = (b.r).name,
    pages_description = (b.r).pages_description,
    printer = (b.r).printer,
    binder = (b.r).binder,
    publisher_url = (b.r).publisher_url,
    notes = (b.r).notes,
    publication_year = (b.r).publication_year
from public.datacorrectie_fs_backup_sub_editions b
join herstel_param p using (groep)
where s.id = (b.r).id;

update public.photos ph
set edition_id = (b.r).edition_id,
    sub_edition_id = (b.r).sub_edition_id,
    is_main = (b.r).is_main
from public.datacorrectie_fs_backup_photos b
join herstel_param p using (groep)
where ph.id = (b.r).id;

-- 3d. C: oude taal; doorverwijzing weg
update public.editions e
set language = (b.r).language
from public.datacorrectie_fs_backup_editions b
join herstel_param p using (groep)
where b.rol = 'C' and e.id = (b.r).id;

delete from public.edition_redirects r using herstel_groep h where r.old_edition_id = h.l;

-- -----------------------------------------------------------------------------------------------------
-- 4. Rapport en controles achteraf: na het herstel wijkt niets meer af van de back-up
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_fs_rapport (
  run_at timestamptz not null, script text not null, groep text not null, nr int not null,
  onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_fs_rapport enable row level security;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', h.groep, x.nr, x.onderdeel, x.voor::text, x.na::text, x.na = 0
from herstel_groep h
join herstel_voor v using (groep)
cross join lateral (
  select 1 as nr, 'limited editierij ontbreekt' as onderdeel, v.l as voor, (select count(*) from public.datacorrectie_fs_backup_editions b
     where b.groep = h.groep and b.rol = 'L' and not exists (select 1 from public.editions e where e.id = (b.r).id)) as na
  union all
  select 2, 'subedities wijken af van de back-up', v.subs, (select count(*) from public.datacorrectie_fs_backup_sub_editions b join public.sub_editions s on s.id = (b.r).id
     where b.groep = h.groep and (s.edition_id, s.is_limited_edition, s.limited_state_id, s.name, s.pages_description, s.printer, s.binder, s.publisher_url, s.notes, s.publication_year) is distinct from ((b.r).edition_id, (b.r).is_limited_edition, (b.r).limited_state_id, (b.r).name, (b.r).pages_description, (b.r).printer, (b.r).binder, (b.r).publisher_url, (b.r).notes, (b.r).publication_year))
  union all
  select 3, 'foto''s wijken af van de back-up', v.fotos, (select count(*) from public.datacorrectie_fs_backup_photos b join public.photos ph on ph.id = (b.r).id
     where b.groep = h.groep and (ph.edition_id, ph.sub_edition_id, ph.is_main) is distinct from ((b.r).edition_id, (b.r).sub_edition_id, (b.r).is_main))
  union all
  select 4, 'taal van C wijkt af van de back-up', v.taal, (select count(*) from public.datacorrectie_fs_backup_editions b join public.editions e on e.id = (b.r).id
     where b.groep = h.groep and b.rol = 'C' and e.language is distinct from (b.r).language)
  union all
  select 5, 'werkkoppelingen ontbreken', v.we, (select count(*) from public.datacorrectie_fs_backup_work_editions b
     where b.groep = h.groep and not exists (select 1 from public.work_editions w where w.id = (b.r).id))
  union all
  select 6, 'bijdragers op C en L min die in de back-up', v.ec, ((select count(*) from public.edition_contributors ec where ec.edition_id in (h.c, h.l))
     - (select count(*) from public.datacorrectie_fs_backup_edition_contributors b where b.groep = h.groep))
  union all
  select 7, 'doorverwijzing van L', v.redirect, (select count(*) from public.edition_redirects r where r.old_edition_id = h.l)
) x;

insert into public.datacorrectie_fs_rapport (run_at, script, groep, nr, onderdeel, voor, na, ok)
select now(), 'herstel', 'ALLE', 900, 'foto''s zonder eigenaar (hele database)', null, x.n::text, x.n = 0
from (select count(*) as n from public.photos where edition_id is null and sub_edition_id is null) x;

do $$
declare fouten text;
begin
  select string_agg(groep || ' | ' || onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n')
  into fouten
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'herstel' and not ok;
  if fouten is not null then
    raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten;
  end if;
end $$;

-- 5. De back-up van de herstelde groepen opruimen (pas na de controles)
delete from public.datacorrectie_fs_backup_photos b using herstel_param p where b.groep = p.groep;
delete from public.datacorrectie_fs_backup_sub_editions b using herstel_param p where b.groep = p.groep;
delete from public.datacorrectie_fs_backup_work_editions b using herstel_param p where b.groep = p.groep;
delete from public.datacorrectie_fs_backup_edition_contributors b using herstel_param p where b.groep = p.groep;
delete from public.datacorrectie_fs_backup_editions b using herstel_param p where b.groep = p.groep;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(groep || ' | ' || onderdeel || ': voor ' || coalesce(voor, '-') || ', na ' || coalesce(na, '-'),
                    E'\n' order by groep, nr)
  into rapport
  from public.datacorrectie_fs_rapport where run_at = now() and script = 'herstel';
  raise exception E'DROOGLOOP HERSTEL, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select groep, onderdeel, voor, na, ok
-- from public.datacorrectie_fs_rapport
-- where script = 'herstel' and run_at = (select max(run_at) from public.datacorrectie_fs_rapport where script = 'herstel')
-- order by groep, nr;
