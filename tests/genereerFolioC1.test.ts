import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { parseCsv } from '../scripts/genereer-patroon-a.mjs';
import { CSV, PROEF, c1Bestanden, c1HerstelSql, c1Sql, heelNummer, leesC1, porties, toegestaneNummers } from '../scripts/genereer-folio-c1.mjs';

type Editie = {
  edition_id: number; state: string; nieuw_nr: string; zekerheid: string; oplage: number | null; notes: string | null; gedeeld: number;
};
const rijen = parseCsv(fs.readFileSync(CSV, 'utf8'));
const { klaar, wacht } = leesC1(rijen) as { klaar: Editie[]; wacht: Editie[] };

describe('genereer-folio-c1', () => {
  it('neemt het hele catalogusnummer, zonder .0 en zonder .1', () => {
    expect(heelNummer('1500.0')).toBe('1500');
    expect(heelNummer('2141')).toBe('2141');
    expect(heelNummer('189.91')).toBe('189.91');
    expect(() => heelNummer('12a')).toThrow();
    expect(toegestaneNummers('1002.5')).toEqual(['1002.5', '1002.5.1']);
    expect(toegestaneNummers('2141')).toEqual(['2141']);
  });

  it('leest ronde C1 uit het csv: 32 klaar, niets wacht; E3127 staat er niet in, E874 wel met 407.0', () => {
    expect(klaar).toHaveLength(32);
    expect(wacht).toEqual([]);
    expect(klaar.some((e) => e.edition_id === 3127)).toBe(false);
    expect(rijen.filter((r) => r.edition_id === '3127').map((r) => r.ronde))
      .toEqual(['apart', 'apart', 'apart']);
    expect(klaar.find((e) => e.edition_id === 874)).toMatchObject({
      state: 'Limited', oplage: 675, nieuw_nr: '407.0', gedeeld: 34, notes: 'Some Folio prospectuses give 750 sets.',
    });
    expect(klaar.find((e) => e.edition_id === 1668)?.nieuw_nr).toBe('1002.5.1');
    expect(klaar.find((e) => e.edition_id === 3432)).toMatchObject({ state: 'Limited', oplage: 480 });
    expect(klaar.find((e) => e.edition_id === 3479)?.state).toBe('Limited');
    expect(klaar.find((e) => e.edition_id === 865)).toMatchObject({ state: 'Limited', oplage: 500, nieuw_nr: '398.5' });
    const genesis = klaar.find((e) => e.edition_id === PROEF);
    expect(genesis).toMatchObject({ state: 'Numbered', nieuw_nr: '2141', oplage: 750 });
    expect(klaar.find((e) => e.edition_id === 3177)).toMatchObject({ state: 'Limited', oplage: 2750, notes: null });
    expect(klaar.find((e) => e.edition_id === 2792)?.notes)
      .toBe('A further 1000 copies were published by the British Library in a different binding (Folio 78).');
    expect(klaar.find((e) => e.edition_id === 2726)?.notes).toBeNull();
    expect(klaar.find((e) => e.edition_id === 3479)).toMatchObject({ state: 'Limited', notes: null });
  });

  it('proef apart, daarna even grote porties van hoogstens 10; E874 in portie 03', () => {
    const p = porties(klaar);
    expect(p.map((d) => d.length)).toEqual([1, 10, 10, 10, 1]);
    expect(p[0][0].edition_id).toBe(PROEF);
    expect(p[2].some((e) => e.edition_id === 874)).toBe(true);
    expect(p[4].map((e) => e.edition_id)).toEqual([3432]);
    // 02 en 04 zijn dezelfde als zonder E874
    const zonder = porties(klaar.filter((e) => e.edition_id !== 874), PROEF, {});
    expect(p[1]).toEqual(zonder[1]);
    expect(p[3]).toEqual(zonder[3]);
  });

  it('weigert een fout voorstel', () => {
    const g = klaar.find((e) => e.edition_id === PROEF)!;
    expect(() => c1Sql([{ ...g, nieuw_nr: '2141.1' }])).toThrow();
    expect(() => c1Sql([{ ...klaar.find((e) => e.edition_id === 1668)!, nieuw_nr: '1002.5.2' }])).toThrow();
    expect(() => c1Sql([{ ...g, state: 'Signed' }])).toThrow();
    expect(() => c1Sql([{ ...g, oplage: null, count_note: null }])).toThrow();
    expect(() => c1Sql([g, g])).toThrow();
    expect(() => c1Sql([])).toThrow();
    const e874 = klaar.find((e) => e.edition_id === 874)!;
    expect(() => c1Sql([{ ...e874, nieuw_nr: '407' }])).toThrow();
    expect(() => c1Sql([{ ...e874, gedeeld: 33 }])).toThrow();
    expect(() => c1Sql([{ ...g, gedeeld: 1 }])).toThrow();
  });

  it('maakt een limited subeditie, verhuist de foto\'s en maakt de editie een container', () => {
    const sql = c1Sql([klaar.find((e) => e.edition_id === PROEF)!]);
    expect(sql).toContain("(3772, '2141', 2017, 750, 'Numbered', 'Numbered Edition', 750, null, '2141',");
    expect(sql).toContain('and s.notes is not distinct from v.notes');
    expect(sql).toContain('set sub_edition_id = n.sub_edition_id,\n    edition_id = null,');
    expect(sql).toContain('set is_limited_edition = false,\n    limited_edition_count = null');
    expect(sql).toContain('nummer % is al in gebruik door %');
    expect(sql).toMatch(/raise exception E'DROOGLOOP/);
    expect(sql).toContain('-- commit;');
  });

  it('E874: gedeeld nummer 407.0, controles rekenen met de 34 andere subedities', () => {
    const sql = c1Sql([klaar.find((e) => e.edition_id === 874)!]);
    expect(sql).toContain("(874, '407.0', 1976, null, 'Limited', 'Limited Edition', 675, null, '407.0',");
    expect(sql).toContain("'Some Folio prospectuses give 750 sets.', 34)");
    expect(sql).toContain('x.n = 1 + v.gedeeld');
    expect(sql).toContain('mag alleen gedeeld worden met % subedities');
  });

  it('herstel zet foto\'s, editie en subeditie terug uit de back-up', () => {
    const sql = c1HerstelSql();
    expect(sql).toContain('set edition_id = f.edition_id_oud, sub_edition_id = f.sub_oud, is_main = f.main_oud');
    expect(sql).toContain('delete from public.sub_editions s using herstel_c1 h where s.id = h.sub_edition_id;');
    expect(sql).toContain("heeft intussen andere foto''s dan bij de correctie.");
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(c1Bestanden(rijen))) {
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
