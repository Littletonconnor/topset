// Every pull request opens with a plain-language "What this changes" section,
// so the maintainer learns what a change does without reading its diff
// (.github/pull_request_template.md). HTML comments do not count as text.
import type { Problem } from "./problem.ts";

const HEADING = "## What this changes";

export function checkPrBody(body: string): Problem[] {
  const lines = body.replaceAll(/<!--[\s\S]*?-->/g, "").split(/\r?\n/);
  const start = lines.findIndex((line) => line.trim() === HEADING);
  const section = start === -1 ? [] : lines.slice(start + 1);
  const end = section.findIndex((line) => /^#{1,2} /.test(line));
  const text = (end === -1 ? section : section.slice(0, end)).join(" ").trim();
  if (text.length >= 20) {
    return [];
  }
  const message =
    start === -1
      ? `Start the description with "${HEADING}": in plain words, what can be done now that could not before, and what Connor has to do.`
      : `"${HEADING}" is empty. Say in plain words what behaviour changed and what Connor has to do.`;
  return [{ file: "pull request description", message }];
}
