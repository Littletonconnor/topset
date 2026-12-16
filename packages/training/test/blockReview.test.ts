import { describe, expect, test } from "vitest";
import { blockReview } from "../src/blockReview.ts";
import type { BlockReviewInput, NextBlock } from "../src/blockReview.ts";
import { fixture } from "./loadFixture.ts";

interface BlockReviewCase {
  readonly name: string;
  readonly input: BlockReviewInput;
  readonly expected: NextBlock;
}

const doc = fixture("block-review") as { readonly block_review: readonly BlockReviewCase[] };

describe("block-review.json", () => {
  test("has cases", () => {
    expect(doc.block_review.length).toBeGreaterThan(5);
  });
  test.each(doc.block_review)("$name", (c) => {
    expect(blockReview(c.input)).toEqual(c.expected);
  });
});
