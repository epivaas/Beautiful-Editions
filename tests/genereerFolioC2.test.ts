import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { parseCsv } from '../scripts/genereer-patroon-a.mjs';
import { CSV, ENKEL, PROEF, c2Bestanden, c2HerstelSql, c2Sql, leesC2, porties } from '../scripts/genereer-folio-c2.mjs';

type Sub = { state: string; name: string; oplage: number | null; count_note: string | null; label: string; notes: string | null; nr: string; seq: number };
type Editie = { edition_id: number; cat: string; oplage_editie: number | null; subs: Sub[]; zekerheid: string };
const rijen = parseCsv(fs.readFileSync(CSV, 'utf8'));
const { klaar, wacht } = leesC2(rijen) as { klaar: Editie[]; wacht: Editie[] };
const vind = (id: number) => klaar.find((e) => e.edition_id === id)!;

describe('genereer-folio-c2', () => {
  it('leest ronde C2: 30 edities, 59 subedities, niets wacht', () => {
    expect(klaar).toHaveLength(30);
    expect(wacht).toEqual([]);
    expect(klaar.reduce((t, e) => t + e.subs.length, 0)).toBe(59);
    expect(vind(2867).subs.map((s) => s.nr)).toEqual(['1245.5.1', '1245.5.2']);
    expect(vind(3084).subs.map((s) => [s.nr, s.state, s.oplage])).toEqual([['1458.1', 'Numbered', 1980], ['1458.2', 'Lettered', 20]]);
  });

  it('E3666: één subeditie Limited 1000 met het hele nummer en de notes van LibraryThing', () => {
    expect(ENKEL).toEqual([3666]);
    expect(vind(3666).subs).toEqual([expect.objectContaining({
      nr: '2036', state: 'Limited', oplage: 1000, label: 'Limited to 1000 copies', seq: 1,
      notes: 'A copy reviewed by u/wcarter (LibraryThing) is numbered "No. 726 of 980 copies"; the LibraryThing wiki also gives 980 copies.',
    })]);
  });

  it('labels: "signed and numbered" bij de zeven (in cijfers), alle lettered "not for sale"', () => {
    expect(vind(3149).subs[0].label).toBe('Limited to 1000 copies, signed and numbered by the artist on the etching');
    expect(vind(3224).subs[0].label).toBe('Limited to 1000 copies, signed and numbered by the artist on the etching');
    expect(vind(3451).subs[0].label).toBe('Limited to 1000 copies, signed and numbered by the artist on the etching');
    expect(vind(3295).subs[0].label).toBe('Limited to 1000 copies, signed and numbered by the artist on the engraving');
    expect(klaar.filter((e) => /one thousand/.test(e.subs.map((s) => s.label).join(' ')))).toEqual([]);
    expect(vind(3457).subs[0].label).toBe('Limited to 780 signed and numbered copies');
    expect(vind(3615).subs[0].label).toBe('Limited to 1000 copies signed and numbered by the artist');
    const signed = klaar.filter((e) => /signed/.test(e.subs[0].label)).map((e) => e.edition_id).sort();
    expect(signed).toEqual([3149, 3224, 3295, 3379, 3451, 3457, 3615]);
    expect(vind(3084).subs[1].label).toBe('20 lettered copies not for sale');
    const lettered = klaar.flatMap((e) => e.subs).filter((s) => s.state === 'Lettered');
    expect(lettered.every((s) => / lettered copies not for sale$/.test(s.label))).toBe(true);
    const hors = klaar.filter((e) => /hors/.test(e.subs[1]?.notes ?? '')).map((e) => e.edition_id).sort();
    expect(hors).toEqual([3150, 3268, 3408, 3424, 3582, 3604, 3605, 3640]);
    expect(vind(3150).subs[1]).toMatchObject({
      label: '20 lettered copies not for sale',
      notes: 'The edition statement describes these as ‘20 lettered copies hors commerce’.',
    });
    expect(vind(3150).subs[0].notes).toBeNull();
    expect(vind(3149).subs[1].label).toBe('30 copies numbered in Roman numerals');
    expect(vind(3516).subs[0]).toMatchObject({ state: 'Limited', label: 'Limited to 1000 copies' });
  });

  it('proef E3084, dan E3666 apart, dan porties van hoogstens 10', () => {
    const p = porties(klaar) as Editie[][];
    expect(PROEF).toBe(3084);
    expect(p.map((d) => d.length)).toEqual([1, 1, 10, 9, 9]);
    expect(p[0][0].edition_id).toBe(3084);
    expect(p[1][0].edition_id).toBe(3666);
  });

  it('weigert een fout voorstel', () => {
    const e = vind(3084);
    expect(() => c2Sql([{ ...e, subs: [e.subs[0]] }])).toThrow();
    expect(() => c2Sql([{ ...e, subs: [{ ...e.subs[0], nr: '1458' }, e.subs[1]] }])).toThrow();
    expect(() => c2Sql([{ ...e, subs: [e.subs[0], { ...e.subs[1], state: 'Numbered', name: 'Numbered Edition' }] }])).toThrow();
    expect(() => c2Sql([{ ...e, oplage_editie: 1999 }])).toThrow();
    expect(() => c2Sql([{ ...e, subs: [e.subs[0], { ...e.subs[1], label: '' }] }])).toThrow();
    expect(() => c2Sql([e, e])).toThrow();
    expect(() => c2Sql([])).toThrow();
    expect(() => c2Sql([{ ...vind(3666), subs: [{ ...vind(3666).subs[0], nr: '2036.1' }] }])).toThrow();
  });

  it('maakt C.1 met foto\'s en fysieke velden, C.2 zonder, en controleert de nummers', () => {
    const sql = c2Sql([vind(3084)]);
    expect(sql).toContain("(3084, 1, 'Numbered', 'Numbered Edition', 1980, null, '1458.1',");
    expect(sql).toContain("(3084, 2, 'Lettered', 'Lettered Edition', 20, null, '1458.2',");
    expect(sql).toContain('case when v.seq = 1 then e.binding_type end');
    expect(sql).toContain('case when v.seq = 1 then e.slipcase else false end');
    expect(sql).toContain('where n.seq = 1\n  and ph.edition_id = n.edition_id');
    expect(sql).toContain('een nieuw nummer is al in gebruik');
    expect(sql).toContain('CONTROLE catalogusnummers: editie ongewijzigd, elk nieuw nummer precies één keer');
    expect(sql).toMatch(/raise exception E'DROOGLOOP/);
    expect(sql).toContain('-- commit;');
  });

  it('herstel zet foto\'s, editie en subedities terug uit de back-up', () => {
    const sql = c2HerstelSql();
    expect(sql).toContain('set edition_id = f.edition_id_oud, sub_edition_id = f.sub_oud, is_main = f.main_oud');
    expect(sql).toContain('delete from public.sub_editions s using herstel_c2 h where s.id = h.sub_edition_id;');
    expect(sql).toContain('heeft intussen nog een subeditie');
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(c2Bestanden(rijen))) {
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
