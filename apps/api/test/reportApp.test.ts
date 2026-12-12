// The report MCP App over real HTTP: listed as a resource, and read back as
// one self-contained MCP Apps document.
import { REPORT_MIME, REPORT_URI } from "@topset/report-app/resource.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const auth = { authorization: `Bearer ${devToken(athlete.id)}` };

const Read = z.object({
  result: z.object({
    contents: z.array(
      z.object({
        uri: z.string(),
        mimeType: z.string(),
        text: z.string(),
        _meta: z.object({
          ui: z.object({
            csp: z.record(z.string(), z.array(z.string())),
            prefersBorder: z.boolean(),
            domain: z.string(),
          }),
        }),
      }),
    ),
  }),
});
const Listed = z.object({
  result: z.object({ resources: z.array(z.object({ uri: z.string(), mimeType: z.string() })) }),
});

async function call(method: string, params: Record<string, unknown>): Promise<unknown> {
  const response = await fetch(`${served.url}/v1`, {
    method: "POST",
    headers: { ...auth, "content-type": "application/json", accept: "application/json, text/event-stream" },
    body: JSON.stringify({ jsonrpc: "2.0", id: 1, method, params }),
  });
  expect(response.status).toBe(200);
  return response.json();
}

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("ui://topset/report", () => {
  it("is listed with the MCP Apps MIME type", async () => {
    const listed = Listed.parse(await call("resources/list", {}));
    expect(listed.result.resources).toContainEqual(expect.objectContaining({ uri: REPORT_URI, mimeType: REPORT_MIME }));
  });

  it("reads back as one HTML document that loads nothing from elsewhere", async () => {
    const [content] = Read.parse(await call("resources/read", { uri: REPORT_URI })).result.contents;
    expect(content?.mimeType).toBe("text/html;profile=mcp-app");
    expect(content?.text.startsWith("<!doctype html>")).toBe(true);
    expect(content?.text).not.toMatch(/\b(src|href)=["']?https?:/);
    expect(content).toMatchObject({
      _meta: { ui: { csp: { connectDomains: [], resourceDomains: [] }, prefersBorder: false } },
    });
  });

  it("names Topset's own domain, which ChatGPT needs to list the app and handle its links", async () => {
    const [content] = Read.parse(await call("resources/read", { uri: REPORT_URI })).result.contents;
    expect(content).toMatchObject({ _meta: { ui: { domain: "https://mcp.gettopset.app" } } });
  });
});
