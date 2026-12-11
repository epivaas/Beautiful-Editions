import type { ReactNode } from "react";
import PhotoTile from "./PhotoTile";
import { Button } from "./Button";
import OpenPrintingsLink from "./OpenPrintingsLink";
import { IncludesChip, VariantLabel } from "./Chip";

type Photo = { id: number; src: string; alt: string; credit: string | null };

type LimitedEditionCardProps = {
  name: string;
  /** "Edition of 26", or the count note when the print run is unknown; hidden without both. */
  copies?: string | null;
  /** `copies` is a count note: it may wrap and drop under the name. */
  copiesIsNote?: boolean;
  description?: string | null;
  /** The limited edition's own year, only when it differs from the edition's; hidden when empty. */
  year?: number | null;
  photos?: Photo[];
  href: string;
};

/** A limited edition (Lettered, Numbered, Artist...) on the edition page. Each has its own page. */
export default function LimitedEditionCard({
  name,
  copies,
  copiesIsNote = false,
  description,
  year,
  photos = [],
  href,
}: LimitedEditionCardProps) {
  return (
    <CardShell
      name={name}
      label={copies && <VariantLabel wrap={copiesIsNote}>{copies}</VariantLabel>}
      labelWraps={copiesIsNote}
      photo={photos[0]}
      footer={photos.length > 0 ? `${photos.length} ${photos.length === 1 ? "photo" : "photos"}` : ""}
      action={<Button href={href}>Open page →</Button>}
    >
      {year && <span className="font-mono text-[13px] text-creme-gedempt">{year}</span>}
      {description && <p className="m-0 line-clamp-4 text-sm leading-[21px] text-creme-gedempt">{description}</p>}
    </CardShell>
  );
}

type StandardEditionCardProps = {
  /** Binding and includes of the edition itself, one chip each. */
  chips?: string[];
  photos?: Photo[];
  printings?: number;
  /** Id of the printings block on the same page; the button opens it and scrolls to it. */
  printingsTarget?: string;
};

/**
 * The standard edition next to the limited editions (DESIGN.md, Editiepagina: Standard edition): the edition
 * itself with its printings. Same size and build as a limited edition card, a neutral "Not limited" label instead
 * of a print run, and no page of its own: the button opens the printings block and scrolls to it.
 */
export function StandardEditionCard({ chips = [], photos = [], printings = 0, printingsTarget = "printings" }: StandardEditionCardProps) {
  return (
    <CardShell
      name="Standard edition"
      label={<VariantLabel tone="neutral" wrap={false}>Not limited</VariantLabel>}
      photo={photos[0]}
      footer={printings > 0 ? `${printings} ${printings === 1 ? "printing" : "printings"}` : ""}
      action={
        printings > 0 ? <OpenPrintingsLink target={printingsTarget} /> : null
      }
    >
      {chips.length > 0 && (
        <div className="flex flex-wrap gap-1.5">
          {chips.map((chip) => (
            <IncludesChip key={chip} size="sm">
              {chip}
            </IncludesChip>
          ))}
        </div>
      )}
    </CardShell>
  );
}

function CardShell({
  name,
  label,
  labelWraps = false,
  photo,
  footer,
  action,
  children,
}: {
  name: string;
  label: ReactNode;
  labelWraps?: boolean;
  photo: Photo | undefined;
  footer: string;
  action: ReactNode;
  children?: ReactNode;
}) {
  return (
    <article className="flex flex-col overflow-hidden rounded-card border border-lijn bg-oppervlak">
      <PhotoTile src={photo?.src} alt={photo?.alt ?? name} credit={photo?.credit} className="h-[190px]" />
      <div className="flex flex-1 flex-col gap-2.5 px-[18px] pb-[18px] pt-4">
        {/* The label stays right of the name (the name breaks if needed); a count note drops under the
            name when both do not fit, left-aligned (DESIGN.md §7, Onbekende oplage) */}
        <div className={`flex items-baseline justify-between gap-3 ${labelWraps ? "flex-wrap" : ""}`}>
          <h3 className="m-0 text-2xl leading-7 tracking-[-0.02em]">{name}</h3>
          {label}
        </div>
        {children}
        {(footer || action) && (
          <div className="mt-auto flex items-center justify-between gap-3 pt-1.5">
            <span className="font-mono text-[13px] text-creme-gedempt">{footer}</span>
            {action}
          </div>
        )}
      </div>
    </article>
  );
}
