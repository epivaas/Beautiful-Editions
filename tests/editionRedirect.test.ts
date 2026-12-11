import { describe, expect, it, vi } from 'vitest';

type Answer = { data: unknown; error: { code?: string; message: string } | null };

// One scripted Supabase answer per call; records the filters the query used.
const state = vi.hoisted(() => ({ answer: { data: null, error: null } as Answer, calls: [] as unknown[][] }));

vi.mock('@/utils/supabase', () => {
  const builder = (table: string) => {
    const query = {
      select: (cols: string) => (state.calls.push(['select', table, cols]), query),
      eq: (col: string, value: unknown) => (state.calls.push(['eq', col, value]), query),
      maybeSingle: async () => state.answer,
    };
    return query;
  };
  return { supabase: { from: builder } };
});

import { getEditionRedirect } from '../app/lib/editionPageQuery';

describe('getEditionRedirect', () => {
  it('returns the new edition of a merged edition row', async () => {
    state.calls = [];
    state.answer = { data: { new_edition_id: 4148 }, error: null };
    expect(await getEditionRedirect(4110)).toBe(4148);
    expect(state.calls).toEqual([
      ['select', 'edition_redirects', 'new_edition_id'],
      ['eq', 'old_edition_id', 4110],
    ]);
  });

  it('returns null when there is no redirect', async () => {
    state.answer = { data: null, error: null };
    expect(await getEditionRedirect(1)).toBeNull();
  });

  it('returns null when the table does not exist yet', async () => {
    const spy = vi.spyOn(console, 'error').mockImplementation(() => {});
    state.answer = { data: null, error: { code: 'PGRST205', message: "Could not find the table 'public.edition_redirects'" } };
    expect(await getEditionRedirect(4110)).toBeNull();
    spy.mockRestore();
  });

  it('never redirects an edition to itself', async () => {
    state.answer = { data: { new_edition_id: 4110 }, error: null };
    expect(await getEditionRedirect(4110)).toBeNull();
  });
});
