import { expect, test } from "vitest";
import { nextRfcNumber, planRfc } from "./rfc.ts";

const files = [
  "rfc/0001-agent-first-repo.md",
  "rfc/0012-api-stack.md",
  "rfc/TEMPLATE.md",
  "rfc/assets/0001-pyramid.svg",
];

test("takes the next free number", () => {
  expect(nextRfcNumber(files)).toBe("0013");
  expect(nextRfcNumber([])).toBe("0001");
});

test("copies the template under the next number, titled from the slug", () => {
  const plan = planRfc("offline-sync", files, "# RFC NNNN: Title\n\nSee assets/NNNN-name.svg.\n");
  expect(plan.files).toEqual([
    { path: "rfc/0013-offline-sync.md", content: "# RFC 0013: Offline sync\n\nSee assets/0013-name.svg.\n" },
  ]);
  expect(() => planRfc("Offline Sync", files, "")).toThrow("is not a slug");
});
