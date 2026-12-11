// pnpm check:agents: the instruction-file checks alone (RFC 0007).
import { fileURLToPath } from "node:url";
import { checkAgents } from "./src/agents.ts";
import { commandChecker } from "./src/commands.ts";
import { report } from "./src/problem.ts";
import { openRepo } from "./src/repo-files.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const repo = openRepo(root);

process.exitCode = report("check:agents", checkAgents({ ...repo, knownCommand: commandChecker(root) }));
