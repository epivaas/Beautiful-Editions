import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { BEGELEIDING, EDITIES, MAAT_2007, PROEF, STAND, bestandenLs, portiesLs } from '../scripts/genereer-folio-ls.mjs';

type W = { voor: unknown; na: unknown };
type Ingreep = { soort: string; id?: number; velden?: Record<string, unknown>; verwacht?: Record<string, unknown>; ids?: number[] };
type Groep = { groep: string; oplage: number; lettered: number | null; ingrepen: Ingreep[] };
type Portie = { portie: string; groepen: Groep[] };

const s = JSON.parse(fs.readFileSync(STAND, 'utf8'));
const delen = portiesLs(s) as unknown as Portie[];
const alle = delen.flatMap((p) => p.groepen);
const groep = (id: number) => alle.find((g) => g.groep === `E${id}`)!;
const ingreep = (id: number, soort: string) => groep(id).ingrepen.find((i) => i.soort === soort)!;
const na = (i: Ingreep) => Object.fromEntries(Object.entries(i.velden as Record<string, W>).map(([k, w]) => [k, w.na]));

describe('genereer-folio-ls (Letterpress Shakespeare)', () => {
  it('38 edities zonder E3085: proef E3052, dan porties van hoogstens 10', () => {
    expect(EDITIES).toHaveLength(38);
    expect(EDITIES).not.toContain(3085);
    expect(PROEF).toBe(3052);
    expect(delen.map((p) => p.groepen.length)).toEqual([1, 10, 9, 9, 9]);
    expect(delen[0].groepen[0].groep).toBe('E3052');
  });

  it('groepen naar de bron: 11 × 3750 + 25 lettered, Sonnets 1980 + 20, 26 × 1000 zonder lettered', () => {
    expect(alle.filter((g) => g.oplage === 3750 && g.lettered === 25)).toHaveLength(11);
    expect(alle.filter((g) => g.oplage === 1980 && g.lettered === 20).map((g) => g.groep)).toEqual(['E3180']);
    expect(alle.filter((g) => g.oplage === 1000 && g.lettered === null)).toHaveLength(26);
    expect(groep(3309).ingrepen.some((i) => i.soort === 'nieuweSub')).toBe(false);
  });

  it('.1 wordt Numbered met label en notes; .2 weg; Lettered krijgt .2', () => {
    expect(na(ingreep(3052, 'sub'))).toMatchObject({
      limited_state_id: 2, name: 'Numbered Edition', impression_label: 'Limited to 3750 numbered copies', notes: BEGELEIDING,
    });
    expect(ingreep(3052, 'weg')).toMatchObject({ verwacht: { catalogue_number: '1426.2', is_limited_edition: false } });
    expect(ingreep(3052, 'nieuweSub').velden).toMatchObject({ catalogue_number: '1426.2', limited_edition_count: 25, impression_label: '25 lettered copies not for sale' });
    expect(ingreep(3052, 'fotos').ids).toHaveLength(9);
    expect(BEGELEIDING).toContain('available to purchase separately in 2016');
    const d = na(ingreep(3193, 'sub'));
    expect(d.impression_label).toBe('Limited to 1000 numbered copies');
    expect(d.notes).toMatch(/^The leaf following the title-page reads in part ‘Only 1000 copies .* numbered in harmony .*’\. Issued in a two-volume/);
    expect(d).not.toHaveProperty('count_note');
    expect(na(ingreep(3309, 'sub')).notes).toMatch(/^Only 1000 copies printed, numbered in harmony with earlier volumes in the series\. Issued/);
  });

  it('de vier van 2007: doos in plaats van slip case, en de maat van het begeleidingsdeel in de notes', () => {
    for (const id of [2984, 3003, 3011, 3038]) {
      const e = na(ingreep(id, 'editie'));
      expect(e).toMatchObject({ is_limited_edition: false, slipcase: false, clamshell: true });
      expect(e.notes).toMatch(new RegExp(`available to purchase separately from 2016\\. Vol\\. \\[2\\] measures ${MAAT_2007[id as keyof typeof MAAT_2007]} \\(Folio 78\\)\\.$`));
      expect(na(ingreep(id, 'sub'))).toMatchObject({ clamshell: true, typeface: 'Baskerville', binding_type: 'Quarter goatskin leather' });
    }
    expect(MAAT_2007).toEqual({ 2984: '222 × 142 × 30 mm', 3003: '222 × 143 × 31 mm', 3011: '222 × 143 × 26 mm', 3038: '222 × 142 × 31 mm' });
  });

  it('elke editie wordt een container; alleen de vier van 2007 krijgen meer dan vlag en oplage', () => {
    for (const g of alle) {
      const e = na(ingreep(Number(g.groep.slice(1)), 'editie'));
      expect(e.is_limited_edition).toBe(false);
      const extra = Object.keys(e).filter((k) => !['is_limited_edition', 'limited_edition_count'].includes(k));
      expect(extra).toEqual(Number(g.groep.slice(1)) in MAAT_2007 ? ['slipcase', 'clamshell', 'notes'] : []);
    }
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(bestandenLs(s))) {
      expect(inhoud).not.toContain('\r');
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
