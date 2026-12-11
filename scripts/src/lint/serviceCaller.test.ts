import { test } from "vitest";
import { ruleTester } from "./ruleTester.ts";
import { serviceCaller } from "./serviceCaller.ts";

const filename = "apps/api/src/services/notes.ts";
const message = (name: string) =>
  `${name} takes Deps, so it reaches the database: make its second parameter \`caller: Caller\` and scope every query to caller.athleteId. A function that truly acts for no one is named in this rule's allow list in oxlint.config.ts, with the reason.`;

test("service-caller accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("service-caller", serviceCaller, {
    valid: [
      { code: "export async function listNotes(deps: Deps, caller: Caller, id: string) {}", filename },
      { code: "export function ulid(now: number) {}", filename },
      { code: "async function rows(deps: Deps) {}", filename },
      { code: "export async function anything(deps: Deps) {}", filename: "apps/api/src/db/notes.ts" },
      {
        code: "export async function databaseIsUp(deps: Deps) {}",
        filename: "apps/api/src/services/health.ts",
        options: [{ allow: ["databaseIsUp"] }],
      },
    ],
    invalid: [
      {
        code: "export async function listAll(deps: Deps) {}",
        filename,
        errors: [{ message: message("listAll") }],
      },
      {
        code: "export async function listAll(deps: Deps, athleteId: string) {}",
        filename,
        errors: [{ message: message("listAll") }],
      },
    ],
  });
});
