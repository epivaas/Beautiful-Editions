-- Datacorrectie edities: schema, stap 2, voor Folio (patroon B). VOORSTEL: Eric voert het zelf uit,
-- vóór de droogloop van de eerste Folio-portie. Alleen toevoegend; wijzigt geen bestaande rijen.
-- Zie folio-patroon-b-ontwerp.md §1 (jaar) en §4 (doorverwijzing).
--
-- Gecontroleerd (2026-12-11, via de API, alleen lezen):
--   - sub_editions.publication_year BESTAAT al, maar is in alle 5.173 rijen leeg en wordt door geen
--     pagina gelezen. Het type is via de API niet te zien: stap 0 toont het. Er komt dus geen nieuwe
--     kolom; alleen het commentaar en, als het type geen geheel getal is, een stop.
--   - edition_redirects bestaat nog niet.

begin;

-- 0. Het type van sub_editions.publication_year moet een geheel getal zijn (zoals editions.publication_year)
do $$
declare t text; te text;
begin
  select data_type into t from information_schema.columns
  where table_schema = 'public' and table_name = 'sub_editions' and column_name = 'publication_year';
  select data_type into te from information_schema.columns
  where table_schema = 'public' and table_name = 'editions' and column_name = 'publication_year';
  if t is null then
    raise exception 'sub_editions.publication_year bestaat niet (verwacht: wel). Stop en meld het.';
  end if;
  if t not in ('smallint', 'integer') then
    raise exception 'sub_editions.publication_year is %, editions.publication_year is %. Stop: eerst bespreken.', t, te;
  end if;
end $$;

comment on column public.sub_editions.publication_year is
  'Year of this sub-edition when it differs from the edition (e.g. a Folio limited edition made years after the trade edition). Empty = same year as the edition.';

-- 1. Doorverwijzing van opgeheven editierijen (patroon B). De editiepagina leest deze tabel als een
--    edition-id niet (meer) bestaat en stuurt dan met een 308 door naar de nieuwe editie.
create table if not exists public.edition_redirects (
  old_edition_id       integer primary key,
  new_edition_id       integer not null references public.editions (id),
  old_catalogue_number text,
  reason               text not null,                -- bv. 'Folio patroon B: FS-013'
  created_at           timestamptz not null default now()
);
comment on table public.edition_redirects is
  'Edition rows that were merged into another edition; /edition/<old> redirects (308) to /edition/<new>.';

-- Leesbaar voor de site (zoals editions), niet schrijfbaar via de API.
alter table public.edition_redirects enable row level security;
drop policy if exists "edition_redirects are readable" on public.edition_redirects;
create policy "edition_redirects are readable" on public.edition_redirects
  for select to anon, authenticated using (true);

-- Controle
select column_name, data_type, is_nullable,
       col_description('public.sub_editions'::regclass, ordinal_position) as commentaar
from information_schema.columns
where table_schema = 'public' and table_name = 'sub_editions' and column_name = 'publication_year'
union all
select 'edition_redirects', count(*)::text, null, null from public.edition_redirects;

commit;

-- -----------------------------------------------------------------------------------------------------
-- Controlequery (los, na de Folio-correctie): aantal edities en limited subedities per jaar. Een limited
-- subeditie telt in haar eigen jaar, anders in dat van haar editie. Toont dat het jaar bruikbaar is voor
-- jaarstatistieken, ook nadat de limited editierijen zijn opgeheven.
-- -----------------------------------------------------------------------------------------------------
-- select jaar,
--        count(*) filter (where soort = 'editie')  as edities,
--        count(*) filter (where soort = 'limited') as limited_subedities,
--        count(*) filter (where soort = 'limited' and eigen_jaar) as waarvan_eigen_jaar
-- from (
--   select e.publication_year as jaar, 'editie' as soort, false as eigen_jaar
--   from public.editions e
--   union all
--   select coalesce(s.publication_year, e.publication_year), 'limited', s.publication_year is not null
--   from public.sub_editions s join public.editions e on e.id = s.edition_id
--   where s.is_limited_edition
-- ) x
-- group by jaar
-- order by jaar nulls last;
