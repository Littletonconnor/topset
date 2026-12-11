import { expect, test } from "vitest";
import { checkPrBody } from "./pr-body.ts";

test("accepts a description with a written What this changes section", () => {
  const body = "_Requested by Connor_\n\n## What this changes\n\nSets can be logged offline now.\n\n## Evidence\n";
  expect(checkPrBody(body)).toEqual([]);
});

test("refuses a description without the section, or with only the template's comment", () => {
  expect(checkPrBody("Fixes things.")[0]?.message).toContain('Start the description with "## What this changes"');
  const untouched = "## What this changes\n\n<!-- Plain words for Connor. -->\n\n## Evidence\n\nScreenshots.";
  expect(checkPrBody(untouched)[0]?.message).toContain("is empty");
});
