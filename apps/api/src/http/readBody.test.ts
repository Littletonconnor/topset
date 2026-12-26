import { Hono } from "hono";
import { describe, expect, it } from "vitest";
import { z } from "zod";
import { readBody } from "./readBody.ts";

const Note = z.object({ note: z.string(), sets: z.array(z.object({ reps: z.number(), note: z.string().nullable() })) });

const app = new Hono().post("/", async (c) => {
  const body = await readBody(c, Note);
  return body.success ? c.json(body.data) : c.json({ error: "invalid_input" }, 400);
});

const post = async (body: string) => app.request("/", { method: "POST", body });

describe("reading a request's body", () => {
  it("drops the invisible NUL a pasted note can carry, which Postgres can't store", async () => {
    const sent = { note: "Felt\0 good", sets: [{ reps: 8, note: "\0Seat 4" }] };
    const answer = await post(JSON.stringify(sent));
    expect(await answer.json()).toEqual({ note: "Felt good", sets: [{ reps: 8, note: "Seat 4" }] });
  });

  it("keeps every other character as it was sent", async () => {
    const sent = { note: "Größe 2, 5 kg 💪\n\tnext line", sets: [{ reps: 8, note: null }] };
    expect(await (await post(JSON.stringify(sent))).json()).toEqual(sent);
  });

  it("refuses a body cut short", async () => {
    expect((await post('{"note":"Fel')).status).toBe(400);
  });
});
