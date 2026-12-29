// The QR code on a link's page, held to one another encoder drew: every module
// of a friend link's code at version 3, error correction M and mask 0.
import { createHash } from "node:crypto";
import { expect, it } from "vitest";
import { qrRows, qrSvg } from "./qrCode.ts";

const LINK = "https://mcp.gettopset.app/f/K7M2QX9V4T";

it("draws the same code as a QR library", () => {
  const rows = qrRows(LINK).map((row) => row.map((dark) => (dark ? "1" : "0")).join(""));
  expect(rows[0]).toBe("11111110001000011011001111111");
  expect(createHash("sha256").update(rows.join("\n")).digest("hex")).toBe(
    "8b37b87c31ca7b4b9b7d8974107ae89a8a2a21814b98bf8056e8c52c358c31b8",
  );
});

it("draws one square for each dark module", () => {
  const dark = qrRows(LINK).flat().filter(Boolean).length;
  expect(qrSvg(LINK).match(/h1v1h-1z/g)).toHaveLength(dark);
});

it("refuses a link too long for its size, rather than draw one no camera reads", () => {
  expect(() => qrRows(`${LINK}?from=x`)).toThrow("larger QR code");
});
