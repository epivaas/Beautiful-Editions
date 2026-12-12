import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { parseCsv } from '../scripts/genereer-patroon-a.mjs';
import {
  CSV, STAND, bestanden, leesWijzigingen, pasWegToe, porties, portieSql, regeleindenAlsDatabase, sqlTekst,
} from '../scripts/genereer-notes-opruimen-2.mjs';

type Wijziging = { tabel: string; id: number; veld: string; oud: string; nieuw: string; oud_md5: string; titel: string };
type Veld = { tabel: string; id: number; veld: string; tekst: string };
const rijen = parseCsv(fs.readFileSync(CSV, 'utf8'));
const stand = (JSON.parse(fs.readFileSync(STAND, 'utf8')) as { velden: Veld[] }).velden;
const w = leesWijzigingen(rijen, stand) as Wijziging[];
const vind = (tabel: string, id: number, veld = 'notes') => w.find((x) => x.tabel === tabel && x.id === id && x.veld === veld);

describe('genereer-notes-opruimen-2', () => {
  it('schrijft regeleinden nooit letterlijk in een tekst', () => {
    expect(sqlTekst('a\r\nb')).toBe('$nt$a$nt$ || chr(13) || chr(10) || $nt$b$nt$');
    expect(sqlTekst('a\nb')).toBe('$nt$a$nt$ || chr(10) || $nt$b$nt$');
    expect(sqlTekst('')).toBe("''");
    expect(() => sqlTekst('x $nt$ y')).toThrow();
    for (const inhoud of Object.values(bestanden(rijen, stand) as Record<string, string>)) {
      expect(inhoud).not.toContain('\r');
    }
  });

  it('neemt de regeleinden van de database over (E1176 CRLF)', () => {
    expect(regeleindenAlsDatabase('a\nb', 'x\r\ny')).toBe('a\r\nb');
    expect(regeleindenAlsDatabase('a\nb', 'xy')).toBe('a\nb');
    expect(() => regeleindenAlsDatabase('a', 'x\r\ny\nz')).toThrow();
    const e1176 = vind('editions', 1176)!;
    expect(e1176.nieuw.split('\r\n').length - 1).toBe(e1176.oud.split('\r\n').length - 1);
    expect(e1176.nieuw.replace(/\r\n/g, '')).not.toContain('\n');
  });

  it('leest de besluiten van Eric', () => {
    expect(w).toHaveLength(34);
    expect(vind('editions', 383)!.nieuw.endsWith("each marked 'not seen'. Later impressions: blue slipcase (per LibraryThing wiki).")).toBe(true);
    const e874 = vind('editions', 874)!;
    expect(e874.nieuw.endsWith('[37] Henry VIII (1974, catalogue number 353).')).toBe(true);
    expect(e874.nieuw).not.toContain('Edition_title');
    expect(e874.nieuw.split('Full contents of the six slip cases')).toHaveLength(2);
    expect(vind('editions', 1104)!.nieuw).not.toContain('see subeditions');
    expect(vind('editions', 1122)!.nieuw).not.toContain('see subeditions');
    expect(vind('editions', 1668)!.nieuw).toContain('sequence. No individual editor is credited for this specific edition.');
    expect(vind('editions', 2726)!.nieuw).not.toContain('set TRUE');
    expect(vind('sub_editions', 8128, 'size_dimensions')!.nieuw).toBe('28.6 × 25.5 cm');
    expect(vind('sub_editions', 4361, 'impression_label')).toBeUndefined();
    expect(vind('editions', 1206)).toBeUndefined();
  });

  it('weigert een schrapping die niet precies één keer voorkomt', () => {
    expect(pasWegToe('a b a', ['b'])).toBe('a  a');
    expect(() => pasWegToe('a b a', ['a'])).toThrow();
    expect(pasWegToe('x old y', ['old → new'])).toBe('x new y');
  });

  it('porties van hoogstens 10, elk veld één keer', () => {
    expect(porties(w).map((p: Wijziging[]) => p.length)).toEqual([9, 9, 8, 8]);
    expect(() => portieSql([w[0], w[0]], { portie: '01', totaal: 1 })).toThrow();
    expect(() => portieSql(w, { portie: '01', totaal: 1 })).toThrow();
    const sql = portieSql(w.slice(0, 2), { portie: '01', totaal: 1 });
    expect(sql).toContain('md5(h.tekst) <> r.oud_md5');
    expect(sql).toContain("Portie 01 is al gedraaid");
    expect(sql).toMatch(/raise exception E'DROOGLOOP/);
    expect(sql).toContain('-- commit;');
  });

  it('de bestanden in docs/design zijn up-to-date', () => {
    for (const [naam, inhoud] of Object.entries(bestanden(rijen, stand) as Record<string, string>)) {
      expect(fs.readFileSync(`docs/design/${naam}`, 'utf8')).toBe(inhoud);
    }
  });
});
