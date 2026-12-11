-- =====================================================================================================
-- Herstel van datacorrectie-w258.sql: E2919, E3498 en E4038 terug naar W258, Thucydides en Polybius weer
-- auteur van W258, en het nieuwe Polybius-werk weg. Stopt als iets intussen aan dat nieuwe werk hangt.
-- Gebruik zoals de correctie: eerst als droogloop (blok A), daarna met blok B.
-- =====================================================================================================

begin;

create temp table w_h on commit drop as select nieuw_work_id as id from public.datacorrectie_w258;

do $$
begin
  if (select count(*) from w_h) <> 1 then raise exception 'Logboek heeft niet precies één regel: niets of te veel te herstellen.'; end if;
  if exists (select 1 from public.work_editions we join w_h on we.work_id = w_h.id where we.id <> 10174) then
    raise exception 'Aan het nieuwe werk hangt intussen een andere editie.';
  end if;
  if exists (select 1 from public.work_authors wa join w_h on wa.work_id = w_h.id where wa.author_id <> 1103) then
    raise exception 'Het nieuwe werk heeft intussen een andere auteur.';
  end if;
end $$;

update public.work_editions set work_id = 258 where id in (6797, 10174, 11615);
insert into public.work_authors (work_id, author_id)
select 258, a from unnest(array[590, 1103]) a
where not exists (select 1 from public.work_authors where work_id = 258 and author_id = a);
delete from public.work_authors where work_id = (select id from w_h);
delete from public.works where id = (select id from w_h);
delete from public.datacorrectie_w258;

insert into public.datacorrectie_w258_rapport (run_at, nr, onderdeel, voor, na, ok)
select now(), 101, 'HERSTEL W258 auteurs en edities', null,
       (select string_agg(author_id::text, ',' order by author_id) from public.work_authors where work_id = 258) || ' / ' ||
       (select string_agg(edition_id::text, ',' order by edition_id) from public.work_editions where work_id = 258),
       (select string_agg(author_id::text, ',' order by author_id) from public.work_authors where work_id = 258) = '198,590,1103'
       and (select string_agg(edition_id::text, ',' order by edition_id) from public.work_editions where work_id = 258) = '523,1207,2919,2920,3498,3939,4038,4200';

do $$
begin
  if exists (select 1 from public.datacorrectie_w258_rapport where run_at = now() and not ok) then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid.';
  end if;
end $$;

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(onderdeel || ' → ' || coalesce(na, '-') || case when ok then '  ok' else '  FOUT' end, E'\n')
  into rapport from public.datacorrectie_w258_rapport where run_at = now();
  raise exception E'DROOGLOOP, er is niets gewijzigd. Rapport:\n%', rapport;
end $$;
rollback;

-- B. HERSTEL UITVOEREN: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select onderdeel, na, ok from public.datacorrectie_w258_rapport where nr = 101 order by run_at desc limit 1;
