// pnpm check:pr-body, run by .github/workflows/pr-description.yml on every
// pull request: the description must say in plain words what changed.
import { checkPrBody } from "./src/pr-body.ts";
import { report } from "./src/problem.ts";

process.exitCode = report("check:pr-body", checkPrBody(process.env["PR_BODY"] ?? ""));
