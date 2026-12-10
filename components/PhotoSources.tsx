import Link from "next/link";
import type { PhotoSource } from "@/app/lib/photos";

const MAX_SOURCES = 3;
const LINK = "font-semibold text-amber underline underline-offset-[3px] hover:text-creme";

/**
 * One source as a link (DESIGN.md: Fotobron): "review by wcarter ↗", or "possibly available at Biblio ↗" with
 * only the name as the link. Opens in a new tab; shops get nofollow. The URL itself is not shown.
 */
export function PhotoSourceLink({ source }: { source: PhotoSource }) {
  const link = (
    <a href={source.href} target="_blank" rel={source.nofollow ? "noopener nofollow" : "noopener"} className={LINK}>
      {source.label} <span aria-hidden="true">↗</span>
    </a>
  );
  if (!source.lead) return link;
  return (
    <span className="text-creme-gedempt">
      {source.lead} {link}
    </span>
  );
}

/**
 * The line under the photos (boards Titel- en editiepagina, Variantpagina): the label "Photos", then each
 * source once, at most three and "+N more" to the Photographs page. Stacked on phones, 44 px per source.
 */
export default function PhotoSources({ sources, allHref }: { sources: PhotoSource[]; allHref?: string }) {
  if (sources.length === 0) return null;
  const shown = sources.slice(0, MAX_SOURCES);
  const more = sources.length - shown.length;

  return (
    <div className="flex flex-col gap-x-7 gap-y-1 text-sm leading-[22px] sm:flex-row sm:flex-wrap sm:items-baseline">
      <span className="text-[11px] font-semibold uppercase tracking-[0.09em] text-creme-gedempt">Photos</span>
      {shown.map((source) => (
        <span key={source.key} className="flex min-h-11 items-center sm:inline sm:min-h-0">
          <PhotoSourceLink source={source} />
        </span>
      ))}
      {more > 0 &&
        (allHref ? (
          <Link href={allHref} className={`flex min-h-11 items-center sm:inline sm:min-h-0 ${LINK}`}>
            +{more} more
          </Link>
        ) : (
          <span className="flex min-h-11 items-center text-creme-gedempt sm:inline sm:min-h-0">+{more} more</span>
        ))}
    </div>
  );
}
