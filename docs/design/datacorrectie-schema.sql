-- Datacorrectie edities: schema, stap 1 (zie voorstel-datacorrectie-edities.md §3).
-- Alleen toevoegend: zes nullable text-kolommen op sub_editions. Wijzigt geen bestaande rijen.
-- Eric voert dit zelf uit, vóór de droogloop van Curious King.
--
-- Gecontroleerd (2026-12-10, uit de rijen van sub_editions): geen van deze kolommen bestaat al,
-- ook niet onder een andere naam. Verwante bestaande kolommen, die blijven zoals ze zijn:
--   impression_label  vrije beschrijving; de naam staat er nu soms vooraan in ("Lettered Edition: ...")
--   details           vrije tekst met andere inhoud dan notes
-- edition_redirects komt hier bewust niet in: alleen nodig bij Folio (patroon B).

begin;

alter table public.sub_editions
  add column if not exists name              text,  -- naam zoals de uitgever die geeft ("Numbered Edition", "Hyde Edition")
  add column if not exists pages_description text,  -- zoals editions.pages_description
  add column if not exists printer           text,  -- zoals editions.printer
  add column if not exists binder            text,  -- zoals editions.binder
  add column if not exists notes             text,  -- zoals editions.notes
  add column if not exists count_note        text;  -- toelichting als de oplage niet bekend is

comment on column public.sub_editions.name is
  'Name of this limited edition as the publisher gives it; pages fall back to the limited state plus "edition".';
comment on column public.sub_editions.count_note is
  'Explanation shown instead of a number when limited_edition_count is unknown, e.g. "20 copies together with the Signed First Edition".';

-- Controle: moet zes rijen geven, alle zes nullable text
select column_name, data_type, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'sub_editions'
  and column_name in ('name', 'pages_description', 'printer', 'binder', 'notes', 'count_note')
order by column_name;

commit;
