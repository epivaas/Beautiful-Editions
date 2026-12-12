import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { STAND, bestandenD, portiesD } from '../scripts/genereer-folio-d.mjs';
import { controleerPortie, lit, portieSql } from '../scripts/folio-ingrepen.mjs';

type W = { voor: unknown; na: unknown };
type Ingreep = {
  soort: string; id?: number; sleutel?: string; velden: Record<string, unknown>; verwacht?: Record<string, unknown>;
  ids?: number[]; van?: number; naar?: number; werken?: number[]; bijdragers?: { contributor_id: number; role: string }[];
};
type Groep = { groep: string; ingrepen: Ingreep[] };
type Portie = { ronde: string; portie: string; groepen: Groep[]; limitedStates: Record<number, string> };

const s = JSON.parse(fs.readFileSync(STAND, 'utf8'));
const delen = portiesD(s) as unknown as Portie[];
const groep = (g: string) => delen.flatMap((p) => p.groepen).find((x) => x.groep === g)!;
const ingreep = (g: string, soort: string, id?: number) => groep(g).ingrepen.find((i) => i.soort === soort && (id === undefined || i.id === id))!;
const na = (i: Ingreep) => Object.fromEntries(Object.entries(i.velden as Record<string, W>).map(([k, w]) => [k, w.na]));

describe('genereer-folio-d (ronde D)', () => {
  it('twee porties: de vijf eenvoudige, dan E3267 en E3348', () => {
    expect(delen.map((p) => p.groepen.map((g) => g.groep))).toEqual([
      ['E796', 'E1277', 'E327', 'E2003', 'E3400'],
      ['E3267', 'E3348'],
    ]);
  });

  it('vlag en oplage van de vijf eenvoudige', () => {
    expect(na(ingreep('E796', 'editie'))).toEqual({ is_limited_edition: false });
    expect(na(ingreep('E1277', 'editie'))).toEqual({ is_limited_edition: false, limited_edition_count: null });
    expect(na(ingreep('E327', 'editie'))).toEqual({ is_limited_edition: false, limited_edition_count: null });
    expect(na(ingreep('E327', 'sub', 95))).toEqual({ name: 'Limited Edition' });
    expect(groep('E327').ingrepen.some((i) => i.id === 94)).toBe(false); // S94 blijft "normal variant" met zijn foto's
    expect(na(ingreep('E2003', 'sub', 4361))).toEqual({ limited_state_id: 8, name: 'Limited Edition' });
    expect(na(ingreep('E3400', 'sub', 7328))).toEqual({ name: 'Limited Edition', impression_label: 'Limited to 1000 copies' });
    expect(ingreep('E3400', 'weg')).toMatchObject({ id: 7329, verwacht: { catalogue_number: '2168.0', edition_id: 3400 } });
  });

  it('heruitgaven: nieuwe editie zonder nummer, printing verhuist met haar nummer, Lettered .3', () => {
    const ed = ingreep('E3267', 'nieuweEditie');
    expect(ed.velden).toMatchObject({ catalogue_number: null, publication_year: 2014, is_limited_edition: false, title: 'The Holy Land, Egypt and Nubia' });
    expect(ed.werken).toEqual([1876]);
    expect(ed.bijdragers).toHaveLength(2);
    expect(na(ingreep('E3267', 'sub', 7186))).toEqual({ edition_id: { nieuw: 'E3267-2014' }, sequence_number: 1 });
    expect(ingreep('E3267', 'nieuweSub').velden).toMatchObject({ catalogue_number: '1637.3', limited_edition_count: 20, name: 'Lettered Edition' });
    expect(ingreep('E3267', 'fotos')).toMatchObject({ van: 3267, naar: 7185 });
    expect(ingreep('E3267', 'fotos').ids).toHaveLength(14);
    expect(na(ingreep('E3348', 'sub', 7275))).toMatchObject({
      limited_state_id: 8, limited_edition_count: 1000, impression_label: 'Limited to 1000 copies, each signed by Quentin Blake',
      binding_type: 'Full leather', size_dimensions: '266 × 222 × 27 mm.', typeface: 'Garamond', slipcase: true,
    });
    expect(ingreep('E3348', 'nieuweSub').velden).toMatchObject({ catalogue_number: '1718.3', limited_edition_count: 25 });
    expect(ingreep('E3348', 'nieuweEditie').velden).toMatchObject({ catalogue_number: null, publication_year: 2016 });
  });

  it('het script controleert vooraf en achteraf, en kan leeg nummer weigeren', () => {
    const sql = bestandenD(s)['datacorrectie-folio-d-02.sql'];
    expect(sql).toMatch(/is_nullable = 'NO' and column_name = any \(array\[[^\]]*'catalogue_number', 'sequence_number'/);
    expect(sql).toContain('nummer 1637.3 is al in gebruik');
    expect(sql).toContain('CONTROLE S7185: de rest van de rij ongewijzigd');
    expect(sql).toMatch(/raise exception E'DROOGLOOP/);
    expect(sql).not.toContain('\r');
    const een = bestandenD(s)['datacorrectie-folio-d-01.sql'];
    expect(een).toContain('verwijst naar een subeditie die weggaat');
    expect(een).toContain('delete from public.sub_editions where id in (7329);');
  });

  it('weigert een onvolledige of dubbele ingreep', () => {
    const p = delen[0];
    expect(() => controleerPortie({ ...p, groepen: [...p.groepen, p.groepen[0]] })).toThrow();
    expect(() => controleerPortie({ ...p, groepen: [{ groep: 'X', ingrepen: [{ soort: 'editie', id: 1, velden: {} }] }] })).toThrow();
    expect(() => controleerPortie({ ...p, groepen: [{ groep: 'X', ingrepen: [{ soort: 'editie', id: 1, velden: { notes: { voor: 'a', na: 'a' } } }] }] })).toThrow();
    expect(() => portieSql({ ...p, portie: '1' }, { kopTekst: [], nakijken: '', herstelBestand: '' })).toThrow();
    expect(lit('a\r\nb')).toBe('$nt$a$nt$ || chr(13) || chr(10) || $nt$b$nt$');
    expect(lit(null)).toBe('null');
    expect(lit(false)).toBe('false');
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(bestandenD(s))) {
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
