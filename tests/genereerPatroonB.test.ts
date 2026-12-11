import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { parseCsv } from '../scripts/genereer-patroon-a.mjs';
import { correctieSqlB, herstelSqlB, leesVoorstelB, notesDoel, verdeelPortiesB } from '../scripts/genereer-patroon-b.mjs';

type Groep = {
  groep: string;
  proef: boolean;
  c: { edition_id: number };
  l: { edition_id: number };
  subs: { sub_edition_id: number; state: string }[];
  fotos: { photo_id: number; doel: number }[];
  bijdragers: { contributor_id: number; role: string }[];
  taal: string | null;
  notesDoel: number;
};

const rijen = parseCsv(fs.readFileSync('docs/design/datacorrectie-edities-voorstel.csv', 'utf8'));
const v = leesVoorstelB(rijen) as { groepen: Groep[]; afgewezen: Groep[] };
const groep = (id: string) => v.groepen.find((g) => g.groep === id)!;

describe('genereer-patroon-b: het voorstel uit het csv', () => {
  it('leest de 14 groepen van de eerste Folio-ronde, zonder afgewezen groepen', () => {
    expect(v.afgewezen).toEqual([]);
    expect(v.groepen.map((g) => g.groep)).toEqual([
      'FS-001', 'FS-002', 'FS-005', 'FS-007', 'FS-008', 'FS-009', 'FS-010',
      'FS-011', 'FS-012', 'FS-013', 'FS-014', 'FS-016', 'FS-017', 'FS-018',
    ]);
  });

  it('kent container, limited editierij en de bijzonderheden per groep', () => {
    expect([groep('FS-013').c.edition_id, groep('FS-013').l.edition_id]).toEqual([4148, 4110]);
    expect(groep('FS-001').taal).toBe('English');
    expect(groep('FS-018').bijdragers).toEqual([{ contributor_id: 394, naam: 'Beagle, Peter S.', role: 'Introduction' }]);
    expect(groep('FS-009').fotos).toHaveLength(7);
    expect(new Set(groep('FS-009').fotos.map((f) => f.doel))).toEqual(new Set([7952]));
    expect(new Set(groep('FS-010').fotos.map((f) => f.doel))).toEqual(new Set([7958]));
  });

  it('geeft de notes van L aan de Numbered, zonder Numbered aan de Artist', () => {
    expect(groep('FS-013').notesDoel).toBe(7998);
    expect(groep('FS-007').notesDoel).toBe(7760);
    expect(groep('FS-008').notesDoel).toBe(7914);
    expect(notesDoel([{ sub_edition_id: 9, state: 'Lettered' }, { sub_edition_id: 3, state: 'Deluxe' }])).toBe(3);
  });

  it('verdeelt in porties: eerst de proef FS-013, dan 10 en 3', () => {
    const porties = verdeelPortiesB(v.groepen) as { groepen: Groep[]; proef: boolean }[];
    expect(porties.map((p) => p.groepen.map((g) => g.groep).length)).toEqual([1, 10, 3]);
    expect(porties[0]).toMatchObject({ proef: true, groepen: [{ groep: 'FS-013' }] });
    expect(porties.flatMap((p) => p.groepen).length).toBe(14);
    expect(() => verdeelPortiesB(v.groepen, 11)).toThrow();
  });

  it('weigert een regel in "wijzigt" die patroon B niet kent', () => {
    const fout = rijen.map((r: Record<string, string>) =>
      r.groep_id === 'FS-002' && r.voorgestelde_rol === 'container' ? { ...r, wijzigt: 'binding_type: leeg → Cloth' } : r
    );
    const w = leesVoorstelB(fout) as { afgewezen: (Groep & { fouten: string[] })[] };
    expect(w.afgewezen.map((g) => g.groep)).toEqual(['FS-002']);
    expect(w.afgewezen[0].fouten[0]).toMatch(/onbekende regel/);
  });
});

describe('genereer-patroon-b: de SQL', () => {
  const sql: string = correctieSqlB([groep('FS-013')], { csvNaam: 'x.csv', portie: { nr: 1, totaal: 3, proef: true } });

  it('staat standaard op droogloop, met de commit in commentaar', () => {
    expect(sql).toMatch(/\nrollback;\n/);
    expect(sql).toMatch(/\n-- commit;\n/);
    expect(sql).toContain("raise exception E'CONTROLE MISLUKT");
  });

  it('heeft alleen de groepen van de portie in blok 1 en 2', () => {
    expect(sql).toContain("('FS-013')");
    expect(sql).not.toContain("'FS-001'");
  });

  it('gebruikt geen "or" op photos en geen lijst met ids', () => {
    expect(sql).not.toMatch(/edition_id = [^\n]* or [^\n]*sub_edition_id/);
    expect(sql).not.toMatch(/edition_id in \(\d/);
  });

  it('herstelt met hetzelfde id', () => {
    expect(herstelSqlB(v.groepen)).toContain('insert into public.editions overriding system value');
  });
});

describe('genereer-patroon-b: ronde 2', () => {
  const v2 = leesVoorstelB(rijen, '2') as { groepen: Groep[]; afgewezen: Groep[] };

  it('leest FS-019 (Gormenghast) en FS-020 (Nineteen Eighty-Four)', () => {
    expect(v2.afgewezen).toEqual([]);
    expect(v2.groepen.map((g) => [g.groep, g.c.edition_id, g.l.edition_id])).toEqual([
      ['FS-019', 4089, 4010],
      ['FS-020', 4175, 4108],
    ]);
    expect(v2.groepen[0].fotos).toHaveLength(14);
    expect(new Set(v2.groepen[0].fotos.map((f) => f.doel))).toEqual(new Set([7906]));
  });

  it('verwijst in de SQL naar de eigen bestanden van ronde 2', () => {
    const sql: string = correctieSqlB(v2.groepen, { csvNaam: 'x.csv', bestand: 'folio-ronde2', portie: { nr: 1, totaal: 1, proef: false } });
    expect(sql).toContain('datacorrectie-folio-ronde2-herstel.sql');
    expect(herstelSqlB(v2.groepen, { bestand: 'folio-ronde2' })).toContain('datacorrectie-folio-ronde2-NN.sql');
  });
});
