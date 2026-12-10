import { describe, expect, it, vi } from 'vitest';

type Response = { data: unknown[] | null; error: { message: string } | null };

// Scripted Supabase answers per table; a table without answers returns no rows.
const state = vi.hoisted(() => ({ responses: new Map<string, Response[]>() }));

vi.mock('next/cache', () => ({
  unstable_cache: <A extends unknown[], R>(fn: (...args: A) => Promise<R>) => fn,
}));

vi.mock('@/utils/supabase', () => {
  const answer = (table: string): Response => state.responses.get(table)?.shift() ?? { data: [], error: null };
  const builder = (table: string) => {
    const query = {
      select: () => query,
      order: () => query,
      eq: () => query,
      range: async () => answer(table),
      then: (resolve: (value: Response) => unknown, reject: (reason: unknown) => unknown) =>
        Promise.resolve(answer(table)).then(resolve, reject),
    };
    return query;
  };
  return { supabase: { from: builder } };
});

import { getEditionIndex } from '../app/lib/searchQueries';

function edition(id: number, extra: Record<string, unknown> = {}) {
  return {
    id,
    title: `Edition ${id}`,
    publication_year: 2020,
    language: 'English',
    binding_type: null,
    slipcase: false,
    series_id: null,
    publisher_id: 6,
    ...extra,
  };
}

describe('getEditionIndex limited filter', () => {
  it('marks an edition limited when one of its sub-editions is limited, or (temporarily) by its own flag', async () => {
    state.responses.set('editions', [
      {
        data: [
          edition(1), // has a limited sub-edition
          edition(2, { is_limited_edition: true }), // own flag only, as the 66 Folio editions without a sub-edition
          edition(3, { is_limited_edition: false }), // nothing limited
        ],
        error: null,
      },
    ]);
    // The query asks only for limited sub-editions (is_limited_edition = true)
    state.responses.set('sub_editions', [{ data: [{ id: 10, edition_id: 1 }], error: null }]);
    state.responses.set('publishers', [{ data: [{ id: 6, name: 'Curious King' }], error: null }]);

    const index = await getEditionIndex();
    expect(index.map((e) => [e.id, e.limited])).toEqual([
      [1, true],
      [2, true], // temporary, until the 66 Folio editions are corrected
      [3, false],
    ]);
  });
});
