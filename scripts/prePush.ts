// The pre-push hook: refuses a push unless pnpm verify passed on the exact
// content of every branch tip being pushed. Git passes the refs on stdin.
import { readFileSync } from "node:fs";
import { report } from "./src/problem.ts";
import { checkPush, parsePushLines, readRecord, treeOfCommit } from "./src/verifiedPush.ts";

// Git runs hooks from the top of the work tree being pushed.
const root = process.cwd();
const refs = parsePushLines(readFileSync(0, "utf8"));
process.exitCode = report(
  "pre-push",
  checkPush(refs, readRecord(root), (sha) => treeOfCommit(root, sha)),
);
