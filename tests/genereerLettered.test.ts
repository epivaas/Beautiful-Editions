import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { EDITIES, LETTERED, letteredHerstelSql, letteredSql } from '../scripts/genereer-lettered.mjs';

describe('genereer-lettered', () => {
  it('kent de twee facsimile\'s met hun oplage en nummers C.1 / C.2', () => {
    expect(EDITIES.map((e: { groep: string; edition_id: number; oplage: number }) => [e.groep, e.edition_id, e.oplage])).toEqual([
      ['FA-005', 3010, 1750],
      ['FA-007', 3048, 2750],
    ]);
    expect(EDITIES.map((e: { lettered_cat: string }) => e.lettered_cat)).toEqual(['1384.2', '1422.2']);
    expect(LETTERED.oplage).toBe(25);
  });

  it('weigert nummers die C.1 / C.2 niet volgen', () => {
    expect(() => letteredSql([{ ...EDITIES[0], lettered_cat: '1384.3' }])).toThrow();
    expect(() => letteredSql([])).toThrow();
  });

  it('maakt de Numbered, voegt een Lettered toe en zet de editie op container', () => {
    const sql = letteredSql();
    expect(sql).toContain("name = 'Numbered Edition'");
    expect(sql).toContain("'Lettered Edition'");
    expect(sql).toContain("'25 lettered copies not for sale'");
    expect(sql).toContain('set is_limited_edition = false, limited_edition_count = null');
    expect(sql).toMatch(/raise exception E'DROOGLOOP/);
    expect(sql).toContain('-- commit;');
    expect(sql).toContain("(3010),    -- FA-005\n  (3048);    -- FA-007");
  });

  it('herstel verwijdert de Lettered en zet terug uit de back-up', () => {
    const sql = letteredHerstelSql();
    expect(sql).toContain('delete from public.sub_editions s using herstel_fl h where s.id = h.lettered');
    expect(sql).toContain("Een Lettered heeft intussen foto''s.");
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    expect(fs.readFileSync('docs/design/datacorrectie-folio-lettered.sql', 'utf8')).toBe(letteredSql());
    expect(fs.readFileSync('docs/design/datacorrectie-folio-lettered-herstel.sql', 'utf8')).toBe(letteredHerstelSql());
  });
});
