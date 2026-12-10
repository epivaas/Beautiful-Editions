import { afterEach, describe, expect, it, vi } from 'vitest';

type Response = { data: unknown[] | null; error: { message: string; code?: string } | null };

// Scripted Supabase answers per table; a table without answers returns no rows.
const state = vi.hoisted(() => ({ responses: new Map<string, Response[]>(), queries: [] as string[] }));

// Like Next's unstable_cache: only a resolved value is stored; a thrown error stores nothing.
vi.mock('next/cache', () => {
  const store = new Map<string, unknown>();
  return {
    unstable_cache:
      <A extends unknown[], R>(fn: (...args: A) => Promise<R>, keyParts: string[]) =>
      async (...args: A): Promise<R> => {
        const key = JSON.stringify(keyParts);
        if (store.has(key)) return store.get(key) as R;
        const value = await fn(...args);
        store.set(key, value);
        return value;
      },
  };
});

vi.mock('@/utils/supabase', () => {
  const answer = (table: string): Response => {
    state.queries.push(table);
    return state.responses.get(table)?.shift() ?? { data: [], error: null };
  };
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

import { getPublisherList, getTitleList, orNull } from '../app/lib/overviewQueries';

const failure = { data: null, error: { message: 'connection reset', code: '08006' } };

function answers(table: string, ...list: Response[]) {
  state.responses.set(table, list);
}

afterEach(() => {
  state.responses.clear();
  state.queries.length = 0;
  vi.restoreAllMocks();
});

describe('overview lists and Supabase errors', () => {
  it('throws on an error instead of caching an empty list, and fetches again next time', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => {});
    const work = {
      id: 1,
      original_title: 'The Lighthouse',
      english_title: null,
      sort_title: 'Lighthouse',
      original_publication_year: '1927',
      work_authors: [{ author: { id: 7, name: 'A. Writer' } }],
      work_editions: [{ count: 3 }],
    };
    answers('works', failure, { data: [work], error: null });

    await expect(getTitleList()).rejects.toThrow('getTitleList failed on works');
    expect(log).toHaveBeenCalledWith('[overview] getTitleList failed on works:', '08006', 'connection reset');

    // Not cached as []: the next call queries Supabase again and gets the rows.
    const rows = await getTitleList();
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({ id: 1, title: 'The Lighthouse', editions: 3 });
    expect(state.queries.filter((t) => t === 'works')).toHaveLength(2);

    // A successful result is cached as before.
    await getTitleList();
    expect(state.queries.filter((t) => t === 'works')).toHaveLength(2);
  });

  it('does not cache publishers with zero counts when the edition count fails', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => {});
    answers('publishers', { data: [{ id: 3, name: 'Fine Press' }], error: null }, { data: [{ id: 3, name: 'Fine Press' }], error: null });
    answers('editions', failure, {
      data: [{ id: 10, publisher_id: 3, series_id: null, publication_year: 1990, work_editions: [{ work_id: 1 }] }],
      error: null,
    });

    await expect(getPublisherList()).rejects.toThrow('getEditionAggregates failed on editions');
    expect(log).toHaveBeenCalledWith('[overview] getEditionAggregates failed on editions:', '08006', 'connection reset');

    const [publisher] = await getPublisherList();
    expect(publisher).toMatchObject({ id: 3, name: 'Fine Press', editions: 1, titles: 1 });
  });

  it('orNull leaves out only the block: null instead of an error', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    await expect(orNull(Promise.reject(new Error('getTitleList failed on works')))).resolves.toBeNull();
    await expect(orNull(Promise.resolve([1]))).resolves.toEqual([1]);
  });
});
