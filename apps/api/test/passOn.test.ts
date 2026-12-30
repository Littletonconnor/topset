// The live server's answers must be ones the app believes: without the request
// header the phone reads every answer as no connection, and nobody signs in.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { REQUEST_REF_HEADER } from "../src/http/requestLog.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { passOn } from "./passOn.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const REF = "3f1f9a52-8c1f-4b55-9f7c-2f5f0c7f1a12";
let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("the live server between the phone and the API", () => {
  it("hands back the header the app believes an answer by, refusals included", async () => {
    const request = { method: "GET", url: "/v1/me", headers: { [REQUEST_REF_HEADER.toLowerCase()]: REF } };
    const answer = await passOn(request, Buffer.alloc(0), served.url);
    expect(answer.status).toBe(401);
    expect(answer.headers[REQUEST_REF_HEADER.toLowerCase()]).toBe(REF);
    expect(answer.headers["content-type"]).toContain("application/json");
  });
});
