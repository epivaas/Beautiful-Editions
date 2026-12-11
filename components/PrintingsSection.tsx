import PrintingsTable, { type PrintingTableRow } from "./PrintingsTable";

/** Anchor of the printings block; "See printings ↓" on the standard card points here. */
export const PRINTINGS_ID = "printings";

type PrintingsSectionProps = {
  rows: PrintingTableRow[];
  /** Mono line of the closed bar, e.g. "3 printings · 1999 to 2010". */
  summary: string;
  /**
   * The edition also has limited editions (a standard card): the printings are a side matter, a closed quiet bar
   * "Printings of the standard edition" that opens on a click. Without it they are the main content, open.
   */
  secondary?: boolean;
};

function Hint({ rows }: { rows: PrintingTableRow[] }) {
  if (!rows.some((r) => r.expandable)) return null;
  return (
    <p className="m-0 text-[13px] text-creme-gedempt">
      <span aria-hidden="true" className="text-amber">
        ▶
      </span>{" "}
      Open a row for details and photos
    </p>
  );
}

/** Printings block of the edition page (DESIGN.md, Editiepagina: Printings). */
export default function PrintingsSection({ rows, summary, secondary = false }: PrintingsSectionProps) {
  if (rows.length === 0) return null;

  if (secondary) {
    // <details>/<summary>: keyboard and screen readers get the open/closed state for free
    return (
      <details id={PRINTINGS_ID} className="group scroll-mt-6 rounded-card border border-lijn">
        <summary className="flex min-h-11 cursor-pointer list-none flex-wrap items-baseline gap-x-3 gap-y-1 px-4 py-3 [&::-webkit-details-marker]:hidden">
          <span aria-hidden="true" className="inline-block text-xs text-creme-gedempt transition-transform group-open:rotate-90">
            ▶
          </span>
          <h2 className="text-[17px] leading-6 text-creme-gedempt">Printings of the standard edition</h2>
          <span className="font-mono text-[13px] text-leeg">{summary}</span>
        </summary>
        <div className="flex flex-col gap-3.5 border-t border-lijn p-4">
          <Hint rows={rows} />
          <PrintingsTable rows={rows} />
        </div>
      </details>
    );
  }

  return (
    <section id={PRINTINGS_ID} aria-labelledby="printings-heading" className="flex scroll-mt-6 flex-col gap-3.5">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h2 id="printings-heading" className="text-[26px] leading-8">
          Printings
        </h2>
        <span className="font-mono text-[13px] text-creme-gedempt">
          {rows.length} {rows.length === 1 ? "printing" : "printings"}
        </span>
      </div>
      <Hint rows={rows} />
      <PrintingsTable rows={rows} />
    </section>
  );
}
