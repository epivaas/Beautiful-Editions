import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { STAND, bestandenB3, portiesB3 } from '../scripts/genereer-folio-b3.mjs';
import { controleerPortie } from '../scripts/folio-ingrepen.mjs';

type W = { voor: unknown; na: unknown };
type Ingreep = {
  soort: string; id?: number; sleutel?: string; velden?: Record<string, unknown>; verwacht?: Record<string, unknown>;
  ids?: number[]; van?: number; naar?: number; vanSub?: boolean; zonderWoord?: string; oudNummer?: string; reden?: string;
  werken?: number[]; bijdragers?: { contributor_id: number; role: string }[]; edition_id?: number; contributor_id?: number; role?: string;
};
type Groep = { groep: string; ingrepen: Ingreep[] };
type Portie = { ronde: string; portie: string; groepen: Groep[]; limitedStates: Record<number, string> };

const s = JSON.parse(fs.readFileSync(STAND, 'utf8'));
const delen = portiesB3(s) as unknown as Portie[];
const groep = (g: string) => delen.flatMap((p) => p.groepen).find((x) => x.groep === g)!;
const ingreep = (g: string, soort: string, id?: number) => groep(g).ingrepen.find((i) => i.soort === soort && (id === undefined || i.id === id))!;
const na = (i: Ingreep) => Object.fromEntries(Object.entries(i.velden as Record<string, W>).map(([k, w]) => [k, w.na]));

describe('genereer-folio-b3 (patroon B ronde 3)', () => {
  it('twee porties: E2889 en FS-004, dan FS-003 en E3085', () => {
    expect(delen.map((p) => p.groepen.map((g) => g.groep))).toEqual([['E2889', 'FS-004'], ['FS-003', 'E3085']]);
  });

  it('E2889: S5593 wordt de Limited Edition 1250 met de velden en foto\'s van E2889', () => {
    expect(na(ingreep('E2889', 'sub', 5593))).toMatchObject({
      is_limited_edition: true, limited_state_id: 8, name: 'Limited Edition', limited_edition_count: 1250,
      impression_label: 'Limited to 1250 copies', publication_year: 2005, clamshell: true, binding_type: 'Full morocco',
      printer: 'Memminger MedienCentrum', binder: 'Real Lachenmaier',
    });
    expect(ingreep('E2889', 'fotos')).toMatchObject({ van: 2889, naar: 5593, hoofd: 1, hoofdNaar: 0 });
    expect(ingreep('E2889', 'fotos').ids).toHaveLength(26);
    expect(ingreep('E2889', 'wegEditie')).toMatchObject({ id: 2889, naar: 2506, oudNummer: '1259.0', werken: [1] });
  });

  it('FS-004: E3179 container, S7052 krijgt de gegevens en foto\'s van E3763', () => {
    expect(na(ingreep('FS-004', 'editie', 3179))).toEqual({ is_limited_edition: false, limited_edition_count: null });
    expect(na(ingreep('FS-004', 'sub', 7051)).name).toBe('Numbered Edition');
    expect(na(ingreep('FS-004', 'sub', 7052))).toMatchObject({ publication_year: 2017, printer: 'C & C Offset', publisher_url: 'https://www.foliosociety.com/usa/moby-dick' });
    expect(ingreep('FS-004', 'fotos').ids).toHaveLength(14);
    expect(ingreep('FS-004', 'wegEditie')).toMatchObject({ id: 3763, naar: 3179, oudNummer: '2132', bijdragers: [{ contributor_id: 1617, role: 'Illustrator' }] });
  });

  it('FS-003: Numbered S7242, Lettered S7319 zonder fysieke velden, The Jubilee Bible, Norton erbij', () => {
    expect(na(ingreep('FS-003', 'sub', 7242))).toMatchObject({
      edition_id: 3326, limited_state_id: 2, name: 'Numbered Edition', limited_edition_count: 1000,
      size_dimensions: '280 × 192 × 63–68 mm.', binding_type: 'Full leather', slipcase: true,
    });
    expect(na(ingreep('FS-003', 'sub', 7319))).toEqual({
      name: 'Lettered Edition', limited_edition_count: 20, impression_label: '20 lettered copies, not for sale',
      slipcase: false, size_dimensions: null, binding_type: null, typeface: null,
    });
    expect(ingreep('FS-003', 'fotos')).toMatchObject({ van: 7319, naar: 7242, vanSub: true, zonderWoord: 'lettered' });
    expect(na(ingreep('FS-003', 'sub', 7320))).toMatchObject({ limited_state_id: 10, name: 'The Jubilee Bible', publication_year: 2012, binder: 'Shepherds Sangorski & Sutcliffe' });
    expect(ingreep('FS-003', 'bijdrager')).toMatchObject({ edition_id: 3326, contributor_id: 1543, role: 'Editor' });
    expect(ingreep('FS-003', 'wegEditie')).toMatchObject({ id: 3423, naar: 3326, oudNummer: '1793' });
  });

  it('E3085: Numbered met de notes van E3085, Lettered 1459.2, First printing 2077.1, reeks 63', () => {
    const e3085 = s.editions.find((e: { id: number }) => e.id === 3085);
    expect(na(ingreep('E3085', 'editie', 3708))).toEqual({ series_id: 63 });
    expect(na(ingreep('E3085', 'sub', 6899))).toMatchObject({
      edition_id: 3708, limited_state_id: 2, impression_label: 'Limited to 3750 numbered copies', publication_year: 2008, notes: e3085.notes,
    });
    expect(groep('E3085').ingrepen.filter((i) => i.soort === 'weg').map((i) => i.id)).toEqual([6900, 7566]);
    const nieuw = groep('E3085').ingrepen.filter((i) => i.soort === 'nieuweSub').map((i) => i.velden);
    expect(nieuw).toEqual([
      expect.objectContaining({ catalogue_number: '1459.2', limited_state_id: 1, limited_edition_count: 25, publication_year: 2008 }),
      expect.objectContaining({ catalogue_number: '2077.1', impression_label: 'First printing: 2016', is_limited_edition: false, sequence_number: 1, binding_type: 'Full buckram' }),
    ]);
    expect(ingreep('E3085', 'wegEditie')).toMatchObject({ id: 3085, naar: 3708, oudNummer: '1459.0', werken: [2285] });
  });

  it('het script controleert vooraf en achteraf, en heft de edities als laatste op', () => {
    const een = bestandenB3(s)['datacorrectie-folio-b3-01.sql'];
    expect(een).toContain('tabel edition_redirects bestaat niet');
    expect(een).toContain('verwijst naar een editie die weggaat');
    expect(een).toContain('E2889 heeft een foto die deze portie niet verhuist');
    expect(een.indexOf('delete from public.editions where id = 2889;')).toBeGreaterThan(een.indexOf('update public.photos ph'));
    expect(een).toMatch(/raise exception E'DROOGLOOP/);
    const twee = bestandenB3(s)['datacorrectie-folio-b3-02.sql'];
    expect(twee).toContain('bron of bijschrift noemt "lettered"');
    expect(twee).toContain('bijdrager 1543 staat al op E3326');
    expect(twee).toContain('nummer 2077.1 is al in gebruik');
    const herstel = bestandenB3(s)['datacorrectie-folio-b3-02-herstel.sql'];
    expect(herstel.indexOf('insert into public.editions overriding system value')).toBeLessThan(herstel.indexOf('update public.photos ph'));
    for (const inhoud of Object.values(bestandenB3(s))) expect(inhoud).not.toContain('\r');
  });

  it('weigert een onvolledige opheffing of bijdrager', () => {
    const p = delen[0];
    const weg = ingreep('E2889', 'wegEditie');
    expect(() => controleerPortie({ ...p, groepen: [{ groep: 'X', ingrepen: [{ ...weg, naar: weg.id }] }] })).toThrow();
    expect(() => controleerPortie({ ...p, groepen: [{ groep: 'X', ingrepen: [{ ...weg, oudNummer: '' }] }] })).toThrow();
    expect(() => controleerPortie({ ...p, groepen: [{ groep: 'X', ingrepen: [{ soort: 'bijdrager', edition_id: 1, contributor_id: 2 }] }] })).toThrow();
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(bestandenB3(s))) {
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
