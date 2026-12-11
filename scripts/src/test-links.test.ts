import { expect, test } from "vitest";
import { checkTestRfcLinks } from "./test-links.ts";

const rfc = (number: string) => `RFC ${number}`;

test("refuses a comment in a test that names an RFC", () => {
  const source = `// One athlete never reads another's rows (${rfc("0010")}).\nconst a = 1;\n`;
  expect(checkTestRfcLinks(["apps/api/test/isolation.test.ts"], () => source)).toEqual([
    {
      file: "apps/api/test/isolation.test.ts:1",
      message: "Tests stand alone. Say what this proves without naming an RFC.",
    },
  ]);
});

test("ignores code, strings, and files that are not tests", () => {
  const source = `expect(message).toBe("(${rfc("0002")})");\n`;
  expect(checkTestRfcLinks(["scripts/src/layers.test.ts"], () => source)).toEqual([]);
  expect(checkTestRfcLinks(["apps/api/src/server.ts"], () => `// ${rfc("0012")}`)).toEqual([]);
});
