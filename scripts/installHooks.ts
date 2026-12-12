// Runs as the root prepare script on every pnpm install: points git at the
// tracked hooks folder, so every clone refuses pushes verify did not pass.
// Installs without a git checkout, such as a deploy build, are left alone.
import { fileURLToPath } from "node:url";
import { installHooks, isGitCheckout } from "./src/verifiedPush.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
if (isGitCheckout(root)) {
  installHooks(root);
}
