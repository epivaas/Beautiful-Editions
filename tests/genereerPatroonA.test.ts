import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import { correctieSql, leesVoorstel, parseCsv, verdeelPorties } from '../scripts/genereer-patroon-a.mjs';

type Groep = { groep: string; container: { edition_id: number; proef: string }; subs: { sub_edition_id: number; state: string; name: string; zekerheid: string }[] };
type Voorstel = {
  groepen: Groep[];
  afgewezen: { groep: string; fouten: string[] }[];
  fotoDoel: { edition_id: number; sub_edition_id: number }[];
  uitzondering: number[];
  akkoord: number[];
};

const rijen = parseCsv(fs.readFileSync('docs/design/datacorrectie-edities-voorstel.csv', 'utf8'));
const v = leesVoorstel(rijen, 'The Folio Society', [], 'A') as Voorstel;
const groep = (eid: number) => v.groepen.find((g) => g.container.edition_id === eid)!;

describe('genereer-patroon-a: Folio, ronde A', () => {
  it('leest alleen de rijen van ronde A: 56 groepen, zonder patroon B en zonder de Lettered-groepen', () => {
    expect(v.afgewezen).toEqual([]);
    expect(v.groepen).toHaveLength(56);
    expect(v.groepen.every((g) => g.groep.startsWith('FA-'))).toBe(true);
    expect(v.groepen.some((g) => [4010, 4108, 3326].includes(g.container.edition_id))).toBe(false);
    expect(v.groepen.some((g) => [3010, 3048].includes(g.container.edition_id))).toBe(false);
  });

  it('zonder ronde zou het de patroon B-rijen meenemen en weigeren', () => {
    const alles = leesVoorstel(rijen, 'The Folio Society') as Voorstel;
    expect(alles.afgewezen.length).toBeGreaterThan(0);
  });

  it('neemt het fotodoel uit de kolom fotodoel', () => {
    expect(v.fotoDoel).toEqual(
      expect.arrayContaining([
        { edition_id: 3552, sub_edition_id: 7465 },
        { edition_id: 4145, sub_edition_id: 8036 },
      ])
    );
    expect(v.fotoDoel).toHaveLength(5);
  });

  it('een lege oplage op de editie is geen probleem; subedities zonder oplage dan wel als uitzondering', () => {
    const { klaar, wacht } = verdeelPorties(v, 10) as { klaar: Groep[]; wacht: unknown[] };
    expect(wacht).toEqual([]);
    expect(klaar).toHaveLength(56);
    expect(v.uitzondering).not.toEqual(expect.arrayContaining([3010]));
  });

  it('E2939 (Luttrell Psalter): 1480 tegen 1500 is goedgekeurd zonder notes', () => {
    expect(v.akkoord).toEqual([2939]);
    expect(v.uitzondering).toContain(2939);
  });

  it('stelt een soort voor voor de subedities zonder soort; Eric keurde de gokken goed', () => {
    const gok = v.groepen.flatMap((g) => g.subs).filter((s) => s.zekerheid === 'gok').map((s) => s.sub_edition_id);
    expect(gok).toEqual([]);
    expect(groep(3653).subs.find((s) => s.sub_edition_id === 7570)).toMatchObject({ state: 'Roman Numeral' });
  });

  it('porties: eerst de proef FA-008 (E3552, met foto\'s), dan per 10', () => {
    const { porties } = verdeelPorties(v, 10) as { porties: { groepen: Groep[]; proef: boolean }[] };
    expect(porties.map((p) => p.groepen.length)).toEqual([1, 10, 10, 10, 10, 10, 5]);
    expect(porties[0]).toMatchObject({ proef: true, groepen: [{ groep: 'FA-008' }] });
  });

  it('de SQL kent de goedkeuring en slaat de notes-eis dan over', () => {
    const sql: string = correctieSql(v, { uitgever: 'The Folio Society', prefix: 'fa', bestand: 'x', edities: [2939], csvNaam: 'x.csv' });
    expect(sql).toContain('create temp table fa_oplage_akkoord');
    expect(sql).toMatch(/insert into fa_oplage_akkoord \(edition_id\) values\n {2}\(2939\)/);
    expect(sql).toContain('r.limited_edition_count is not null and r.limited_edition_count is distinct from som');
  });
});
