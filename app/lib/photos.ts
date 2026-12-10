// Pure helpers for photographs: the filter on the Photographs page and the lightbox.
// No Supabase import, so they can be unit tested.
import type { TitlePhoto } from "./titlePage";

/**
 * Where a photo comes from, as a link (DESIGN.md: Fotobron). `lead` is muted text before the link
 * ("possibly available at"), `label` the link text. `key` makes the same source appear only once.
 */
export type PhotoSource = {
  key: string;
  /** Each review on a community site is its own source; other kinds merge when they read the same. */
  kind: "community" | "commercial" | "publisher" | "other";
  lead: string | null;
  label: string;
  href: string;
  nofollow: boolean;
};

type SourceFields = { source_type?: string | null; source?: string | null; author?: string | null };

/** The source as a URL, only when it is a full http(s) address. */
function sourceUrl(value: string | null | undefined): URL | null {
  if (!value) return null;
  try {
    const url = new URL(value.trim());
    return url.protocol === "http:" || url.protocol === "https:" ? url : null;
  } catch {
    return null;
  }
}

/** "librarything.com" from "https://www.librarything.com/...". */
function domainOf(url: URL) {
  return url.hostname.replace(/^www\./i, "");
}

/**
 * The name to show for an author. Most community authors are stored as a profile URL
 * ("https://www.librarything.com/profile/wcarter"): then the last part of the path ("wcarter"),
 * or the domain when the path is empty. The URL itself is never shown.
 */
function authorName(author: string | null | undefined): string | null {
  const value = author?.trim();
  if (!value) return null;
  const url = sourceUrl(value);
  if (!url) return value;
  const last = url.pathname.split("/").filter(Boolean).pop();
  if (!last) return domainOf(url);
  try {
    return decodeURIComponent(last);
  } catch {
    return last;
  }
}

/**
 * The source line of one photo, or null: Self Made, an unknown type or a source that is not a URL give
 * nothing. Without an author the name is the domain of the source.
 */
export function photoSource(row: SourceFields, publisherName?: string | null): PhotoSource | null {
  const url = sourceUrl(row.source);
  if (!url) return null;
  const type = row.source_type?.trim();
  const domain = domainOf(url);
  const name = authorName(row.author) || domain;
  const key = [type, row.author?.trim() ?? "", row.source?.trim()].join("|");
  const base = { key, href: url.href, nofollow: false };

  switch (type) {
    case "Community Site":
      return { ...base, kind: "community", lead: null, label: `review by ${name}` };
    case "Commercial":
      return { ...base, kind: "commercial", lead: "possibly available at", label: name, nofollow: true };
    case "Publisher's Site":
      return { ...base, kind: "publisher", lead: "photos from", label: publisherName?.trim() || name };
    case "Other":
      return { ...base, kind: "other", lead: null, label: `photos on ${domain}` };
    default:
      return null;
  }
}

/**
 * Each source once, in the order of the photos (main photo first). Shops, publisher's sites and other
 * sites that read the same ("photos from Curious King" with two different pages) are shown once, with
 * the first link. Reviews on a community site stay apart, even by the same author: each is its own source.
 */
export function uniqueSources(photos: { source: PhotoSource | null }[]): PhotoSource[] {
  const seen = new Set<string>();
  const out: PhotoSource[] = [];
  for (const { source } of photos) {
    if (!source || seen.has(source.key)) continue;
    const text = source.kind === "community" ? null : `${source.kind}|${source.lead ?? ""}|${source.label}`;
    if (text && seen.has(text)) continue;
    seen.add(source.key);
    if (text) seen.add(text);
    out.push(source);
  }
  return out;
}

export type PhotoFilter = { key: string; label: string; count: number; param: { edition?: number; sub?: number } };

/**
 * Chips for the Photographs page (board Fotos): "All", then one per edition with photos and one per
 * sub-edition with its own photos, in the order the photos come in.
 */
export function photoFilters(photos: TitlePhoto[]): PhotoFilter[] {
  const editions = new Map<number, PhotoFilter>();
  const subs = new Map<number, PhotoFilter>();
  for (const p of photos) {
    const place = p.place;
    if (!place || place.editionId === null) continue;
    const edition = editions.get(place.editionId) ?? {
      key: `e${place.editionId}`,
      label: place.subEditionId === null ? place.label : place.label.split(" · ")[0],
      count: 0,
      param: { edition: place.editionId },
    };
    edition.count += 1;
    editions.set(place.editionId, edition);
    if (place.subEditionId !== null) {
      const sub = subs.get(place.subEditionId) ?? { key: `s${place.subEditionId}`, label: place.label, count: 0, param: { sub: place.subEditionId } };
      sub.count += 1;
      subs.set(place.subEditionId, sub);
    }
  }
  // Each edition followed by its sub-editions
  const out: PhotoFilter[] = [{ key: "all", label: "All", count: photos.length, param: {} }];
  for (const e of editions.values()) {
    out.push(e);
    for (const s of subs.values()) if (photos.some((p) => p.place?.subEditionId === s.param.sub && p.place?.editionId === e.param.edition)) out.push(s);
  }
  // Only worth filtering when there is more than one place
  return out.length > 2 ? out : [];
}

/** Photos of one edition (with its sub-editions) or one sub-edition; all without a filter. */
export function filterPhotos(photos: TitlePhoto[], filter: { edition?: number | null; sub?: number | null }) {
  if (filter.sub) return photos.filter((p) => p.place?.subEditionId === filter.sub);
  if (filter.edition) return photos.filter((p) => p.place?.editionId === filter.edition);
  return photos;
}

/** Previous and next index, wrapping around. */
export function neighbours(index: number, count: number) {
  return { previous: (index - 1 + count) % count, next: (index + 1) % count };
}
