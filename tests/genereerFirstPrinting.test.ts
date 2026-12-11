import { describe, expect, it } from 'vitest';
import { EDITIES, EDITIES_02, GEKOPIEERD, firstPrintingSql, herstelSql, label, leesEdities, nummerC1 } from '../scripts/genereer-first-printing.mjs';

describe('genereer-first-printing: nummer en label', () => {
  it('maakt C.1 van C en van C.0, en weigert iets anders', () => {
    expect(nummerC1('2458.0')).toBe('2458.1');
    expect(nummerC1('2086')).toBe('2086.1');
    expect(nummerC1(' 2503 ')).toBe('2503.1');
    expect(() => nummerC1('2476.1')).toThrow();
    expect(() => nummerC1('')).toThrow();
  });

  it('zet het jaar van de editie in het label', () => {
    expect(label(2017)).toBe('First printing: 2017');
    expect(() => label(null as unknown as number)).toThrow();
  });

  it('kent de 8 edities, elk met een eigen nieuw nummer', () => {
    expect(EDITIES.map((e: { edition_id: number }) => e.edition_id)).toEqual([3717, 4092, 4138, 4140, 4164, 4192, 4195, 4218]);
    expect(new Set(EDITIES.map((e: { cat: string }) => nummerC1(e.cat))).size).toBe(8);
  });
});

describe('genereer-first-printing: de SQL', () => {
  const sql: string = firstPrintingSql();

  it('staat standaard op droogloop, met de commit in commentaar', () => {
    expect(sql).toMatch(/\nrollback;\n/);
    expect(sql).toMatch(/\n-- commit;\n/);
    expect(sql).toContain("raise exception E'CONTROLE MISLUKT");
  });

  it('maakt per editie één printing met label, nummer C.1 en de fysieke velden van de editie', () => {
    expect(sql).toContain("(4092, '2458.0', 2024, '2458.1', 'First printing: 2024')");
    expect(sql).toContain("(3717, '2086', 2017, '2086.1', 'First printing: 2017')");
    expect(sql).toContain(`impression_label, sequence_number, catalogue_number, ${GEKOPIEERD.join(', ')})`);
    expect(sql).not.toMatch(/insert into public\.sub_editions[^;]*publication_year/);
  });

  it('controleert vooraf: al verwerkt, limited subs, geen printing, nummer nergens dubbel', () => {
    expect(sql).toContain('al in het logboek');
    expect(sql).toContain('heeft geen limited subeditie');
    expect(sql).toContain('heeft al een niet-limited subeditie');
    expect(sql).toMatch(/catalogusnummer % bestaat al/);
  });

  it('weigert een lijst met een dubbele editie of een dubbel nummer', () => {
    expect(() => firstPrintingSql([EDITIES[0], EDITIES[0]])).toThrow();
    expect(() => firstPrintingSql([{ edition_id: 1, cat: '5', jaar: 2000 }, { edition_id: 2, cat: '5.0', jaar: 2000 }])).toThrow();
  });

  it('herstelt alleen wat in het logboek staat, en stopt bij foto\'s', () => {
    const h: string = herstelSql();
    expect(h).toContain('from public.datacorrectie_fs_first_printing');
    expect(h).toContain("heeft intussen foto''s");
    expect(h).toMatch(/\nrollback;\n/);
  });
});

describe('genereer-first-printing: tweede run (E4175)', () => {
  it('leest id:catalogusnummer:jaar en weigert iets anders', () => {
    expect(leesEdities('4175:2541:2025')).toEqual(EDITIES_02);
    expect(() => leesEdities('4175:2541')).toThrow();
    expect(() => leesEdities('x:2541:2025')).toThrow();
  });

  it('maakt 2541.1 voor E4175 en noemt wat vooraf nodig is', () => {
    const sql: string = firstPrintingSql(EDITIES_02, { vooraf: 'FS-020 gecommit.' });
    expect(sql).toContain("(4175, '2541', 2025, '2541.1', 'First printing: 2025')");
    expect(sql).toContain('--   Vooraf nodig: FS-020 gecommit.');
    expect(sql).not.toContain('(4092)');
  });
});
