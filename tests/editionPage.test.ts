import { describe, it, expect } from 'vitest';
import {
  bandCounts,
  printingsSummary,
  hasStandardEdition,
  toStandardCard,
  toVariantCards,
  variantCardsHeading,
  containsTitles,
  contributorsByRole,
  copiesText,
  countNoteOnly,
  limitedDescription,
  limitedEditionName,
  parsePrinting,
  subEditionName,
  toLimitedCards,
  toPrintingRow,
  toPrintingRows,
  worksOf,
  type EditionSubRow,
  type EditionWorkRow,
} from '../app/lib/editionPage';

function sub(id: number, extra: Partial<EditionSubRow> = {}): EditionSubRow {
  return {
    id,
    impression_label: null,
    sequence_number: id,
    catalogue_number: null,
    isbn: null,
    binding_type: null,
    size_dimensions: null,
    typeface: null,
    slipcase: false,
    dustjacket: false,
    clamshell: false,
    is_limited_edition: false,
    limited_edition_count: null,
    limited_state: null,
    publisher_url: null,
    details: null,
    photos: [],
    ...extra,
  };
}

function work(id: number, title: string): EditionWorkRow {
  return { id, original_title: title, english_title: null, work_authors: [] };
}

describe('limitedEditionName', () => {
  it('adds "edition" to the kind', () => {
    expect(limitedEditionName('Lettered', null)).toBe('Lettered edition');
    expect(limitedEditionName('Limited', 'Limited to 1000 copies')).toBe('Limited edition');
  });

  it('keeps names that already end in Edition or State', () => {
    expect(limitedEditionName('Standard State', null)).toBe('Standard State');
    expect(limitedEditionName('Deluxe Edition', null)).toBe('Deluxe Edition');
  });

  it('uses the own name of a Named Edition', () => {
    expect(limitedEditionName('Named Edition', 'Hyde Edition: inspired by the twisted character of Mr Hyde.')).toBe('Hyde Edition');
    expect(limitedEditionName('Named Edition', 'Black covers, white ink')).toBe('Named edition');
  });

  it('falls back to "Limited edition" without a kind', () => {
    expect(limitedEditionName(null, 'Numbered Edition: limited to 300 copies')).toBe('Limited edition');
  });
});

describe('parsePrinting', () => {
  it('splits ordinal printings into name, year and differences', () => {
    expect(parsePrinting('Second printing: 2004 (blue cloth).')).toEqual({ name: 'Second printing', year: 2004, differences: 'blue cloth' });
    expect(parsePrinting('First printing: 2003.')).toEqual({ name: 'First printing', year: 2003, differences: null });
  });

  it('handles impressions, brackets and numerals', () => {
    expect(parsePrinting('[Third impression]: 1997. See item 891, in eight volumes.').name).toBe('Third impression');
    expect(parsePrinting('2nd reprint: 1985').name).toBe('2nd reprint');
  });

  it('keeps other labels whole and still finds the year', () => {
    expect(parsePrinting('Regular Edition')).toEqual({ name: 'Regular Edition', year: null, differences: null });
    expect(parsePrinting('A promotional edition was also published in 2003 as a hardcover.').year).toBe(2003);
  });
});

describe('toPrintingRow', () => {
  it('collects own facts and leaves empty ones out', () => {
    const row = toPrintingRow(
      sub(1, { impression_label: 'Second printing: 1999.', binding_type: 'Blue cloth', slipcase: true, catalogue_number: 'FS-12' }),
      'The Odyssey'
    );
    expect(row.facts).toEqual([
      { label: 'Binding', value: 'Blue cloth' },
      { label: 'Includes', value: 'Slipcase' },
      { label: 'Catalogue no.', value: 'FS-12' },
    ]);
    expect(row.expandable).toBe(true);
  });

  it('is not expandable when everything fits in the row', () => {
    const row = toPrintingRow(sub(1, { impression_label: 'Third printing: 2004.' }), 'The Odyssey');
    expect(row.facts).toEqual([]);
    expect(row.expandable).toBe(false);
  });

  it('is expandable for a long description', () => {
    const label = 'Dust-jacket with the back flap blank, which appears to be a later state of the jacket found on some copies.';
    expect(toPrintingRow(sub(1, { impression_label: label }), 'X').expandable).toBe(true);
  });
});

describe('toLimitedCards and toPrintingRows', () => {
  const subs = [
    sub(1, { is_limited_edition: true, limited_edition_count: 250, limited_state: { name: 'Numbered', sort_order: 20 } }),
    sub(2, { is_limited_edition: true, limited_edition_count: 26, limited_state: { name: 'Lettered', sort_order: 10 } }),
    sub(3, { impression_label: 'Second printing: 1999.', sequence_number: 5 }),
    sub(4, { impression_label: 'First printing: 1997.', sequence_number: 2 }),
    sub(5, { is_limited_edition: true, limited_edition_count: null }),
  ];

  it('orders limited cards by kind and labels the print run', () => {
    const cards = toLimitedCards(subs, 'The Odyssey');
    expect(cards.map((c) => c.name)).toEqual(['Lettered edition', 'Numbered edition', 'Limited edition']);
    expect(cards.map((c) => c.copies)).toEqual(['Edition of 26', 'Edition of 250', null]);
    expect(cards[0].href).toBe('/sub-editions/2');
  });

  it('keeps only non-limited sub-editions as printings, in sequence order', () => {
    expect(toPrintingRows(subs, 'The Odyssey').map((r) => r.id)).toEqual([4, 3]);
  });

  it('shows the year of a limited edition only when it differs from the edition year', () => {
    const years = [
      sub(11, { is_limited_edition: true, publication_year: 2017, limited_state: { name: 'Numbered', sort_order: 20 } }),
      sub(12, { is_limited_edition: true, publication_year: 1999, limited_state: { name: 'Lettered', sort_order: 10 } }),
      sub(13, { is_limited_edition: true, publication_year: null, limited_state: { name: 'Artist', sort_order: 30 } }),
      sub(14, { is_limited_edition: true, limited_state: { name: 'Deluxe', sort_order: 40 } }),
    ];
    expect(toLimitedCards(years, 'Monte Cristo', 1999).map((c) => [c.id, c.year])).toEqual([
      [12, null],
      [11, 2017],
      [13, null],
      [14, null],
    ]);
    // Without an edition year the own year still shows
    expect(toLimitedCards(years, 'Monte Cristo').find((c) => c.id === 11)?.year).toBe(2017);
  });
});

describe('standard edition card', () => {
  const photo = { id: 1, storage_path: 'editions/1/E1_1.webp', caption: null, copyright_statement: null, is_main: true, sort_order: 1, source_type: null, source: null, author: null };
  const numbered = sub(10, { is_limited_edition: true, limited_edition_count: 500, limited_state: { name: 'Numbered', sort_order: 20 } });
  const lettered = sub(11, { is_limited_edition: true, limited_edition_count: 20, limited_state: { name: 'Lettered', sort_order: 10 } });
  const printing = (id: number) => sub(id, { impression_label: `Printing ${id}` });
  const edition = (extra: Record<string, unknown> = {}) => ({
    title: 'Neuromancer',
    is_limited_edition: false,
    photos: [photo],
    binding_type: 'Quarter cloth',
    slipcase: true,
    dustjacket: false,
    clamshell: false,
    ...extra,
  });

  it('is there for an edition with limited editions and printings', () => {
    const card = toStandardCard(edition(), [numbered, lettered, printing(1), printing(2)]);
    expect(card).toMatchObject({ chips: ['Quarter cloth', 'Slipcase'], printings: 2 });
    expect(card?.photos).toHaveLength(1);
  });

  it('is not there without a printing, even with photos of its own (only limited editions, like Suntup)', () => {
    expect(hasStandardEdition(edition(), [numbered, lettered])).toBe(false);
    expect(toStandardCard(edition({ photos: null }), [numbered, lettered])).toBeNull();
  });

  it('is not there without limited editions, or when the edition row itself is limited', () => {
    expect(hasStandardEdition(edition(), [printing(1)])).toBe(false);
    expect(hasStandardEdition(edition({ is_limited_edition: true }), [numbered, printing(1)])).toBe(false);
  });

  it('comes first in the card row, before the limited editions in their order of kind', () => {
    const cards = toVariantCards({ ...edition(), publication_year: 2025 }, [numbered, printing(1), lettered]);
    expect(cards.map((c) => (c.kind === 'standard' ? 'standard' : c.name))).toEqual(['standard', 'Lettered edition', 'Numbered edition']);
    expect(toVariantCards({ ...edition(), publication_year: 2025 }, [numbered, lettered]).map((c) => c.kind)).toEqual(['limited', 'limited']);
  });

  it('names the card block after what is in it', () => {
    expect(variantCardsHeading([{ kind: 'standard' }, { kind: 'limited' }])).toBe('Standard and limited editions');
    expect(variantCardsHeading([{ kind: 'limited' }, { kind: 'limited' }])).toBe('Limited editions');
  });

  it('leaves out empty chips', () => {
    expect(toStandardCard(edition({ binding_type: ' ', slipcase: false }), [numbered, printing(1)])?.chips).toEqual([]);
  });
});

describe('printingsSummary', () => {
  it('gives the number of printings and the span of years', () => {
    expect(printingsSummary([{ year: 2010 }, { year: 1999 }, { year: 2004 }])).toBe('3 printings · 1999 to 2010');
    expect(printingsSummary([{ year: 2025 }, { year: 2025 }])).toBe('2 printings · 2025');
    expect(printingsSummary([{ year: null }])).toBe('1 printing');
    expect(printingsSummary([{ year: 2001 }, { year: null }])).toBe('2 printings · 2001');
  });
});

describe('bandCounts', () => {
  it('names the standard edition with its printings on one line, then the photos', () => {
    expect(bandCounts({ titles: 1, limited: 2, printings: 2, photos: 24, standard: true })).toEqual({
      value: 2,
      label: 'limited editions',
      lines: ['plus a standard edition (2 printings)', '24 photos'],
    });
    expect(bandCounts({ titles: 1, limited: 2, printings: 0, photos: 3, standard: true })?.lines).toEqual([
      'plus a standard edition',
      '3 photos',
    ]);
    expect(bandCounts({ titles: 1, limited: 2, printings: 0, photos: 0, standard: false })?.lines).toEqual([]);
    expect(bandCounts({ titles: 3, limited: 2, printings: 1, photos: 0, standard: true })?.lines).toEqual([
      '2 limited editions',
      'plus a standard edition (1 printing)',
    ]);
  });

  it('shows titles first for an edition with several titles', () => {
    expect(bandCounts({ titles: 7, limited: 0, printings: 2, photos: 9 })).toEqual({
      value: 7,
      label: 'titles',
      lines: ['2 printings', '9 photos'],
    });
  });

  it('shows limited editions with printings and photos underneath', () => {
    expect(bandCounts({ titles: 1, limited: 3, printings: 1, photos: 18 })).toEqual({
      value: 3,
      label: 'limited editions',
      lines: ['1 printing', '18 photos'],
    });
    expect(bandCounts({ titles: 1, limited: 1, printings: 0, photos: 0 })?.label).toBe('limited edition');
  });

  it('shows printings when there are no limited editions', () => {
    expect(bandCounts({ titles: 1, limited: 0, printings: 4, photos: 1 })).toEqual({ value: 4, label: 'printings', lines: ['1 photo'] });
  });

  it('counts photos when there are no limited editions or printings', () => {
    expect(bandCounts({ titles: 1, limited: 0, printings: 0, photos: 5 })).toEqual({ value: 5, label: 'photos', lines: [] });
    expect(bandCounts({ titles: 1, limited: 0, printings: 0, photos: 1 })?.label).toBe('photo');
  });

  it('returns null when there is nothing to count (the page shows an empty Gloed block)', () => {
    expect(bandCounts({ titles: 1, limited: 0, printings: 0, photos: 0 })).toBeNull();
    expect(bandCounts({ titles: 0, limited: 0, printings: 0, photos: 0 })).toBeNull();
  });
});

describe('worksOf and containsTitles', () => {
  const works = worksOf({
    work_editions: [
      { id: 3, work: work(30, 'Iliás') },
      { id: 1, work: work(10, 'Odýsseia') },
      { id: 2, work: null },
    ],
  });

  it('orders titles by link and skips missing ones', () => {
    expect(works.map((w) => w.id)).toEqual([10, 30]);
  });

  it('marks the title you came from', () => {
    const { current, titles } = containsTitles(works, 30);
    expect(current?.id).toBe(30);
    expect(titles).toEqual([
      { id: 10, title: 'Odýsseia', current: false },
      { id: 30, title: 'Iliás', current: true },
    ]);
  });

  it('falls back to the first title when "from" is not in the edition', () => {
    expect(containsTitles(works, 999).current?.id).toBe(10);
    expect(containsTitles(works, null).current?.id).toBe(10);
    expect(containsTitles([], 5).current).toBeNull();
  });
});

describe('contributorsByRole', () => {
  it('groups names per role, each name once', () => {
    const role = contributorsByRole([
      { role: 'Illustrator', contributor: { id: 1, name: 'Doré, Gustave' } },
      { role: 'Illustrator', contributor: { id: 1, name: 'Doré, Gustave' } },
      { role: 'Translator', contributor: { id: 2, name: 'Fagles, Robert' } },
      { role: 'Editor', contributor: null },
    ]);
    expect(role('Illustrator')).toEqual(['Doré, Gustave']);
    expect(role('Translator')).toEqual(['Fagles, Robert']);
    expect(role('Editor')).toEqual([]);
  });
});

describe('own name and count note of a limited edition (sub_editions.name, count_note)', () => {
  it('uses the own name when filled in, otherwise the derived name as before', () => {
    expect(limitedEditionName('Standard', null, 'Unsigned First Edition')).toBe('Unsigned First Edition');
    expect(limitedEditionName('Named Edition', 'Hyde Edition: black paper', '  ')).toBe('Hyde Edition');
    expect(limitedEditionName('Lettered', null, null)).toBe('Lettered edition');
    expect(limitedEditionName(null, null)).toBe('Limited edition');
    expect(subEditionName({ name: 'Signed First Edition', limited_state: { name: 'Standard' } })).toBe('Signed First Edition');
    expect(subEditionName({ limited_state: { name: 'Numbered' } })).toBe('Numbered edition');
  });

  it('gives "Edition of N", else the count note, else nothing', () => {
    expect(copiesText({ limited_edition_count: 26, count_note: 'ignored' })).toBe('Edition of 26');
    expect(copiesText({ limited_edition_count: null, count_note: '20 copies together with the Signed First Edition' })).toBe(
      '20 copies together with the Signed First Edition'
    );
    expect(copiesText({ limited_edition_count: null, count_note: ' ' })).toBeNull();
    expect(copiesText({ limited_edition_count: null })).toBeNull();
    expect(countNoteOnly({ limited_edition_count: 6, count_note: 'x' })).toBeNull();
  });

  it('shows the own name and the count note on the cards; empty fields look as before', () => {
    const cards = toLimitedCards(
      [
        sub(1, { is_limited_edition: true, limited_edition_count: null, limited_state: { name: 'Standard', sort_order: 60 } }),
        sub(2, {
          is_limited_edition: true,
          limited_edition_count: null,
          limited_state: { name: 'Standard', sort_order: 60 },
          name: 'Unsigned First Edition',
          count_note: '20 copies together with the Signed First Edition',
        }),
        sub(3, { is_limited_edition: true, limited_edition_count: 6, limited_state: { name: 'Deluxe', sort_order: 40 }, name: 'Deluxe Edition', count_note: 'not shown' }),
      ],
      'Ready Player One'
    );
    expect(cards.map((c) => [c.name, c.copies])).toEqual([
      ['Deluxe Edition', 'Edition of 6'],
      ['Standard edition', null],
      ['Unsigned First Edition', '20 copies together with the Signed First Edition'],
    ]);
    // Only a count note may wrap under the name; "Edition of 6" stays next to it
    expect(cards.map((c) => c.copiesIsNote)).toEqual([false, false, true]);
  });
});

describe('limitedDescription: the name prefix of impression_label', () => {
  const label = 'Artist Edition: NOT a hard-capped/numbered tier, sold via a time-window ordering model.';

  it('leaves out "Name:" when the own name is filled in', () => {
    expect(limitedDescription({ name: 'Artist Edition', impression_label: label })).toBe(
      'NOT a hard-capped/numbered tier, sold via a time-window ordering model.'
    );
    expect(limitedDescription({ name: 'Standard Edition (Black)', impression_label: 'Standard Edition (Black): limited to 375 copies.' })).toBe(
      'Limited to 375 copies.'
    );
  });

  it('ignores case and extra spaces around the name and the colon', () => {
    expect(limitedDescription({ name: 'Lettered  Edition', impression_label: '  lettered edition :  Limited to 26 copies.' })).toBe(
      'Limited to 26 copies.'
    );
  });

  it('keeps the description as it is without a name', () => {
    expect(limitedDescription({ name: null, impression_label: label })).toBe(label);
    expect(limitedDescription({ name: '  ', impression_label: label })).toBe(label);
    expect(limitedDescription({ impression_label: label })).toBe(label);
  });

  it('keeps the description when it does not start with the name and a colon', () => {
    const unsigned = 'Unsigned Edition (limitation not stated by publisher). Reference/main tier: rebound in goatskin.';
    expect(limitedDescription({ name: 'Unsigned First Edition', impression_label: unsigned })).toBe(unsigned);
    expect(limitedDescription({ name: 'Artist Edition', impression_label: 'Artist Edition signed by the artist' })).toBe(
      'Artist Edition signed by the artist'
    );
    expect(limitedDescription({ name: 'Edition', impression_label: 'Artist Edition: x' })).toBe('Artist Edition: x');
  });

  it('starts the stripped description with a capital letter', () => {
    expect(limitedDescription({ name: 'Deluxe Edition', impression_label: 'Deluxe Edition: limited to 6 copies. Rarest tier.' })).toBe(
      'Limited to 6 copies. Rarest tier.'
    );
    expect(limitedDescription({ name: 'Artist Edition', impression_label: 'Artist Edition: 21 full-colour paintings.' })).toBe(
      '21 full-colour paintings.'
    );
    // Without stripping the text is left exactly as it is, also its first letter
    expect(limitedDescription({ name: null, impression_label: 'limited to 6 copies.' })).toBe('limited to 6 copies.');
  });

  it('keeps line breaks for the note, returns null when nothing is left', () => {
    expect(limitedDescription({ name: 'Deluxe Edition', impression_label: 'Deluxe Edition:\nFirst line.\n\nSecond.' })).toBe(
      'First line.\n\nSecond.'
    );
    expect(limitedDescription({ name: 'Deluxe Edition', impression_label: 'Deluxe Edition:' })).toBeNull();
    expect(limitedDescription({ name: 'Deluxe Edition', impression_label: null })).toBeNull();
  });

  it('is used for the card description, on one line', () => {
    const [card] = toLimitedCards(
      [sub(1, { is_limited_edition: true, name: 'Artist Edition', impression_label: 'Artist Edition:\n  Reversible  dustjacket.' })],
      'Red Rising'
    );
    expect(card.description).toBe('Reversible dustjacket.');
  });
});
