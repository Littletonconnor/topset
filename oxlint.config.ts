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

// More code that is wrong or misleads the reader: the rest of the recommended sets that type-checked linting offers.
const moreBugs = [
  "array-callback-return",
  "default-param-last",
  "grouped-accessor-pairs",
  "guard-for-in",
  "import/export",
  "no-alert",
  "no-array-constructor",
  "no-case-declarations",
  "no-empty",
  "no-fallthrough",
  "no-implicit-coercion",
  "no-inner-declarations",
  "no-label-var",
  "no-labels",
  "no-lone-blocks",
  "no-multi-assign",
  "no-new-func",
  "no-new-wrappers",
  "no-object-constructor",
  "no-promise-executor-return",
  "no-proto",
  "no-prototype-builtins",
  "no-regex-spaces",
  "no-return-assign",
  "no-script-url",
  "no-self-compare",
  "no-sequences",
  "no-throw-literal",
  "no-useless-assignment",
  "oxc/bad-bitwise-operator",
  "promise/no-return-in-finally",
  "radix",
  "symbol-description",
  "typescript/no-confusing-void-expression",
  "typescript/no-deprecated",
  "typescript/no-dynamic-delete",
  "typescript/no-empty-function",
  "typescript/no-invalid-void-type",
  "typescript/no-unnecessary-condition",
  "typescript/related-getter-setter-pairs",
  "typescript/require-await",
  "typescript/strict-void-return",
  "unicode-bom",
  "unicorn/error-message",
  "unicorn/no-instanceof-array",
  "unicorn/no-object-as-default-parameter",
  "unicorn/no-this-assignment",
  "unicorn/prefer-type-error",
  "unicorn/throw-new-error",
];

// More escape hatches and legacy TypeScript forms (RFC 0003). Type-aware where the rule needs types.
const moreTypeSafety = [
  "typescript/no-empty-object-type",
  "typescript/no-import-type-side-effects",
  "typescript/no-mixed-enums",
  "typescript/no-namespace",
  "typescript/no-require-imports",
  "typescript/no-unnecessary-qualifier",
  "typescript/no-unsafe-function-type",
  "typescript/non-nullable-type-assertion-style",
  "typescript/prefer-enum-initializers",
  "typescript/prefer-literal-enum-member",
  "typescript/prefer-reduce-type-parameter",
  "typescript/prefer-return-this-type",
  "typescript/use-unknown-in-catch-callback-variable",
];

// Modules are ES modules with named exports, imported once each and typed at the top.
const moreModules = [
  "import/consistent-type-specifier-style",
  "import/first",
  "import/no-anonymous-default-export",
  "import/no-default-export",
  "import/no-duplicates",
  "import/no-mutable-exports",
  "unicorn/prefer-module",
  "unicorn/prefer-node-protocol",
  "unicorn/prefer-top-level-await",
];

// Test files are named *.test.ts and use Vitest, never node:test.
const moreTests = ["vitest/consistent-test-filename", "vitest/no-import-node-test"];

// One way to write each thing, so a diff from any agent reads like the rest of the code. Most fix themselves with --fix.
const oneWay = [
  "arrow-body-style",
  "curly",
  "max-classes-per-file",
  "no-else-return",
  "no-nested-ternary",
  "no-param-reassign",
  "no-plusplus",
  "no-useless-computed-key",
  "no-void",
  "node/no-path-concat",
  "object-shorthand",
  "operator-assignment",
  "prefer-arrow-callback",
  "prefer-exponentiation-operator",
  "prefer-numeric-literals",
  "prefer-object-has-own",
  "prefer-object-spread",
  "prefer-rest-params",
  "prefer-spread",
  "prefer-template",
  "typescript/adjacent-overload-signatures",
  "typescript/array-type",
  "typescript/class-literal-property-style",
  "typescript/consistent-generic-constructors",
  "typescript/consistent-indexed-object-style",
  "typescript/consistent-type-definitions",
  "typescript/dot-notation",
  "typescript/method-signature-style",
  "typescript/no-inferrable-types",
  "typescript/parameter-properties",
  "typescript/prefer-find",
  "typescript/prefer-for-of",
  "typescript/prefer-function-type",
  "typescript/prefer-includes",
  "typescript/prefer-nullish-coalescing",
  "typescript/prefer-optional-chain",
  "typescript/prefer-readonly",
  "typescript/prefer-regexp-exec",
  "typescript/prefer-string-starts-ends-with",
  "typescript/strict-boolean-expressions",
  "typescript/unified-signatures",
  "unicorn/catch-error-name",
  "unicorn/consistent-empty-array-spread",
  "unicorn/escape-case",
  "unicorn/explicit-length-check",
  "unicorn/no-array-for-each",
  "unicorn/no-array-method-this-argument",
  "unicorn/no-hex-escape",
  "unicorn/no-lonely-if",
  "unicorn/no-magic-array-flat-depth",
  "unicorn/no-negated-condition",
  "unicorn/no-negation-in-equality-check",
  "unicorn/no-static-only-class",
  "unicorn/no-typeof-undefined",
  "unicorn/no-unnecessary-array-flat-depth",
  "unicorn/no-unnecessary-array-splice-count",
  "unicorn/no-unnecessary-slice-end",
  "unicorn/no-unreadable-array-destructuring",
  "unicorn/no-useless-promise-resolve-reject",
  "unicorn/no-zero-fractions",
  "unicorn/number-literal-case",
  "unicorn/numeric-separators-style",
  "unicorn/prefer-array-flat",
  "unicorn/prefer-array-index-of",
  "unicorn/prefer-array-some",
  "unicorn/prefer-at",
  "unicorn/prefer-class-fields",
  "unicorn/prefer-code-point",
  "unicorn/prefer-date-now",
  "unicorn/prefer-default-parameters",
  "unicorn/prefer-global-this",
  "unicorn/prefer-includes",
  "unicorn/prefer-logical-operator-over-ternary",
  "unicorn/prefer-math-min-max",
  "unicorn/prefer-modern-math-apis",
  "unicorn/prefer-native-coercion-functions",
  "unicorn/prefer-negative-index",
  "unicorn/prefer-number-properties",
  "unicorn/prefer-object-from-entries",
  "unicorn/prefer-optional-catch-binding",
  "unicorn/prefer-prototype-methods",
  "unicorn/prefer-regexp-test",
  "unicorn/prefer-single-call",
  "unicorn/prefer-spread",
  "unicorn/prefer-string-raw",
  "unicorn/prefer-string-replace-all",
  "unicorn/prefer-string-slice",
  "unicorn/prefer-structured-clone",
  "unicorn/prefer-ternary",
  "unicorn/switch-case-braces",
  "unicorn/text-encoding-identifier-case",
  "yoda",
];

// The marketing site: React used wrongly, and one way to write each thing.
const reactRules = [
  "react/button-has-type",
  "react/capitalized-calls",
  "react/error-boundaries",
  "react/exhaustive-deps",
  "react/exhaustive-effect-dependencies",
  "react/forward-ref-uses-ref",
  "react/function-component-definition",
  "react/globals",
  "react/hook-use-state",
  "react/hooks",
  "react/iframe-missing-sandbox",
  "react/immutability",
  "react/incompatible-library",
  "react/jsx-boolean-value",
  "react/jsx-curly-brace-presence",
  "react/jsx-fragments",
  "react/jsx-key",
  "react/jsx-no-comment-textnodes",
  "react/jsx-no-constructed-context-values",
  "react/jsx-no-duplicate-props",
  "react/jsx-no-script-url",
  "react/jsx-no-target-blank",
  "react/jsx-no-undef",
  "react/jsx-no-useless-fragment",
  "react/jsx-props-no-spread-multi",
  "react/memo-dependencies",
  "react/no-array-index-key",
  "react/no-children-prop",
  "react/no-danger",
  "react/no-danger-with-children",
  "react/no-did-mount-set-state",
  "react/no-did-update-set-state",
  "react/no-direct-mutation-state",
  "react/no-find-dom-node",
  "react/no-is-mounted",
  "react/no-namespace",
  "react/no-object-type-as-default-prop",
  "react/no-render-return-value",
  "react/no-string-refs",
  "react/no-this-in-sfc",
  "react/no-unknown-property",
  "react/no-unsafe",
  "react/no-unstable-nested-components",
  "react/no-will-update-set-state",
  "react/prefer-function-component",
  "react/preserve-manual-memoization",
  "react/purity",
  "react/refs",
  "react/rules-of-hooks",
  "react/self-closing-comp",
  "react/set-state-in-effect",
  "react/set-state-in-render",
  "react/static-components",
  "react/style-prop-object",
  "react/use-memo",
  "react/void-dom-elements-no-children",
  "react/void-use-memo",
];

// The marketing site works with a keyboard and a screen reader.
const accessibility = [
  "jsx-a11y/alt-text",
  "jsx-a11y/anchor-has-content",
  "jsx-a11y/anchor-is-valid",
  "jsx-a11y/aria-activedescendant-has-tabindex",
  "jsx-a11y/aria-props",
  "jsx-a11y/aria-proptypes",
  "jsx-a11y/aria-role",
  "jsx-a11y/aria-unsupported-elements",
  "jsx-a11y/autocomplete-valid",
  "jsx-a11y/click-events-have-key-events",
  "jsx-a11y/control-has-associated-label",
  "jsx-a11y/heading-has-content",
  "jsx-a11y/html-has-lang",
  "jsx-a11y/iframe-has-title",
  "jsx-a11y/img-redundant-alt",
  "jsx-a11y/interactive-supports-focus",
  "jsx-a11y/label-has-associated-control",
  "jsx-a11y/lang",
  "jsx-a11y/media-has-caption",
  "jsx-a11y/mouse-events-have-key-events",
  "jsx-a11y/no-access-key",
  "jsx-a11y/no-aria-hidden-on-focusable",
  "jsx-a11y/no-autofocus",
  "jsx-a11y/no-distracting-elements",
  "jsx-a11y/no-interactive-element-to-noninteractive-role",
  "jsx-a11y/no-noninteractive-element-interactions",
  "jsx-a11y/no-noninteractive-element-to-interactive-role",
  "jsx-a11y/no-noninteractive-tabindex",
  "jsx-a11y/no-redundant-roles",
  "jsx-a11y/no-static-element-interactions",
  "jsx-a11y/prefer-tag-over-role",
  "jsx-a11y/role-has-required-aria-props",
  "jsx-a11y/role-supports-aria-props",
  "jsx-a11y/scope",
  "jsx-a11y/tabindex-no-positive",
];

// Next.js used wrongly. Its image rule is left out: the site is static files, with no server to resize a picture.
const nextRules = [
  "nextjs/google-font-display",
  "nextjs/google-font-preconnect",
  "nextjs/inline-script-id",
  "nextjs/next-script-for-ga",
  "nextjs/no-assign-module-variable",
  "nextjs/no-async-client-component",
  "nextjs/no-before-interactive-script-outside-document",
  "nextjs/no-css-tags",
  "nextjs/no-document-import-in-page",
  "nextjs/no-duplicate-head",
  "nextjs/no-head-element",
  "nextjs/no-head-import-in-document",
  "nextjs/no-html-link-for-pages",
  "nextjs/no-page-custom-font",
  "nextjs/no-script-component-in-head",
  "nextjs/no-styled-jsx-in-document",
  "nextjs/no-sync-scripts",
  "nextjs/no-title-in-document-head",
  "nextjs/no-typos",
  "nextjs/no-unwanted-polyfillio",
];

// Topset's own rules, in scripts/src/lint/. Each enforces a decision the generic rules cannot see.
const topsetRules = [
  "topset/caught-errors",
  "topset/contract-in-schema",
  "topset/log-shape",
  "topset/no-ambient-time",
  "topset/no-catch-all-names",
  "topset/weight-unit-from-setting",
];

const errors = (names: readonly string[]) => Object.fromEntries(names.map((name) => [name, "error" as const]));

type RestrictedImports = ["error", { patterns: { regex: string; message: string }[] }];

/** One no-restricted-imports rule from pairs of a regex over the import path and the message naming the fix. */
function restrictImports(...patterns: readonly (readonly [string, string])[]): RestrictedImports {
  return ["error", { patterns: patterns.map(([regex, message]) => ({ regex, message })) }];
}

/** Matches an import of any of the packages, or a subpath of one. */
const packages = (names: readonly string[]) => `^(${names.join("|")})(/|$)`;

/** Shipped code never reaches into tests or test fixtures. */
const NO_TESTS = [
  "(^|/)(test|fixtures)/",
  "Shipped code may not import tests or fixtures. Move what both need into src/.",
] as const;

// Which library each API folder may use: the server framework in http/, the MCP SDK in mcp/, the database
// driver in services/ and db/. Swapping one then touches one folder.
const LIBRARIES = {
  hono: ["hono", "@hono/node-server"],
  mcp: ["@modelcontextprotocol/server"],
  database: ["drizzle-orm", "postgres"],
  // Crash reporting's SDK lives in src/crashReporting.ts alone; everything else logs through src/log.ts.
  sentry: ["@sentry/node"],
  // What Apple signs is read in src/services/appStore.ts alone.
  apple: ["@apple/app-store-server-library"],
} as const;

/** Friends' training reaches only the lifters they added, in the app: no AI reads it, so MCP never imports it. */
const NO_FRIENDS = [
  "(^|/)services/friend",
  "MCP tools may not read friends: a friend shared their training with the lifter, not with the lifter's AI.",
] as const;

/** Imports a folder bans beyond the layers and libraries. */
const EXTRA_BANS: Readonly<Record<string, readonly (readonly [string, string])[]>> = { mcp: [NO_FRIENDS] };

/** One override per folder of the marketing site: app/ is made of sections/, and sections/ of parts/. */
function siteLayer(layer: string, banned: readonly string[]) {
  const message = `apps/marketing/src/${layer}/ may not import ${banned.join(" or ")}. Pages use sections, sections use parts.`;
  const rule = restrictImports([`^(\\.\\.?/)+(${banned.join("|")})/`, message], NO_TESTS);
  return [{ files: [`apps/marketing/src/${layer}/**/*.{ts,tsx}`], rules: { "no-restricted-imports": rule } }];
}

/** One override per API folder that bans the layers above or beside it, and the libraries other folders own. */
function apiLayer(layer: string, banned: readonly string[], libraries: readonly (keyof typeof LIBRARIES)[]) {
  const layers = `apps/api/src/${layer}/ may not import ${banned.join(", ")}. Routes and tools call services/; only services/ touches db/.`;
  const names = libraries.flatMap((library) => LIBRARIES[library]);
  const owned = `apps/api/src/${layer}/ may not use ${names.join(", ")}: each library is used from the one folder that owns it.`;
  // Relative paths only, so @topset/schema/mcp/... is not mistaken for the API's own mcp/ folder.
  const rule = restrictImports(
    [`^(\\.\\.?/)+(${banned.join("|")})(/|$)`, layers],
    [packages(names), owned],
    NO_TESTS,
    ...(EXTRA_BANS[layer] ?? []),
  );
  return [{ files: [`apps/api/src/${layer}/**/*.ts`], rules: { "no-restricted-imports": rule } }];
}

export default defineConfig({
  plugins: [
    "eslint",
    "typescript",
    "unicorn",
    "oxc",
    "import",
    "vitest",
    "promise",
    "node",
    "react",
    "jsx-a11y",
    "nextjs",
  ],
  jsPlugins: ["./scripts/src/lint/plugin.ts"],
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
  ignorePatterns: ["**/node_modules/**", "packages/catalog/**", "apps/ios/**", "apps/marketing/{.next,out}/**"],
  rules: {
    ...errors(definiteBugs),
    ...errors(suspicious),
    ...errors(performance),
    ...errors(typeSafety),
    ...errors(promisesAndErrors),
    ...errors(modules),
    ...errors(tests),
    ...errors(house),
    ...errors(moreBugs),
    ...errors(moreTypeSafety),
    ...errors(moreModules),
    ...errors(moreTests),
    ...errors(oneWay),
    ...errors(topsetRules),
    "unicorn/filename-case": ["error", { case: "camelCase" }],
    "topset/service-caller": [
      "error",
      // None acts for a user: one checks the database is up, one opens the connections and one runs reads on them,
      // keeping nothing, before the server
      // listens, one finds the caller from a token, one
      // stores what Apple signed about a subscription, one says what is on for everyone, one takes an email
      // left on the website, and the rest read what a sent link shows on the
      // page a signed-out visitor opens from it: its owner's name, the program or workout they sent, and its picture.
      {
        allow: [
          "pingDatabase",
          "openConnections",
          "rehearseReads",
          "callerForToken",
          "applyAppleNotice",
          "featuresForEveryone",
          "joinEarlyAccess",
          "friendLinkOwner",
          "openProgramLink",
          "openWorkoutLink",
          "pictureVersion",
          "linkPicture",
        ],
      },
    ],
    "typescript/consistent-type-assertions": ["error", { assertionStyle: "never" }],
    "vitest/valid-expect": ["error", { maxArgs: 2 }],
    // A lint rule's test asserts through Oxlint's RuleTester, which throws on a failing case.
    "vitest/expect-expect": ["error", { assertFunctionNames: ["expect", "ruleTester.run"] }],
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
    ...apiLayer("http", ["mcp", "db"], ["mcp", "database", "sentry", "apple"]),
    ...apiLayer("mcp", ["http", "db"], ["hono", "database", "sentry", "apple"]),
    ...apiLayer("services", ["http", "mcp"], ["hono", "mcp", "sentry"]),
    ...apiLayer("db", ["http", "mcp", "services"], ["hono", "mcp", "sentry", "apple"]),
    ...apiLayer("config", ["http", "mcp", "services", "db"], ["hono", "mcp", "database", "sentry", "apple"]),
    ...siteLayer("sections", ["app"]),
    ...siteLayer("parts", ["app", "sections"]),
    {
      files: ["apps/marketing/**/*.{ts,tsx}"],
      rules: {
        ...errors(reactRules),
        ...errors(accessibility),
        ...errors(nextRules),
        // Next names some files itself, and a stylesheet for the whole page is imported for its effect alone.
        "unicorn/filename-case": ["error", { case: "camelCase", ignore: ["^not-found\\.tsx$"] }],
        "import/no-unassigned-import": ["error", { allow: ["**/*.css"] }],
        "react/function-component-definition": ["error", { namedComponents: "function-declaration" }],
      },
    },
    {
      // The training math is pure and portable: the Swift port runs the same fixtures, so it uses no package and
      // no Node API, only its own files.
      files: ["packages/training/src/**/*.ts"],
      rules: {
        "no-restricted-imports": restrictImports(
          [
            "^[^.]",
            "packages/training/src/ imports only its own files: no packages and no Node APIs, so the Swift port can match it.",
          ],
          NO_TESTS,
        ),
      },
    },
    {
      // The API's entry files and the contract package: no tests or fixtures either.
      files: ["apps/api/src/*.ts", "packages/schema/src/**/*.ts"],
      rules: { "no-restricted-imports": restrictImports(NO_TESTS) },
    },
    {
      // Product code reads its environment once, through config/, and reaches the network only through a
      // client module per external service (RFC 0004, part 2). Tests, scripts and config/ are not product code.
      files: [
        "apps/api/src/*.ts",
        "apps/api/src/{http,mcp,services,db}/**/*.ts",
        "apps/marketing/src/**/*.{ts,tsx}",
        "packages/*/src/**/*.ts",
      ],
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
      // The sign-in client modules: Supabase Auth's signing keys and consent endpoints (RFC 0010, part 4),
      // and Apple's token and revoke endpoints, which end a Sign in with Apple grant on Delete account.
      // The marketing site's one call to Topset's own API, which keeps the email list.
      files: [
        "apps/api/src/services/supabaseAuth.ts",
        "apps/api/src/services/appleSignIn.ts",
        "apps/marketing/src/parts/joinList.ts",
      ],
      rules: { "no-restricted-globals": "off" },
    },
    {
      // Times each query for the request's log line. postgres.js sends a query when its own `then` is called,
      // so wrapping that method is the one place that sees both ends without sending it early.
      files: ["apps/api/src/db/preparedStatements.ts"],
      rules: { "unicorn/no-thenable": "off" },
    },
    {
      // The MCP SDK's server is not an EventTarget: `onerror` is its only hook for a message it refused.
      files: ["apps/api/src/mcp/server.ts"],
      rules: { "unicorn/prefer-add-event-listener": "off" },
    },
    {
      // Drizzle Kit, Oxlint, the Railway CLI and Next.js load these files by their default export.
      files: [
        "apps/api/drizzle.config.ts",
        "scripts/src/lint/plugin.ts",
        ".railway/railway.ts",
        "apps/marketing/next.config.ts",
        "apps/marketing/src/app/**/*.tsx",
        "apps/marketing/src/app/sitemap.ts",
      ],
      rules: { "import/no-default-export": "off" },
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
