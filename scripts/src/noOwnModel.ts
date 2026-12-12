// Topset has no AI costs of its own: it never calls a language model. The
// lifter's own AI (Claude, ChatGPT and others) reaches Topset over MCP and
// does the judgment; Topset computes the numbers and works fully without it.
// So no package depends on a model provider's SDK, and no source file calls a
// model provider's API or Apple's on-device model.
import type { Problem } from "./problem.ts";
import { isRecord } from "./ratchets.ts";

const SECTIONS = ["dependencies", "devDependencies", "optionalDependencies", "peerDependencies"];

const MODEL_PACKAGES = new Set([
  "@anthropic-ai/sdk",
  "@aws-sdk/client-bedrock-runtime",
  "@google/genai",
  "@google/generative-ai",
  "@huggingface/inference",
  "@mistralai/mistralai",
  "ai",
  "cohere-ai",
  "groq-sdk",
  "langchain",
  "ollama",
  "openai",
  "replicate",
  "together-ai",
]);
const MODEL_SCOPES = ["@ai-sdk/", "@langchain/"];

const MODEL_CALLS = [
  /api\.anthropic\.com/,
  /api\.openai\.com/,
  /generativelanguage\.googleapis\.com/,
  /api\.mistral\.ai/,
  /api\.x\.ai/,
  /api\.groq\.com/,
  /api\.together\.xyz/,
  /bedrock-runtime\./,
  /^\s*import\s+FoundationModels\b/m,
];

const SOURCE = /\.(ts|tsx|js|mjs|swift)$/;
const SELF = /^scripts\/src\/noOwnModel(\.test)?\.ts$/;
const FIX =
  "Topset never runs or pays for a model. Put the judgment in an MCP tool the lifter's own AI calls, and keep the app complete without it.";

function isModelPackage(name: string): boolean {
  return MODEL_PACKAGES.has(name) || MODEL_SCOPES.some((scope) => name.startsWith(scope));
}

export function checkNoOwnModel(files: readonly string[], read: (file: string) => string): Problem[] {
  const manifests = files
    .filter((file) => file === "package.json" || file.endsWith("/package.json"))
    .flatMap((file) => {
      const manifest: unknown = JSON.parse(read(file));
      if (!isRecord(manifest)) {
        return [];
      }
      return SECTIONS.flatMap((section) => {
        const deps = manifest[section];
        return isRecord(deps) ? Object.keys(deps).filter(isModelPackage) : [];
      }).map((name) => ({ file, message: `${name} calls a language model. ${FIX}` }));
    });
  const sources = files
    .filter((file) => SOURCE.test(file) && !SELF.test(file))
    .flatMap((file) => {
      const text = read(file);
      const found = MODEL_CALLS.find((pattern) => pattern.test(text));
      return found === undefined ? [] : [{ file, message: `Calls a language model (${found.source}). ${FIX}` }];
    });
  return [...manifests, ...sources];
}
