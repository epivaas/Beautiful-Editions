// Pure helpers for the edition page (/edition/[id]). No Supabase import, so they can be unit tested.
import { includesOf, toPhotos, type TitlePhoto, type TitlePhotoRow } from "./titlePage";

export type EditionSubRow = {
  id: number;
  impression_label: string | null;
  sequence_number: number | null;
  catalogue_number: string | null;
  isbn: string | null;
  binding_type: string | null;
  size_dimensions: string | null;
  typeface: string | null;
  slipcase: boolean | null;
  dustjacket: boolean | null;
  clamshell: boolean | null;
  is_limited_edition: boolean | null;
  limited_edition_count: number | null;
  limited_state: { name: string; sort_order: number } | null;
  publisher_url: string | null;
  details: string | null;
  /** The publisher's own name for this limited edition ("Hyde Edition"); empty falls back to the kind. */
  name?: string | null;
  /** Shown instead of a number when limited_edition_count is unknown ("20 copies together with ..."). */
  count_note?: string | null;
  pages_description?: string | null;
  printer?: string | null;
  binder?: string | null;
  notes?: string | null;
  /** Own year when it differs from the edition (a limited edition made years later); empty = edition year. */
  publication_year?: number | null;
  photos: TitlePhotoRow[] | null;
};

export type EditionWorkRow = {
  id: number;
  original_title: string;
  english_title: string | null;
  work_authors: { author: { id: number; name: string } | null }[] | null;
};

export type EditionPageRow = {
  id: number;
  title: string;
  publication_year: number | null;
  language: string | null;
  isbn: string | null;
  catalogue_number: string | null;
  publisher_url: string | null;
  binding_type: string | null;
  pages_description: string | null;
  size_dimensions: string | null;
  typeface: string | null;
  printer: string | null;
  binder: string | null;
  notes: string | null;
  details: string | null;
  slipcase: boolean | null;
  dustjacket: boolean | null;
  clamshell: boolean | null;
  is_limited_edition: boolean | null;
  limited_edition_count: number | null;
  publisher: { id: number; name: string } | null;
  series: { id: number; name: string } | null;
  photos: TitlePhotoRow[] | null;
  sub_editions: EditionSubRow[] | null;
  edition_contributors: { role: string | null; contributor: { id: number; name: string } | null }[] | null;
  work_editions: { id: number; work: EditionWorkRow | null }[] | null;
};

export type Fact = { label: string; value: string | null };

function clean(value: string | null | undefined) {
  return value?.replace(/\s+/g, " ").trim() || null;
}

/**
 * Card name of a limited sub-edition (DESIGN.md §6): the publisher's own name (`sub_editions.name`) when it is
 * filled in; otherwise kind + "edition", and for a Named Edition the part before the colon of impression_label.
 */
export function limitedEditionName(stateName: string | null | undefined, label: string | null, name?: string | null) {
  const own = clean(name);
  if (own) return own;
  if (!stateName) return "Limited edition";
  if (stateName === "Named Edition") {
    const own = label?.split(":")[0]?.trim();
    return label?.includes(":") && own ? own : "Named edition";
  }
  return /\b(edition|state)$/i.test(stateName) ? stateName : `${stateName} edition`;
}

/** Name of a limited sub-edition row, see limitedEditionName. */
export function subEditionName(sub: {
  name?: string | null;
  limited_state?: { name: string } | null;
  impression_label?: string | null;
}) {
  return limitedEditionName(sub.limited_state?.name, sub.impression_label ?? null, sub.name);
}

/**
 * Description of a limited edition (impression_label) as shown under its name. When the own name is filled in
 * and the description starts with that name and a colon ("Artist Edition: Reversible dustjacket ..."), the
 * prefix is left out, since the name is already the heading (DESIGN.md §7). Without a name nothing changes.
 */
export function limitedDescription(sub: { name?: string | null; impression_label?: string | null }) {
  // Only trimmed: line breaks stay for the note on the variant page
  const text = sub.impression_label?.trim() || null;
  const name = clean(sub.name);
  if (!text || !name) return text;
  const colon = text.indexOf(":");
  if (colon < 0 || clean(text.slice(0, colon))?.toLowerCase() !== name.toLowerCase()) return text;
  const rest = text.slice(colon + 1).trim();
  // "limited to 6 copies." reads as a sentence of its own: "Limited to 6 copies."
  return rest ? rest.charAt(0).toUpperCase() + rest.slice(1) : null;
}

/**
 * Print run of a limited edition as text (DESIGN.md §7, Onbekende oplage): "Edition of 26"; without a count
 * the count note ("20 copies together with the Signed First Edition"); null without both.
 */
export function copiesText(sub: { limited_edition_count: number | null; count_note?: string | null }) {
  if (sub.limited_edition_count) return `Edition of ${sub.limited_edition_count.toLocaleString("en-US")}`;
  return clean(sub.count_note);
}

/** The count note when there is no count (it then stands in for the number), else null. */
export function countNoteOnly(sub: { limited_edition_count: number | null; count_note?: string | null }) {
  return sub.limited_edition_count ? null : clean(sub.count_note);
}

const ORDINAL =
  "first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|eleventh|twelfth|thirteenth|fourteenth|fifteenth|\\d+(?:st|nd|rd|th)";
const PRINTING_RE = new RegExp(`^\\[?\\s*((?:${ORDINAL})\\s+(?:printing|impression|reprint))\\s*\\]?\\s*:?\\s*(.*)$`, "is");
const YEAR_RE = /\b(1[5-9]\d\d|20\d\d)\b/;

/**
 * Split an impression_label like "Second printing: 2004 (blue cloth)." into name, year and differences.
 * Labels without that pattern keep the whole text as name; the year is still looked up in the text.
 */
export function parsePrinting(label: string | null) {
  const text = (label ?? "").replace(/\s+/g, " ").trim();
  const yearMatch = text.match(YEAR_RE);
  const year = yearMatch ? Number(yearMatch[1]) : null;
  const m = text.match(PRINTING_RE);
  if (!m) return { name: text, year, differences: null as string | null };

  const name = m[1].charAt(0).toUpperCase() + m[1].slice(1).toLowerCase();
  const differences =
    m[2]
      .replace(YEAR_RE, "")
      .replace(/^[\s.,;:()–-]+|[\s.,;:()–-]+$/g, "")
      .trim() || null;
  return { name, year, differences };
}

export type PrintingRow = {
  id: number;
  name: string;
  year: number | null;
  copies: number | null;
  differences: string | null;
  description: string;
  facts: Fact[];
  photos: TitlePhoto[];
  expandable: boolean;
};

// Longer than this, the name is cut off in the row and the full text only shows when opened
const ROW_TEXT = 70;

export function toPrintingRow(sub: EditionSubRow, editionTitle: string): PrintingRow {
  const description = (sub.impression_label ?? "").replace(/\s+/g, " ").trim();
  const { name, year, differences } = parsePrinting(description);
  const includes = includesOf(sub);
  const facts: Fact[] = [
    { label: "Binding", value: sub.binding_type },
    { label: "Includes", value: includes.length ? includes.join(", ") : null },
    { label: "Format", value: sub.size_dimensions },
    { label: "Typeface", value: sub.typeface },
    { label: "Catalogue no.", value: sub.catalogue_number },
    { label: "ISBN", value: sub.isbn },
  ].filter((f) => f.value);
  const photos = toPhotos(sub.photos, `${editionTitle}, ${name}`);

  return {
    id: sub.id,
    name,
    year,
    copies: sub.limited_edition_count,
    differences,
    description,
    facts,
    photos,
    expandable: facts.length > 0 || photos.length > 0 || name.length > ROW_TEXT || (differences?.length ?? 0) > ROW_TEXT,
  };
}

export type LimitedCard = {
  id: number;
  name: string;
  copies: string | null;
  /** The copies text is a count note (unknown print run), not "Edition of N": it may wrap under the name. */
  copiesIsNote: boolean;
  description: string | null;
  /** Shown only when the limited edition has a year of its own that differs from the edition's. */
  year: number | null;
  photos: TitlePhoto[];
  href: string;
};

/** The sub-edition's own year, or null when it has none or it equals the edition's year. */
export function ownYear(sub: Pick<EditionSubRow, "publication_year">, editionYear: number | null | undefined) {
  const year = sub.publication_year ?? null;
  return year !== null && year !== editionYear ? year : null;
}

export function toLimitedCards(
  subs: EditionSubRow[],
  editionTitle: string,
  editionYear: number | null = null
): LimitedCard[] {
  return subs
    .filter((s) => s.is_limited_edition)
    .sort((a, b) => (a.limited_state?.sort_order ?? 999) - (b.limited_state?.sort_order ?? 999) || a.id - b.id)
    .map((s) => ({
      id: s.id,
      name: subEditionName(s),
      copies: copiesText(s),
      copiesIsNote: countNoteOnly(s) !== null,
      description: limitedDescription(s)?.replace(/\s+/g, " ") || null,
      year: ownYear(s, editionYear),
      photos: toPhotos(s.photos, `${editionTitle}, ${subEditionName(s)}`),
      href: `/sub-editions/${s.id}`,
    }));
}

/**
 * Does the edition have a standard edition of its own next to its limited editions (DESIGN.md, Editiepagina:
 * Standard edition)? Only when it has limited editions and at least one non-limited sub-edition (a printing; since
 * the First printing correction every Folio edition with a standard edition has one). An edition that consists only
 * of limited editions (Suntup, Curious King, Amaranthine) has no printing, so it gets no standard card. The edition
 * row must not be flagged limited itself: the 47 Folio limited rows with printings still are (until their round).
 */
export function hasStandardEdition(
  edition: Pick<EditionPageRow, "is_limited_edition">,
  subs: Pick<EditionSubRow, "is_limited_edition">[]
) {
  if (edition.is_limited_edition) return false;
  return subs.some((s) => s.is_limited_edition) && subs.some((s) => !s.is_limited_edition);
}

export type StandardCard = {
  /** Binding and includes of the edition itself, each its own chip. */
  chips: string[];
  photos: TitlePhoto[];
  printings: number;
};

/** The standard edition card: the edition itself with its printings; null when there is none. */
export function toStandardCard(
  edition: Pick<EditionPageRow, "title" | "is_limited_edition" | "photos" | "binding_type" | "slipcase" | "dustjacket" | "clamshell">,
  subs: EditionSubRow[]
): StandardCard | null {
  if (!hasStandardEdition(edition, subs)) return null;
  const binding = edition.binding_type?.trim();
  return {
    chips: [...(binding ? [binding] : []), ...includesOf(edition)],
    photos: toPhotos(edition.photos, `${edition.title}, standard edition`),
    printings: subs.filter((s) => !s.is_limited_edition).length,
  };
}

export type VariantCard = ({ kind: "standard" } & StandardCard) | ({ kind: "limited" } & LimitedCard);

/** The card row of the edition page: the standard edition first, then the limited editions by kind. */
export function toVariantCards(
  edition: Parameters<typeof toStandardCard>[0] & Pick<EditionPageRow, "publication_year">,
  subs: EditionSubRow[]
): VariantCard[] {
  const standard = toStandardCard(edition, subs);
  return [
    ...(standard ? [{ kind: "standard" as const, ...standard }] : []),
    ...toLimitedCards(subs, edition.title, edition.publication_year).map((card) => ({ kind: "limited" as const, ...card })),
  ];
}

/** Heading of the card block: "Standard and limited editions" with a standard card, else "Limited editions". */
export function variantCardsHeading(cards: Pick<VariantCard, "kind">[]) {
  return cards.some((c) => c.kind === "standard") ? "Standard and limited editions" : "Limited editions";
}

/** Non-limited sub-editions in their recorded order. */
export function toPrintingRows(subs: EditionSubRow[], editionTitle: string) {
  return subs
    .filter((s) => !s.is_limited_edition)
    .sort((a, b) => (a.sequence_number ?? 9999) - (b.sequence_number ?? 9999) || a.id - b.id)
    .map((s) => toPrintingRow(s, editionTitle));
}

function plural(n: number, word: string) {
  return `${n.toLocaleString("en-US")} ${word}${n === 1 ? "" : "s"}`;
}

/** Mono line of the closed printings bar: "3 printings · 1999 to 2010" (one year once, no years left out). */
export function printingsSummary(rows: Pick<PrintingRow, "year">[]) {
  const years = rows.map((r) => r.year).filter((y): y is number => y !== null);
  const span = years.length === 0 ? null : Math.min(...years) === Math.max(...years) ? `${years[0]}` : `${Math.min(...years)} to ${Math.max(...years)}`;
  return [plural(rows.length, "printing"), span].filter(Boolean).join(" · ");
}

/**
 * Gloed block (DESIGN.md §6 Editiepagina): several titles first, then limited editions, then printings,
 * then photos. Returns null when there is nothing to count; the page then shows an empty Gloed block.
 */
export function bandCounts(c: { titles: number; limited: number; printings: number; photos: number; standard?: boolean }) {
  const rest = (parts: [number, string][]) => parts.filter(([n]) => n > 0).map(([n, w]) => plural(n, w));
  // Next to limited editions, the standard edition is named first under the number, with its printings on the
  // same line: "plus a standard edition (2 printings)" (DESIGN.md, Gloed-blok)
  const withStandard = Boolean(c.standard && c.limited > 0);
  const standard = withStandard
    ? [c.printings > 0 ? `plus a standard edition (${plural(c.printings, "printing")})` : "plus a standard edition"]
    : [];
  const printings = withStandard ? [] : rest([[c.printings, "printing"]]);
  if (c.titles > 1)
    return {
      value: c.titles,
      label: "titles",
      lines: [...rest([[c.limited, "limited edition"]]), ...standard, ...printings, ...rest([[c.photos, "photo"]])],
    };
  if (c.limited > 0)
    return {
      value: c.limited,
      label: c.limited === 1 ? "limited edition" : "limited editions",
      lines: [...standard, ...printings, ...rest([[c.photos, "photo"]])],
    };
  if (c.printings > 0)
    return { value: c.printings, label: c.printings === 1 ? "printing" : "printings", lines: rest([[c.photos, "photo"]]) };
  if (c.photos > 0) return { value: c.photos, label: c.photos === 1 ? "photo" : "photos", lines: [] };
  return null;
}

/** Titles of an edition in the order they were linked. */
export function worksOf(edition: Pick<EditionPageRow, "work_editions">): EditionWorkRow[] {
  return [...(edition.work_editions ?? [])]
    .sort((a, b) => a.id - b.id)
    .map((link) => link.work)
    .filter((w): w is EditionWorkRow => w !== null);
}

/** Titles in an edition with the current one marked; `from` only counts if the edition really contains it. */
export function containsTitles(works: EditionWorkRow[], fromId: number | null) {
  const current = works.find((w) => w.id === fromId) ?? works[0] ?? null;
  return {
    current,
    titles: works.map((w) => ({ id: w.id, title: w.original_title, current: w.id === current?.id })),
  };
}

/** Names per contributor role, each name once. */
export function contributorsByRole(rows: EditionPageRow["edition_contributors"]) {
  const byRole = new Map<string, string[]>();
  for (const row of rows ?? []) {
    if (!row.role || !row.contributor) continue;
    const names = byRole.get(row.role) ?? [];
    if (!names.includes(row.contributor.name)) names.push(row.contributor.name);
    byRole.set(row.role, names);
  }
  return (role: string) => byRole.get(role) ?? [];
}
