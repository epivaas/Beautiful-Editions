-- =====================================================================================================
-- Notes opruimen, nazorg: regeleinden terugzetten in vier rijen.
-- Bij het uitvoeren van notes-opruimen.sql (10 december 2026) zijn de regeleinden in de nieuwe tekst van
-- editions 604, 874, 887 en 2588 (notes) CRLF geworden; in de database waren ze LF. De woorden kloppen.
-- Dit script zet CRLF terug naar LF in die vier rijen, en doet hetzelfde met nieuwe_tekst in
-- public.notes_opruimen_backup (laatste run), zodat notes-opruimen-herstel.sql blijft werken.
-- Het script bevat zelf geen tekst met regeleinden, dus plakken in de editor verandert niets.
--
-- Gebruik (SQL-editor van Supabase, het hele script in één keer):
--   1. Droogloop: laat het einde zoals het is (blok A). Je krijgt een "fout" met het rapport.
--   2. Echt: zet blok A in commentaar en haal blok B uit commentaar.
-- =====================================================================================================

begin;

create temp table rl_ids (id int primary key) on commit drop;
insert into rl_ids values (604), (874), (887), (2588);

create temp table rl_run on commit drop as
select max(run_at) as run_at from public.notes_opruimen_backup;

-- 1. Controles vooraf
do $$
declare fouten text;
begin
  select string_agg(i.id::text ||
           case when e.id is null then ': rij bestaat niet'
                when b.id is null then ': niet in de back-up van de laatste run'
                when e.notes is distinct from b.nieuwe_tekst then ': tekst wijkt af van de back-up (intussen gewijzigd?)'
                else ': bevat geen CRLF' end, E'\n' order by i.id)
  into fouten
  from rl_ids i
  left join public.editions e on e.id = i.id
  left join public.notes_opruimen_backup b
         on b.tabel = 'editions' and b.veld = 'notes' and b.id = i.id
        and b.run_at = (select run_at from rl_run)
  where e.id is null or b.id is null
     or e.notes is distinct from b.nieuwe_tekst
     or position(E'\r\n' in e.notes) = 0;
  if fouten is not null then
    raise exception E'GESTOPT, er is niets gewijzigd:\n%', fouten;
  end if;
end $$;

-- 2. De wijzigingen
update public.editions e set notes = replace(e.notes, E'\r\n', E'\n')
where e.id in (select id from rl_ids);

update public.notes_opruimen_backup b set nieuwe_tekst = replace(b.nieuwe_tekst, E'\r\n', E'\n')
where b.tabel = 'editions' and b.veld = 'notes' and b.id in (select id from rl_ids)
  and b.run_at = (select run_at from rl_run);

-- 3. Controles achteraf
do $$
begin
  if exists (select 1 from public.editions where id in (select id from rl_ids) and position(E'\r' in notes) > 0) then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: er staat nog een CR in de tekst.';
  end if;
  if (select count(*) from public.editions e
        join public.notes_opruimen_backup b
          on b.tabel = 'editions' and b.veld = 'notes' and b.id = e.id
         and b.run_at = (select run_at from rl_run)
       where e.id in (select id from rl_ids) and e.notes = b.nieuwe_tekst) <> 4 then
    raise exception 'CONTROLE MISLUKT, alles teruggedraaid: tekst en back-up zijn niet gelijk voor alle vier rijen.';
  end if;
end $$;

-- =====================================================================================================
-- EINDE: laat precies één blok actief.
-- =====================================================================================================

-- A. DROOGLOOP (standaard)
do $$
declare rapport text;
begin
  select string_agg(id || ': ' || length(notes) || ' tekens, ' ||
                    (length(notes) - length(replace(notes, E'\n', ''))) || ' regeleinden (LF)', E'\n' order by id)
  into rapport
  from public.editions where id in (select id from rl_ids);
  raise exception E'DROOGLOOP, er is niets gewijzigd. Alle controles ok. Na de wijziging:\n%', rapport;
end $$;
rollback;

-- B. ECHT: zet blok A in commentaar en haal deze regels uit commentaar.
-- commit;
-- select id, position(chr(13) in notes) = 0 as zonder_cr
-- from public.editions where id in (604, 874, 887, 2588) order by id;
