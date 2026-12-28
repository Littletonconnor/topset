// A JPEG the phone sends as base64: checked, and named by its bytes.
import { createHash } from "node:crypto";
import { PHOTO_MAX_BYTES } from "@topset/schema/friendPhotos.ts";
import type { PhotoSpec } from "@topset/schema/friendPhotos.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

/** How every JPEG file starts: the bytes FF D8 FF. */
const JPEG_START = Buffer.from("/9j/", "base64");

/** The picture's bytes and its version, made from them. */
export interface Jpeg {
  readonly jpeg: Buffer;
  readonly version: string;
}

/** The picture in `spec`, or why it can't be kept. */
export function readJpeg(spec: PhotoSpec): Jpeg | Failure {
  const jpeg = Buffer.from(spec.jpeg_base64, "base64");
  if (jpeg.length > PHOTO_MAX_BYTES || !jpeg.subarray(0, JPEG_START.length).equals(JPEG_START)) {
    return failure("invalid_input", {
      message: "That isn't a photo Topset can show.",
      fix: "Send a JPEG of at most 200 KB.",
    });
  }
  return { jpeg, version: createHash("sha256").update(jpeg).digest("hex").slice(0, 16) };
}
