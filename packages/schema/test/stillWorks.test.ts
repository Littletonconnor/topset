// An app already on phones keeps working with today's API. fixtures/releasedApi/
// holds openapi.json as it stood when each app version shipped; never edit one.
import { readdirSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { ApiDocument } from "../src/apiDocument.ts";
import { breaks } from "../src/stillWorks.ts";

const ROOT = new URL("../", import.meta.url).pathname;
const read = (path: string) => ApiDocument.parse(JSON.parse(readFileSync(`${ROOT}${path}`, "utf8")));
const released = readdirSync(`${ROOT}fixtures/releasedApi`).map((file) => file.replace(".json", ""));

describe("apps already on phones", () => {
  test.each(released)("version %s works with today's API", (version) => {
    expect(breaks(read(`fixtures/releasedApi/${version}.json`), read("openapi.json"))).toEqual([]);
  });

  test("the version being built has its API kept", () => {
    const project = readFileSync(`${ROOT}../../apps/ios/Topset.xcodeproj/project.pbxproj`, "utf8");
    const versions = [...project.matchAll(/MARKETING_VERSION = ([\d.]+);/g)].map(([, version]) => version);
    expect(released).toEqual(expect.arrayContaining(versions));
  });
});

interface Contract {
  readonly answer?: object;
  readonly request?: object;
  readonly parameters?: object[];
}

const json = (schema: object) => ({ content: { "application/json": { schema } } });
const object = (properties: object, required: string[] = Object.keys(properties)) => ({
  type: "object",
  properties,
  required,
  additionalProperties: false,
});
const text = { type: "string" };

const api = ({ answer = object({}), request = object({}), parameters = [] }: Contract) =>
  ApiDocument.parse({
    paths: {
      "/v1/lifts": {
        post: { operationId: "lift", parameters, requestBody: json(request), responses: { "200": json(answer) } },
      },
    },
    components: {
      schemas: {
        Challenges: object({ running: { type: "array", items: { $ref: "#/components/schemas/Challenge" } } }),
        Challenge: answer,
      },
    },
  });
const found = (was: Contract, now: Contract) => breaks(api(was), api(now));

const kind = (...values: string[]) => ({ answer: object({ kind: { type: "string", enum: values } }) });
const forms = (...types: string[]) => ({ answer: object({ goal: { anyOf: types.map((type) => ({ type })) } }) });
const challenge = (properties: object) => {
  const doc = api({ answer: object(properties) });
  const answer = json({ $ref: "#/components/schemas/Challenges" });
  const paths = { "/v1/challenges": { get: { operationId: "all", parameters: [], responses: { "200": answer } } } };
  return { ...doc, paths };
};

describe("what breaks an app on a phone", () => {
  test("a call that is gone", () => {
    expect(breaks(api({}), { ...api({}), paths: {} })).toEqual(["POST /v1/lifts: gone"]);
  });

  test("an answer that loses a field, can leave it out, or changes what it is", () => {
    const was = { answer: object({ name: text }) };
    expect(found(was, { answer: object({}) })).toEqual(["POST /v1/lifts: answer.name can be missing"]);
    expect(found(was, { answer: object({ name: text }, []) })).toHaveLength(1);
    expect(found(was, { answer: object({ name: { type: ["string", "null"] } }) })).toEqual([
      "POST /v1/lifts: answer.name changed from string to null or string",
    ]);
  });

  test("a value or a form it has never heard of", () => {
    expect(found(kind("week"), kind("week", "handstand"))).toEqual(['POST /v1/lifts: answer.kind can be "handstand"']);
    expect(found(forms("string"), forms("string", "number"))).toEqual(["POST /v1/lifts: answer.goal has a new form"]);
  });

  test("a request that needs more, or no longer takes what it sends", () => {
    expect(found({}, { request: object({ unit: text }) })).toEqual(["POST /v1/lifts: body.unit can be missing"]);
    expect(found({ request: object({ unit: text }) }, {})).toEqual(["POST /v1/lifts: body.unit is no longer taken"]);
    expect(found({}, { parameters: [{ name: "day", required: true }] })).toEqual([
      "POST /v1/lifts: day is now required",
    ]);
  });
});

describe("what an app on a phone takes in its stride", () => {
  test("a new field in an answer, and one a request may send", () => {
    expect(found({}, { answer: object({ note: text }), request: object({ note: text }, []) })).toEqual([]);
  });

  test("a new kind in a list whose new items it skips, but not a field gone from one it knows", () => {
    const week = { kind: { type: "string", enum: ["week"] } };
    const more = { kind: { type: "string", enum: ["week", "handstand"] } };
    expect(breaks(challenge(week), challenge(more))).toEqual([]);
    expect(breaks(challenge({ ...week, id: text }), challenge(week))).toEqual([
      "GET /v1/challenges: Challenge.id can be missing",
    ]);
  });
});
