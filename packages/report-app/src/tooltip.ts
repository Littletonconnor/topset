// The hover layer: any element with data-tip shows its text in a small label
// above it (below, near the top edge). Pointer only; the same text is in each
// chart's accessible label, so nothing depends on hovering.

const GAP = 6;
const EDGE = 4;

function place(tip: HTMLElement, target: Element): void {
  const box = target.getBoundingClientRect();
  const width = tip.offsetWidth;
  const height = tip.offsetHeight;
  const x = Math.min(Math.max(box.left + box.width / 2 - width / 2, EDGE), window.innerWidth - width - EDGE);
  const above = box.top - height - GAP;
  const y = above < EDGE ? box.bottom + GAP : above;
  tip.style.transform = `translate(${Math.round(x)}px, ${Math.round(y)}px)`;
}

export function tooltips(root: HTMLElement): void {
  const tip = document.createElement("div");
  tip.className = "tip";
  tip.hidden = true;
  tip.setAttribute("aria-hidden", "true");
  document.body.append(tip);
  const hide = (): void => {
    tip.hidden = true;
  };
  root.addEventListener("pointerover", (event) => {
    const target = event.target instanceof Element ? event.target.closest("[data-tip]") : null;
    const text = target?.getAttribute("data-tip") ?? null;
    if (target === null || target === undefined || text === null) {
      hide();
      return;
    }
    tip.textContent = text;
    tip.hidden = false;
    place(tip, target);
  });
  root.addEventListener("pointerleave", hide);
  window.addEventListener("scroll", hide, { passive: true });
}
