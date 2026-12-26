import { describe, expect, it } from "vitest";
import { swiftCode } from "./swiftText.ts";

describe("swiftCode", () => {
  it("drops comments and keeps the lines", () => {
    expect(swiftCode("let a = 1 // see .b\n/* .c\n.d */let e = 2")).toBe("let a = 1 \n\nlet e = 2");
  });

  it("drops the words of a string and keeps the code inside it", () => {
    expect(swiftCode(String.raw`Text("https://a.b \(set.load) and \(name("x.y").z)")`)).toBe(
      'Text("" (set.load) (name("").z))',
    );
    expect(swiftCode('let a = """\n  .b "c"\n  """; d()')).toBe('let a = ""\n\n; d()');
    expect(swiftCode(String.raw`say("a \" .b"); .c`)).toBe('say(""); .c');
    expect(swiftCode('read(#"<a b="1"/>"#)')).toBe('read("")');
  });
});
