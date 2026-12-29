// What a visitor is told follows what the API answered, and the address goes nowhere but its body.
import { expect, it } from "vitest";
import { joinList } from "../src/parts/joinList.ts";

const answering = (status: number) => () => Promise.resolve(new Response(null, { status }));
const offline = () => Promise.reject(new TypeError("Failed to fetch"));

it.each([
  [204, "joined"],
  [400, "invalid"],
  [429, "busy"],
  [500, "failed"],
])("an answer of %i means %s", async (status, result) => {
  expect(await joinList("sam@example.com", "", answering(status))).toBe(result);
});

it("says it failed when there is no connection", async () => {
  expect(await joinList("sam@example.com", "", offline)).toBe("failed");
});

async function sent(search: string): Promise<{ readonly url: string; readonly body: unknown }> {
  const calls: Request[] = [];
  await joinList("sam@example.com", search, (input, init) => {
    calls.push(new Request(input, init));
    return Promise.resolve(new Response(null, { status: 204 }));
  });
  const [call] = calls;
  return { url: call?.url ?? "", body: await call?.json() };
}

it("sends where the visitor came from when the link says", async () => {
  expect(await sent("?from=tiktok&utm_source=x")).toEqual({
    url: "https://mcp.gettopset.app/early-access",
    body: { email: "sam@example.com", from: "tiktok" },
  });
});

it("sends the address alone when it doesn't", async () => {
  expect(await sent("")).toHaveProperty("body", { email: "sam@example.com" });
});
