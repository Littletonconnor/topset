import { defineConfig } from "oxlint";

// The TypeScript lint rules for the whole repository (RFC 0004). Every rule
// is named here at error and every category is off, so upgrading Oxlint never
// changes what is enforced. Exceptions are the named overrides at the bottom,
// each with its reason. Disable comments in source are not allowed.

// Code that is wrong or does nothing: Oxlint's correctness rules, by name.
const definiteBugs = [
  "constructor-super",
  "for-direction",
  "getter-return",
  "import/default",
  "import/namespace",
  "no-async-promise-executor",
  "no-caller",
  "no-class-assign",
  "no-compare-neg-zero",
  "no-cond-assign",
  "no-const-assign",
  "no-constant-binary-expression",
  "no-constant-condition",
  "no-control-regex",
  "no-debugger",
  "no-delete-var",
  "no-dupe-class-members",
  "no-dupe-else-if",
  "no-dupe-keys",
  "no-duplicate-case",
  "no-empty-character-class",
  "no-empty-pattern",
  "no-empty-static-block",
  "no-eval",
  "no-ex-assign",
  "no-extra-boolean-cast",
  "no-func-assign",
  "no-global-assign",
  "no-import-assign",
  "no-invalid-regexp",
  "no-irregular-whitespace",
  "no-iterator",
  "no-loss-of-precision",
  "no-misleading-character-class",
  "no-new-native-nonconstructor",
  "no-nonoctal-decimal-escape",
  "no-obj-calls",
  "no-self-assign",
  "no-setter-return",
  "no-shadow-restricted-names",
  "no-sparse-arrays",
  "no-this-before-super",
  "no-unassigned-vars",
  "no-unreachable",
  "no-unsafe-finally",
  "no-unsafe-negation",
  "no-unsafe-optional-chaining",
  "no-unused-expressions",
  "no-unused-labels",
  "no-unused-private-class-members",
  "no-unused-vars",
  "no-useless-backreference",
  "no-useless-catch",
  "no-useless-escape",
  "no-useless-rename",
  "no-with",
  "oxc/bad-array-method-on-arguments",
  "oxc/bad-char-at-comparison",
  "oxc/bad-comparison-sequence",
  "oxc/bad-match-all-arg",
  "oxc/bad-min-max-func",
  "oxc/bad-object-literal-comparison",
  "oxc/bad-replace-all-arg",
  "oxc/const-comparisons",
  "oxc/double-comparisons",
  "oxc/erasing-op",
  "oxc/missing-throw",
  "oxc/number-arg-out-of-range",
  "oxc/only-used-in-recursion",
  "oxc/uninvoked-array-callback",
  "promise/no-callback-in-promise",
  "promise/no-new-statics",
  "promise/valid-params",
  "require-yield",
  "typescript/await-thenable",
  "typescript/no-array-delete",
  "typescript/no-base-to-string",
  "typescript/no-duplicate-enum-values",
  "typescript/no-duplicate-type-constituents",
  "typescript/no-extra-non-null-assertion",
  "typescript/no-floating-promises",
  "typescript/no-for-in-array",
  "typescript/no-implied-eval",
  "typescript/no-meaningless-void-operator",
  "typescript/no-misused-new",
  "typescript/no-misused-spread",
  "typescript/no-non-null-asserted-optional-chain",
  "typescript/no-redundant-type-constituents",
  "typescript/no-this-alias",
  "typescript/no-unnecessary-parameter-property-assignment",
  "typescript/no-unsafe-declaration-merging",
  "typescript/no-unsafe-unary-minus",
  "typescript/no-useless-default-assignment",
  "typescript/no-useless-empty-export",
  "typescript/no-wrapper-object-types",
  "typescript/prefer-as-const",
  "typescript/prefer-namespace-keyword",
  "typescript/require-array-sort-compare",
  "typescript/restrict-template-expressions",
  "typescript/triple-slash-reference",
  "typescript/unbound-method",
  "unicorn/no-await-in-promise-methods",
  "unicorn/no-empty-file",
  "unicorn/no-invalid-fetch-options",
  "unicorn/no-invalid-remove-event-listener",
  "unicorn/no-new-array",
  "unicorn/no-single-promise-in-promise-methods",
  "unicorn/no-thenable",
  "unicorn/no-unnecessary-await",
  "unicorn/no-useless-fallback-in-spread",
  "unicorn/no-useless-length-check",
  "unicorn/no-useless-spread",
  "unicorn/prefer-set-size",
  "unicorn/prefer-string-starts-ends-with",
  "use-isnan",
  "valid-typeof",
  "vitest/expect-expect",
  "vitest/hoisted-apis-on-top",
  "vitest/no-conditional-expect",
  "vitest/no-conditional-tests",
  "vitest/no-disabled-tests",
  "vitest/no-focused-tests",
  "vitest/no-standalone-expect",
  "vitest/prefer-snapshot-hint",
  "vitest/require-awaited-expect-poll",
  "vitest/require-local-test-context-for-concurrent-snapshots",
  "vitest/require-mock-type-parameters",
  "vitest/require-to-throw-message",
  "vitest/valid-describe-callback",
  "vitest/valid-expect",
  "vitest/valid-expect-in-promise",
  "vitest/valid-title",
  "vitest/warn-todo",
];

// Code that is most likely wrong: Oxlint's suspicious rules, by name.
const suspicious = [
  "block-scoped-var",
  "import/no-absolute-path",
  "import/no-empty-named-blocks",
  "import/no-named-as-default",
  "import/no-named-as-default-member",
  "import/no-self-import",
  "import/no-unassigned-import",
  "no-extend-native",
  "no-extra-bind",
  "no-implied-eval",
  "no-new",
  "no-shadow",
  "no-underscore-dangle",
  "no-unexpected-multiline",
  "no-unmodified-loop-condition",
  "no-unneeded-ternary",
  "no-useless-concat",
  "no-useless-constructor",
  "node/no-exports-assign",
  "oxc/approx-constant",
  "oxc/misrefactored-assign-op",
  "oxc/no-async-endpoint-handlers",
  "oxc/no-this-in-exported-function",
  "preserve-caught-error",
  "promise/always-return",
  "promise/no-multiple-resolved",
  "promise/no-promise-in-callback",
  "typescript/no-confusing-non-null-assertion",
  "typescript/no-extraneous-class",
  "typescript/no-generated-empty-object-type",
  "typescript/no-non-null-asserted-nullish-coalescing",
  "typescript/no-unnecessary-boolean-literal-compare",
  "typescript/no-unnecessary-template-expression",
  "typescript/no-unnecessary-type-arguments",
  "typescript/no-unnecessary-type-assertion",
  "typescript/no-unnecessary-type-constraint",
  "typescript/no-unnecessary-type-conversion",
  "typescript/no-unnecessary-type-parameters",
  "typescript/no-unsafe-class-instance-assignment",
  "typescript/no-unsafe-enum-assignment",
  "typescript/no-unsafe-enum-comparison",
  "typescript/no-unsafe-type-assertion",
  "unicorn/consistent-function-scoping",
  "unicorn/no-accessor-recursion",
  "unicorn/no-array-fill-with-reference-type",
  "unicorn/no-array-reverse",
  "unicorn/no-array-sort",
  "unicorn/no-confusing-array-with",
  "unicorn/no-instanceof-builtins",
  "unicorn/no-useless-error-capture-stack-trace",
  "unicorn/prefer-add-event-listener",
  "unicorn/require-module-specifiers",
  "unicorn/require-post-message-target-origin",
  "vitest/no-commented-out-tests",
];

// Slow patterns, which matter because every tap must feel instant (RFC 0008).
const performance = [
  "no-await-in-loop",
  "no-useless-call",
  "oxc/no-accumulating-spread",
  "oxc/no-map-spread",
  "unicorn/prefer-array-find",
  "unicorn/prefer-array-flat-map",
  "unicorn/prefer-set-has",
];

// Escape hatches from the type checker (RFC 0003). Type-aware.
const typeSafety = [
  "typescript/ban-ts-comment",
  "typescript/no-explicit-any",
  "typescript/no-non-null-assertion",
  "typescript/no-unsafe-argument",
  "typescript/no-unsafe-assignment",
  "typescript/no-unsafe-call",
  "typescript/no-unsafe-member-access",
  "typescript/no-unsafe-return",
  "typescript/restrict-plus-operands",
  "typescript/switch-exhaustiveness-check",
];

// Promises that are dropped or misused, and throwing things that are not errors. Type-aware.
const promisesAndErrors = [
  "typescript/no-misused-promises",
  "typescript/only-throw-error",
  "typescript/prefer-promise-reject-errors",
  "typescript/return-await",
];

// Imports name the file they come from, never loop, and mark types (RFC 0002).
const modules = [
  "import/no-cycle",
  "oxc/no-barrel-file",
  "typescript/consistent-type-imports",
  "typescript/consistent-type-exports",
];

// Tests that check nothing or switch themselves off (RFC 0005). Most Vitest rules are in the lists above.
const tests = ["vitest/no-restricted-matchers", "vitest/no-restricted-vi-methods", "vitest/no-identical-title"];

// House rules: strict equality, one logger later in apps/api, no var.
const house = ["eqeqeq", "no-console", "no-var", "prefer-const"];

const errors = (names: readonly string[]) => Object.fromEntries(names.map((name) => [name, "error" as const]));

/** One override per API folder that bans importing the layers above it or beside it. */
function apiLayer(layer: string, banned: readonly string[]) {
  const message = `apps/api/src/${layer}/ may not import ${banned.join(", ")}. Routes and tools call services/; only services/ touches db/.`;
  // Relative paths only, so @topset/schema/mcp/... is not mistaken for the API's own mcp/ folder.
  const regex = `^(\\.\\.?/)+(${banned.join("|")})(/|$)`;
  const rule: ["error", { patterns: { regex: string; message: string }[] }] = [
    "error",
    { patterns: [{ regex, message }] },
  ];
  return [{ files: [`apps/api/src/${layer}/**/*.ts`], rules: { "no-restricted-imports": rule } }];
}

export default defineConfig({
  plugins: ["eslint", "typescript", "unicorn", "oxc", "import", "vitest", "promise", "node"],
  categories: {
    correctness: "off",
    suspicious: "off",
    pedantic: "off",
    perf: "off",
    style: "off",
    restriction: "off",
    nursery: "off",
  },
  options: { typeAware: true, reportUnusedDisableDirectives: "error" },
  env: { builtin: true, es2024: true, node: true },
  ignorePatterns: ["**/node_modules/**", "packages/catalog/**", "apps/ios/**"],
  rules: {
    ...errors(definiteBugs),
    ...errors(suspicious),
    ...errors(performance),
    ...errors(typeSafety),
    ...errors(promisesAndErrors),
    ...errors(modules),
    ...errors(tests),
    ...errors(house),
    "typescript/consistent-type-assertions": ["error", { assertionStyle: "never" }],
    "vitest/valid-expect": ["error", { maxArgs: 2 }],
    "no-underscore-dangle": ["error", { allow: ["_zod"] }],
    "vitest/no-restricted-matchers": [
      "error",
      { toMatchSnapshot: "Assert the value itself.", toMatchInlineSnapshot: "Assert the value itself." },
    ],
    "vitest/no-restricted-vi-methods": [
      "error",
      { mock: "Pass the dependency in instead of mocking the module.", doMock: "Pass the dependency in instead." },
    ],
    // Size limits keep each file readable whole (RFC 0002, part 3).
    "max-lines": ["error", { max: 200, skipBlankLines: false, skipComments: false }],
    "max-lines-per-function": ["error", { max: 60 }],
    complexity: ["error", { max: 10, variant: "modified" }],
    "max-depth": ["error", { max: 3 }],
    "max-params": ["error", { max: 3 }],
  },
  overrides: [
    // API layers (RFC 0002, part 1): http/ and mcp/ call services/, only services/ touches db/, config/ imports nothing.
    ...apiLayer("http", ["mcp", "db"]),
    ...apiLayer("mcp", ["http", "db"]),
    ...apiLayer("services", ["http", "mcp"]),
    ...apiLayer("db", ["http", "mcp", "services"]),
    ...apiLayer("config", ["http", "mcp", "services", "db"]),
    {
      // Product code reads its environment once, through config/, and reaches the network only through a
      // client module per external service (RFC 0004, part 2). Tests, scripts and config/ are not product code.
      files: ["apps/api/src/*.ts", "apps/api/src/{http,mcp,services,db}/**/*.ts", "packages/*/src/**/*.ts"],
      rules: {
        "node/no-process-env": "error",
        "no-restricted-globals": [
          "error",
          {
            name: "fetch",
            message: "Call the network from one client module per external service, named as an override here.",
          },
        ],
      },
    },
    {
      // Tests read JSON fixtures and name their shape; the fixture runners check that shape.
      files: ["**/test/**/*.ts"],
      rules: { "typescript/consistent-type-assertions": "off", "typescript/no-unsafe-type-assertion": "off" },
    },
    {
      // Command-line scripts print their result.
      files: ["scripts/**/*.ts", "packages/*/scripts/**/*.ts", "apps/api/scripts/**/*.ts"],
      rules: { "no-console": "off" },
    },
  ],
});
