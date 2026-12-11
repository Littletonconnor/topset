import { expect, test } from "vitest";
import { applyEdit, camel, fileStem, pascal, snake } from "./scaffold.ts";

test("converts names between the repository's cases", () => {
  expect([camel("get_training_summary"), pascal("get_training_summary"), fileStem("get_training_summary")]).toEqual([
    "getTrainingSummary",
    "GetTrainingSummary",
    "getTrainingSummary",
  ]);
  expect([fileStem("BodyMetric"), snake("BodyMetric")]).toEqual(["bodyMetric", "body_metric"]);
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

test("replaces text that appears exactly once", () => {
  expect(applyEdit("const A = [1];", { path: "f.ts", replace: "= [", text: "= [0, " })).toBe("const A = [0, 1];");
  expect(() => applyEdit("a a", { path: "f.ts", replace: "a", text: "b" })).toThrow("exactly once");
});
