import type { Metadata } from "next";
import Link from "next/link";
import { notFound, permanentRedirect } from "next/navigation";
import { Suspense } from "react";
import { getEditionPage, getEditionRedirect } from "@/app/lib/editionPageQuery";
import {
  bandCounts,
  printingsSummary,
  containsTitles,
  contributorsByRole,
  toPrintingRows,
  toVariantCards,
  variantCardsHeading,
  worksOf,
} from "@/app/lib/editionPage";
import { collectPhotos, includesOf } from "@/app/lib/titlePage";
import { uniqueSources } from "@/app/lib/photos";
import YellowBand from "@/components/YellowBand";
import PhotoMosaic from "@/components/PhotoMosaic";
import PhotoLightbox from "@/components/PhotoLightbox";
import FactGrid from "@/components/FactGrid";
import LimitedEditionCard, { StandardEditionCard } from "@/components/LimitedEditionCard";
import PrintingsSection, { PRINTINGS_ID } from "@/components/PrintingsSection";
import TitleChips from "@/components/TitleChips";
import EditionCredits, { joinNames } from "@/components/EditionCredits";
import IncludesBar from "@/components/IncludesBar";
import NoteText from "@/components/NoteText";
import { TextLink } from "@/components/Button";

type PageProps = {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ from?: string }>;
};

// Longer edition titles get the smaller title size in the band
const LONG_TITLE = 40;

function parseId(value: string | undefined) {
  const id = Number(value);
  return Number.isInteger(id) && id > 0 ? id : null;
}

export async function generateMetadata({ params }: PageProps): Promise<Metadata> {
  const id = parseId((await params).id);
  const edition = id ? await getEditionPage(id) : null;
  if (!edition) return { title: "Edition not found · Shelfhound" };
  return { title: [edition.title, edition.publisher?.name.trim(), "Shelfhound"].filter(Boolean).join(" · ") };
}

export default async function EditionPage({ params, searchParams }: PageProps) {
  const id = parseId((await params).id);
  const edition = id ? await getEditionPage(id) : null;
  if (!edition) {
    // A merged edition row keeps its address: 308 to the edition it now belongs to
    const target = id ? await getEditionRedirect(id) : null;
    if (target) permanentRedirect(`/edition/${target}`);
    notFound();
  }

  const fromId = parseId((await searchParams).from);
  const works = worksOf(edition);
  const { current, titles } = containsTitles(works, fromId);
  const authors = [
    ...new Map(
      works.flatMap((w) => (w.work_authors ?? []).map((wa) => wa.author)).filter((a) => a !== null).map((a) => [a.id, a])
    ).values(),
  ];
  const role = contributorsByRole(edition.edition_contributors);
  const subs = edition.sub_editions ?? [];
  // The edition itself as the first card when it has a physical form of its own, then the limited editions
  const cards = toVariantCards(edition, subs);
  const standard = cards.find((c) => c.kind === "standard") ?? null;
  const limited = cards.filter((c) => c.kind === "limited");
  const printings = toPrintingRows(subs, edition.title);
  // All photos of the edition and its sub-editions, main photo first
  const photos = collectPhotos([{ ...edition, edition_contributors: null }]);
  // Photo sources of the edition's own photos and its printings (they have no page of their own);
  // limited editions show their sources on their own page
  const limitedIds = new Set(subs.filter((s) => s.is_limited_edition).map((s) => s.id));
  const sources = uniqueSources(photos.filter((p) => p.place?.subEditionId == null || !limitedIds.has(p.place.subEditionId)));
  const includes = includesOf(edition);
  const counts = bandCounts({
    titles: works.length,
    limited: limited.length,
    printings: printings.length,
    photos: photos.length,
    standard: standard !== null,
  });

  // Some names in the database end with a space
  const publisherName = edition.publisher?.name.trim() || null;
  const crumbLabel = [publisherName, edition.publication_year].filter(Boolean).join(", ");
  // Loose links in the facts grid: 44 px tap target on phones
  const FACT_LINK = "inline-flex min-h-11 items-center text-amber hover:underline sm:min-h-0";
  // With a standard card, the facts below describe the standard edition (DESIGN.md, Editiepagina)
  const standardTag = standard && (
    <span className="font-mono text-[13px] uppercase tracking-[0.08em] text-creme-gedempt">Standard edition</span>
  );

  return (
    <div className="flex flex-col gap-12">
      <div className="flex flex-col gap-6">
        <nav aria-label="Breadcrumb" className="flex flex-wrap items-center gap-2 text-sm text-creme-gedempt">
          <TextLink href="/titles" standalone>
            Titles
          </TextLink>
          {current && (
            <>
              <span aria-hidden="true">/</span>
              <TextLink href={`/titles/${current.id}`} standalone>
                {current.original_title}
              </TextLink>
            </>
          )}
          <span aria-hidden="true">/</span>
          <span aria-current="page" className="text-creme">
            {crumbLabel || edition.title}
          </span>
        </nav>

        <YellowBand
          title={edition.title}
          size={edition.title.length > LONG_TITLE ? "md" : "lg"}
          publisher={publisherName}
          // The Gloed block never disappears: without anything to count it stays as an empty block
          count={
            counts === null
              ? "empty"
              : {
              value: counts.value,
              label: counts.label,
              labelPosition: "below",
              note:
                counts.lines.length > 0 ? (
                  <>
                    {counts.lines.map((line, i) => (
                      <span key={line}>
                        {i > 0 && <br />}
                        {line}
                      </span>
                    ))}
                  </>
                ) : null,
            }
          }
        >
          {edition.publication_year && (
            <div className="text-xl font-medium leading-7 md:text-[22px] md:leading-[30px]">{edition.publication_year}</div>
          )}
          <EditionCredits authors={authors} translators={role("Translator")} illustrators={role("Illustrator")} />
          {titles.length > 1 && <TitleChips titles={titles} />}
        </YellowBand>
      </div>

      {photos.length > 0 && (
        <>
          <PhotoMosaic
            photos={photos}
            sources={sources}
            allHref={current ? `/titles/${current.id}/photos?edition=${edition.id}` : undefined}
          />
          <Suspense fallback={null}>
            <PhotoLightbox photos={photos} />
          </Suspense>
        </>
      )}

      <div className="flex flex-col gap-7">
        <IncludesBar items={includes} />

        <section aria-labelledby="publication" className="flex flex-col gap-3.5">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h2 id="publication" className="text-[26px] leading-8">
              Publication
            </h2>
            {standardTag}
          </div>
          <FactGrid
            items={[
              {
                label: "Publisher",
                value: edition.publisher && (
                  <Link href={`/publishers/${edition.publisher.id}`} className={FACT_LINK}>
                    {publisherName}
                  </Link>
                ),
              },
              { label: "Year", value: edition.publication_year, mono: true },
              {
                label: authors.length > 1 ? "Authors" : "Author",
                value:
                  authors.length > 0 &&
                  joinNames(
                    authors.map((a) => (
                      <Link key={a.id} href={`/author/${a.id}`} className={FACT_LINK}>
                        {a.name}
                      </Link>
                    ))
                  ),
              },
              { label: "Translator", value: joinNames(role("Translator")) },
              { label: "Illustrators", value: joinNames(role("Illustrator")) },
              { label: "Introduction", value: joinNames(role("Introduction")) },
              { label: "Editor", value: joinNames(role("Editor")) },
              { label: "Series", value: edition.series?.name },
              { label: "Catalogue no.", value: edition.catalogue_number, mono: true },
              { label: "ISBN", value: edition.isbn, mono: true },
              { label: "Language", value: edition.language },
              {
                label: "Publisher's page",
                value: edition.publisher_url && (
                  <a href={edition.publisher_url} target="_blank" rel="noopener noreferrer" className={FACT_LINK}>
                    Visit ↗
                  </a>
                ),
              },
            ]}
          />
        </section>

        <section aria-labelledby="physical" className="flex flex-col gap-3.5">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h2 id="physical" className="text-[26px] leading-8">
              Physical description
            </h2>
            {standardTag}
          </div>
          <FactGrid
            items={[
              { label: "Binding", value: edition.binding_type },
              { label: "Pages", value: edition.pages_description, mono: true },
              { label: "Format", value: edition.size_dimensions },
              { label: "Typeface", value: edition.typeface },
              { label: "Printer", value: edition.printer },
              { label: "Binder", value: edition.binder },
            ]}
          />
        </section>

        {(edition.notes || edition.details) && (
          <section aria-labelledby="note" className="flex max-w-[760px] flex-col gap-3.5">
            <h2 id="note" className="text-[26px] leading-8">
              Note
            </h2>
            <NoteText texts={[edition.notes, edition.details].filter((t): t is string => !!t)} />
          </section>
        )}
      </div>

      {cards.length > 0 && (
        <section aria-labelledby="limited" className="flex flex-col gap-4">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h2 id="limited" className="text-[26px] leading-8">
              {variantCardsHeading(cards)}
            </h2>
            <span className="font-mono text-[13px] text-creme-gedempt">
              {limited.length} {limited.length === 1 ? "limited edition" : "limited editions"}
            </span>
          </div>
          <div className="grid grid-cols-[repeat(auto-fill,minmax(260px,1fr))] gap-4">
            {cards.map((card) =>
              card.kind === "standard" ? (
                <StandardEditionCard key="standard" {...card} printingsTarget={PRINTINGS_ID} />
              ) : (
                <LimitedEditionCard key={card.id} {...card} />
              )
            )}
          </div>
        </section>
      )}

      {/* With a standard card the printings are a side matter: a closed bar (DESIGN.md, Editiepagina: Printings) */}
      <PrintingsSection rows={printings} summary={printingsSummary(printings)} secondary={standard !== null} />
    </div>
  );
}
