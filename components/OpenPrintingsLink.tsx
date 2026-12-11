"use client";

import { useEffect } from "react";
import { Button } from "./Button";

/** Opens the closed printings block (a <details>) before the browser scrolls to it. */
function openTarget(id: string) {
  const el = document.getElementById(id);
  if (el instanceof HTMLDetailsElement) el.open = true;
}

/**
 * "See printings ↓" on the standard card (DESIGN.md, Editiepagina): opens the printings block and scrolls to it.
 * Without JavaScript it is still a plain anchor link to the block.
 */
export default function OpenPrintingsLink({ target = "printings" }: { target?: string }) {
  // Arriving with #printings in the address opens the block as well
  useEffect(() => {
    if (window.location.hash === `#${target}`) openTarget(target);
  }, [target]);

  return (
    <Button href={`#${target}`} variant="outline" onClick={() => openTarget(target)}>
      See printings ↓
    </Button>
  );
}
