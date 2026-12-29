import type { CSSProperties } from "react";

/** Gives a part its turn when several arrive one after another. Its stylesheet reads `--order`. */
export function inOrder(place: number): CSSProperties {
  const style: CSSProperties & { readonly "--order": number } = { "--order": place };
  return style;
}
