import { expect, test } from "vitest";
import { applyEdit, camel, kebab, pascal } from "./scaffold.ts";

test("converts names between the repository's cases", () => {
  expect([camel("get_training_summary"), pascal("get_training_summary"), kebab("get_training_summary")]).toEqual([
    "getTrainingSummary",
    "GetTrainingSummary",
    "get-training-summary",
  ]);
  expect(kebab("BodyMetric")).toBe("body-metric");
});

test("adds a line above an anchor, after the imports, or at the end", () => {
  const source = 'import { a } from "./a.ts";\nimport {\n  b,\n} from "./b.ts";\n\nconst x = {\n  // marker\n};\n';
  expect(applyEdit(source, { path: "f.ts", before: "// marker", text: "  y: 1," })).toContain("  y: 1,\n  // marker");
  expect(applyEdit(source, { path: "f.ts", afterImports: true, text: 'import { c } from "./c.ts";' })).toContain(
    '} from "./b.ts";\nimport { c } from "./c.ts";\n',
  );
  expect(applyEdit("a\n\n", { path: "f.ts", atEnd: true, text: "b" })).toBe("a\nb\n");
  expect(() => applyEdit(source, { path: "f.ts", before: "// gone", text: "" })).toThrow('no line "// gone"');
});
