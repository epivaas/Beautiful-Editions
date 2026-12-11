-- =====================================================================================================
-- Datacorrectie W258 "The Histories" (Herodotus) (Eric, 2026-12-11). Met de hand geschreven, eenmalig.
--
-- W258 heeft drie auteurs (Herodotus, Thucydides, Polybius) en acht edities, waarvan drie niet van Herodotus:
--   E2919 The History of the Peloponnesian War (1293, 2006)  Thucydides  → W995
--   E4038 The Peloponnesian War (2404, 2023)                 Thucydides  → W995
--   E3498 The Rise of Rome (1868, 2013)                      Polybius    → nieuw werk "The Histories" (Polybius)
-- Daarna heeft W258 alleen Herodotus als auteur en de edities E523, E1207, E2920, E3939 en E4200.
-- Er verdwijnen geen edities of werken; alleen koppelingen veranderen en er komt één werk bij.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport; er verandert niets.
--   2. Commit: zet blok A in commentaar en haal blok B uit commentaar.
--   3. Nakijken: /titles/258, /titles/995, de nieuwe titel (id staat in het rapport) en /author/ van Polybius.
--      De cache van de overzichten en de zoekindex loopt tot een uur achter.
--   Terugzetten: datacorrectie-w258-herstel.sql.
--
-- Het script stopt (alles teruggedraaid) als het al gedraaid is, of als de auteurs of koppelingen van W258 en
-- W995 niet meer zijn zoals hierboven, of als Polybius al een ander werk heeft.
-- =====================================================================================================

begin;

-- -----------------------------------------------------------------------------------------------------
-- 1. Logboek (het herstelscript leest het) en rapport. RLS aan zonder policies.
-- -----------------------------------------------------------------------------------------------------
create table if not exists public.datacorrectie_w258 (run_at timestamptz not null, nieuw_work_id int not null);
create table if not exists public.datacorrectie_w258_rapport (
  run_at timestamptz not null, nr int not null, onderdeel text not null, voor text, na text, ok boolean not null
);
alter table public.datacorrectie_w258 enable row level security;
alter table public.datacorrectie_w258_rapport enable row level security;

-- -----------------------------------------------------------------------------------------------------
-- 2. Controles vooraf
-- -----------------------------------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from public.datacorrectie_w258) then raise exception 'Al gedraaid (logboek niet leeg). Eerst herstellen.'; end if;
  if (select string_agg(author_id::text, ',' order by author_id) from public.work_authors where work_id = 258) is distinct from '198,590,1103' then
    raise exception 'W258 heeft niet meer precies de auteurs Herodotus (198), Thucydides (590) en Polybius (1103).';
  end if;
  if (select string_agg(author_id::text, ',' order by author_id) from public.work_authors where work_id = 995) is distinct from '590' then
    raise exception 'W995 heeft niet meer alleen Thucydides (590) als auteur.';
  end if;
  if (select string_agg(id || ':' || work_id || ':' || edition_id, ',' order by id) from public.work_editions where id in (6797, 10174, 11615))
     is distinct from '6797:258:2919,10174:258:3498,11615:258:4038' then
    raise exception 'De koppelingen 6797, 10174 en 11615 zijn niet meer W258 met E2919, E3498 en E4038.';
  end if;
  if exists (select 1 from public.work_editions where edition_id in (2919, 3498, 4038) and id not in (6797, 10174, 11615)) then
    raise exception 'E2919, E3498 of E4038 hangt nog aan een ander werk.';
  end if;
  if exists (select 1 from public.work_authors where author_id = 1103 and work_id <> 258) then
    raise exception 'Polybius (1103) heeft al een ander werk.';
  end if;
end $$;

create temp table w_voor on commit drop as
select (select count(*) from public.works) as works, (select count(*) from public.work_editions) as we,
       (select count(*) from public.work_authors) as wa;

-- -----------------------------------------------------------------------------------------------------
-- 3. De wijzigingen
-- -----------------------------------------------------------------------------------------------------
create temp table w_nieuw (id int) on commit drop;
-- Nieuw werk. Heeft works.id geen standaardwaarde (sequence of identity), dan krijgt het max(id) + 1.
do $$
declare nid int;
begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'works'
             and column_name = 'id' and (column_default is not null or is_identity = 'YES')) then
    insert into public.works (original_title, english_title, original_publication_year, original_language, wiki_link, notes, sort_title)
    values ('Ἱστορίαι', 'The Histories', '2nd century BC', 'Greek', 'https://en.wikipedia.org/wiki/Histories_(Polybius)',
            'Year, title and source describe the broader underlying work (Polybius'' Histories), not Folio''s specific selection.',
            'Ἱστορίαι')
    returning id into nid;
  else
    select coalesce(max(id), 0) + 1 into nid from public.works;
    insert into public.works (id, original_title, english_title, original_publication_year, original_language, wiki_link, notes, sort_title)
    values (nid, 'Ἱστορίαι', 'The Histories', '2nd century BC', 'Greek', 'https://en.wikipedia.org/wiki/Histories_(Polybius)',
            'Year, title and source describe the broader underlying work (Polybius'' Histories), not Folio''s specific selection.',
            'Ἱστορίαι');
  end if;
  insert into w_nieuw values (nid);
end $$;

insert into public.work_authors (work_id, author_id) select id, 1103 from w_nieuw;
update public.work_editions set work_id = 995 where id in (6797, 11615);
update public.work_editions set work_id = (select id from w_nieuw) where id = 10174;
delete from public.work_authors where work_id = 258 and author_id in (590, 1103);

insert into public.datacorrectie_w258 (run_at, nieuw_work_id) select now(), id from w_nieuw;

-- -----------------------------------------------------------------------------------------------------
-- 4. Rapport en controles achteraf
-- -----------------------------------------------------------------------------------------------------
create temp table w_stand on commit drop as
select w.id, coalesce((select string_agg(a.name, ', ' order by a.name) from public.work_authors wa join public.authors a on a.id = wa.author_id where wa.work_id = w.id), '-') as auteurs,
       coalesce((select string_agg('E' || we.edition_id, ' ' order by we.edition_id) from public.work_editions we where we.work_id = w.id), '-') as edities
from public.works w where w.id in (258, 995) or w.id = (select id from w_nieuw);

insert into public.datacorrectie_w258_rapport (run_at, nr, onderdeel, voor, na, ok)
select now(), 1, 'W258 auteurs', 'Herodotus, Polybius, Thucydides', auteurs, auteurs = 'Herodotus' from w_stand where id = 258
union all
select now(), 2, 'W258 edities', 'E523 E1207 E2919 E2920 E3498 E3939 E4038 E4200', edities, edities = 'E523 E1207 E2920 E3939 E4200' from w_stand where id = 258
union all
select now(), 3, 'W995 auteurs', 'Thucydides', auteurs, auteurs = 'Thucydides' from w_stand where id = 995
union all
select now(), 4, 'W995 edities', 'E1346', edities, edities = 'E1346 E2919 E4038' from w_stand where id = 995
union all
select now(), 5, 'nieuw werk W' || id || ' auteurs', '-', auteurs, auteurs = 'Polybius' from w_stand where id = (select id from w_nieuw)
union all
select now(), 6, 'nieuw werk W' || id || ' edities', '-', edities, edities = 'E3498' from w_stand where id = (select id from w_nieuw)
union all
select now(), 7, 'aantal werken', v.works::text, (select count(*) from public.works)::text, (select count(*) from public.works) = v.works + 1 from w_voor v
union all
select now(), 8, 'aantal werk-editiekoppelingen', v.we::text, (select count(*) from public.work_editions)::text, (select count(*) from public.work_editions) = v.we from w_voor v
union all
select now(), 9, 'aantal werk-auteurkoppelingen', v.wa::text, (select count(*) from public.work_authors)::text, (select count(*) from public.work_authors) = v.wa - 1 from w_voor v;

do $$
declare fouten text;
begin
  if (select count(*) from public.datacorrectie_w258_rapport where run_at = now()) <> 9 then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: niet alle 9 rapportregels.';
  end if;
  select string_agg(onderdeel || ' | ' || coalesce(voor, '') || ' → ' || coalesce(na, ''), E'\n' order by nr) into fouten
  from public.datacorrectie_w258_rapport where run_at = now() and not ok;
  if fouten is not null then raise exception E'CONTROLE MISLUKT, alles teruggedraaid:\n%', fouten; end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard). Toont het rapport als foutmelding "DROOGLOOP ..." en draait alles terug.
do $$
declare rapport text;
begin
  select string_agg(onderdeel || case when ok then '  ok' else '  FOUT' end || E'\n    voor: ' || coalesce(voor, '-')
                    || E'\n    na:   ' || coalesce(na, '-'), E'\n' order by nr)
  into rapport from public.datacorrectie_w258_rapport where run_at = now();
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. COMMIT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select onderdeel, voor, na, ok from public.datacorrectie_w258_rapport
-- where run_at = (select max(run_at) from public.datacorrectie_w258_rapport) order by nr;
