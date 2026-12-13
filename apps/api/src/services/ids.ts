// New ids: a prefix plus a ULID, "ses_01JEB2W9K1C4F8T0V3M6Q7Z2HD", the shape
// @topset/schema's typed ids parse. Time first, so ids sort by creation.
import { randomBytes } from "node:crypto";

const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

/** `value` in Crockford base32, left-padded with zeros to `length` characters. */
export function encodeBase32(value: bigint, length: number): string {
  let out = "";
  let rest = value;
  for (let i = 0; i < length; i += 1) {
    out = `${ALPHABET[Number(rest % 32n)] ?? "0"}${out}`;
    rest /= 32n;
  }
  return out;
}

/** The number a Crockford base32 string spells, or null when it has a character outside the alphabet. */
export function decodeBase32(text: string): bigint | null {
  let value = 0n;
  for (const char of text) {
    const digit = ALPHABET.indexOf(char);
    if (digit < 0) {
      return null;
    }
    value = value * 32n + BigInt(digit);
  }
  return value;
}

/** 48 bits of milliseconds and 80 random bits, in Crockford base32. */
export function ulid(now: number = Date.now(), random: Uint8Array = randomBytes(10)): string {
  const entropy = [...random].reduce((acc, byte) => (acc << 8n) | BigInt(byte), 0n);
  return `${encodeBase32(BigInt(now), 10)}${encodeBase32(entropy, 16)}`;
}

/** A new id of one typed-id schema, such as `newId("not", NoteID)`. Parsing it brands it. */
export function newId<Id>(prefix: string, schema: { readonly parse: (value: unknown) => Id }): Id {
  return schema.parse(`${prefix}_${ulid()}`);
}
