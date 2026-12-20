import { describe, expect, it } from "vitest";
import { directoryChallengeRoutes } from "./directoryChallenge.ts";

describe("ChatGPT's domain check", () => {
  it("answers with the token alone, as plain text", async () => {
    const response = await directoryChallengeRoutes("abc123-token.x").request("/.well-known/openai-apps-challenge");
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain("text/plain");
    expect(await response.text()).toBe("abc123-token.x");
  });

  it("answers 404 until the token is set", async () => {
    const response = await directoryChallengeRoutes(undefined).request("/.well-known/openai-apps-challenge");
    expect(response.status).toBe(404);
  });
});
