import { describe, it, expect } from 'vitest';
import { filterPhotos, neighbours, photoFilters, photoSource, uniqueSources } from '../app/lib/photos';
import type { PhotoPlace, TitlePhoto } from '../app/lib/titlePage';

function p(id: number, place: PhotoPlace | null): TitlePhoto {
  return { id, src: `/p${id}.jpg`, alt: '', credit: null, place, source: null };
}
const ed = (editionId: number, label: string): PhotoPlace => ({ label, href: `/edition/${editionId}`, editionId, subEditionId: null });
const sub = (editionId: number, subEditionId: number, label: string): PhotoPlace => ({
  label,
  href: `/sub-editions/${subEditionId}`,
  editionId,
  subEditionId,
});

const photos = [
  p(1, sub(5, 51, 'Suntup 2018 · Lettered edition')),
  p(2, sub(5, 51, 'Suntup 2018 · Lettered edition')),
  p(3, sub(5, 52, 'Suntup 2018 · Numbered edition')),
  p(4, ed(2, 'Folio Society 1996')),
  p(5, ed(5, 'Suntup 2018')),
];

describe('photoFilters', () => {
  it('gives All, then each edition followed by its limited editions, with counts', () => {
    expect(photoFilters(photos).map((f) => `${f.label} ${f.count}`)).toEqual([
      'All 5',
      'Suntup 2018 4',
      'Suntup 2018 · Lettered edition 2',
      'Suntup 2018 · Numbered edition 1',
      'Folio Society 1996 1',
    ]);
  });

  it('gives no chips when all photos belong to one place', () => {
    expect(photoFilters([photos[3]])).toEqual([]);
  });
});

describe('filterPhotos', () => {
  it('filters on an edition (with its sub-editions) or on one sub-edition', () => {
    expect(filterPhotos(photos, { edition: 5 }).map((x) => x.id)).toEqual([1, 2, 3, 5]);
    expect(filterPhotos(photos, { sub: 51 }).map((x) => x.id)).toEqual([1, 2]);
    expect(filterPhotos(photos, {})).toHaveLength(5);
  });
});

describe('photoSource', () => {
  const url = 'https://www.librarything.com/work/123';

  it('Community Site: "review by {author}", the whole text is the link', () => {
    expect(photoSource({ source_type: 'Community Site', source: url, author: 'wcarter' })).toMatchObject({
      lead: null,
      label: 'review by wcarter',
      href: url,
      nofollow: false,
    });
  });

  it('shows the last part of a profile URL as the name, never the URL', () => {
    const lt = (author: string) => photoSource({ source_type: 'Community Site', source: url, author })?.label;
    expect(lt('https://www.librarything.com/profile/wcarter')).toBe('review by wcarter');
    expect(lt('https://thebookexaminer.wordpress.com/author/thebookexaminer/')).toBe('review by thebookexaminer');
    expect(lt('https://www.example.com/')).toBe('review by example.com');
  });

  it('uses the domain without www. when the author is empty', () => {
    expect(photoSource({ source_type: 'Community Site', source: url, author: '  ' })?.label).toBe('review by librarything.com');
  });

  it('Commercial: "possibly available at" with only the name as link, nofollow', () => {
    expect(photoSource({ source_type: 'Commercial', source: 'https://www.biblio.com/x', author: 'Biblio' })).toMatchObject({
      lead: 'possibly available at',
      label: 'Biblio',
      nofollow: true,
    });
  });

  it("Publisher's Site: \"photos from {publisher of the edition}\"", () => {
    expect(photoSource({ source_type: "Publisher's Site", source: 'https://suntup.press/a', author: 'x' }, 'Suntup Editions ')).toMatchObject({
      lead: 'photos from',
      label: 'Suntup Editions',
    });
  });

  it('Other: "photos on {domain}", whatever the author', () => {
    expect(photoSource({ source_type: 'Other', source: 'http://www.flickr.com/p/1', author: 'Jan' })?.label).toBe('photos on flickr.com');
  });

  it('gives nothing for Self Made, an unknown type or a source that is not an http(s) URL', () => {
    expect(photoSource({ source_type: 'Self Made', source: url, author: 'Eric' })).toBeNull();
    expect(photoSource({ source_type: 'Something', source: url })).toBeNull();
    expect(photoSource({ source_type: 'Community Site', source: 'LibraryThing', author: 'wcarter' })).toBeNull();
    expect(photoSource({ source_type: 'Community Site', source: 'ftp://example.com/a', author: 'wcarter' })).toBeNull();
    expect(photoSource({ source_type: 'Community Site', source: null, author: 'wcarter' })).toBeNull();
  });
});

describe('uniqueSources', () => {
  it('keeps each combination of type, author and source once, in photo order', () => {
    const a = photoSource({ source_type: 'Community Site', source: 'https://a.com/1', author: 'wcarter' });
    const b = photoSource({ source_type: 'Commercial', source: 'https://biblio.com/1', author: 'Biblio' });
    const a2 = photoSource({ source_type: 'Community Site', source: 'https://a.com/1', author: 'wcarter' });
    const sources = uniqueSources([{ source: b }, { source: null }, { source: a }, { source: a2 }]);
    expect(sources.map((s) => s.label)).toEqual(['Biblio', 'review by wcarter']);
  });

  it('shows two sources that read the same only once, with the first link', () => {
    const one = photoSource({ source_type: "Publisher's Site", source: 'https://curiousking.co.uk/a' }, 'Curious King');
    const two = photoSource({ source_type: "Publisher's Site", source: 'https://curiousking.co.uk/b' }, 'Curious King');
    expect(uniqueSources([{ source: one }, { source: two }]).map((s) => s.href)).toEqual(['https://curiousking.co.uk/a']);
  });

  it('keeps each review on a community site apart, even by the same author', () => {
    const review = (topic: string) =>
      photoSource({ source_type: 'Community Site', source: `https://www.librarything.com/topic/${topic}`, author: 'https://www.librarything.com/profile/wcarter' });
    const sources = uniqueSources([{ source: review('1') }, { source: review('2') }, { source: review('1') }]);
    expect(sources.map((s) => s.href)).toEqual(['https://www.librarything.com/topic/1', 'https://www.librarything.com/topic/2']);
    expect(sources.map((s) => s.label)).toEqual(['review by wcarter', 'review by wcarter']);
  });
});

describe('helpers', () => {
  it('wraps around at both ends', () => {
    expect(neighbours(0, 5)).toEqual({ previous: 4, next: 1 });
    expect(neighbours(4, 5)).toEqual({ previous: 3, next: 0 });
  });
});
