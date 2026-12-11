import { describe, expect, it } from "vitest";
import { Bridge, PROTOCOL_VERSION } from "./bridge.ts";
import type { BridgeHandlers, Port } from "./bridge.ts";

type Message = Record<string, unknown>;

function fakeHost() {
  const sent: Message[] = [];
  let deliver: ((data: unknown) => void) | null = null;
  const port: Port = {
    post: (message) => {
      sent.push(message);
    },
    listen: (handler) => {
      deliver = handler;
    },
  };
  const seen: { results: Message[]; cancelled: (string | null)[]; contexts: unknown[] } = {
    results: [],
    cancelled: [],
    contexts: [],
  };
  const handlers: BridgeHandlers = {
    toolResult: (result) => {
      seen.results.push(result);
    },
    toolCancelled: (reason) => {
      seen.cancelled.push(reason);
    },
    hostContext: (context) => {
      seen.contexts.push(context);
    },
  };
  const bridge = new Bridge(port, handlers);
  return { bridge, sent, seen, send: (message: Message) => deliver?.({ jsonrpc: "2.0", ...message }) };
}

describe("Bridge", () => {
  it("opens with ui/initialize, then confirms with ui/notifications/initialized", async () => {
    const host = fakeHost();
    const connected = host.bridge.connect();
    expect(host.sent[0]).toMatchObject({
      jsonrpc: "2.0",
      id: 1,
      method: "ui/initialize",
      params: { protocolVersion: PROTOCOL_VERSION, appCapabilities: { availableDisplayModes: ["inline"] } },
    });
    host.send({
      id: 1,
      result: {
        protocolVersion: PROTOCOL_VERSION,
        hostCapabilities: { openLinks: {} },
        hostContext: { theme: "dark", locale: "en-GB", platform: "web" },
      },
    });
    await expect(connected).resolves.toEqual({ context: { theme: "dark", locale: "en-GB" }, canOpenLinks: true });
    expect(host.sent[1]).toEqual({ jsonrpc: "2.0", method: "ui/notifications/initialized", params: {} });
  });

  it("hands tool results, cancellations and context changes to the app", () => {
    const host = fakeHost();
    host.send({ method: "ui/notifications/tool-result", params: { structuredContent: { a: 1 } } });
    host.send({ method: "ui/notifications/tool-cancelled", params: { reason: "user" } });
    host.send({ method: "ui/notifications/host-context-changed", params: { theme: "light", displayMode: "inline" } });
    expect(host.seen.results).toEqual([{ structuredContent: { a: 1 } }]);
    expect(host.seen.cancelled).toEqual(["user"]);
    expect(host.seen.contexts).toEqual([{ theme: "light" }]);
  });

  it("answers teardown and ping, and refuses requests it does not know", () => {
    const host = fakeHost();
    host.send({ id: "t1", method: "ui/resource-teardown", params: { reason: "closed" } });
    host.send({ id: 7, method: "ping" });
    host.send({ id: 8, method: "tools/list" });
    expect(host.sent).toEqual([
      { jsonrpc: "2.0", id: "t1", result: {} },
      { jsonrpc: "2.0", id: 7, result: {} },
      { jsonrpc: "2.0", id: 8, error: { code: -32_601, message: "Method not found: tools/list" } },
    ]);
  });

  it("rejects a request the host refuses", async () => {
    const host = fakeHost();
    const opening = host.bridge.openLink("topset://reports/rpt_1");
    expect(host.sent[0]).toMatchObject({ method: "ui/open-link", params: { url: "topset://reports/rpt_1" } });
    host.send({ id: 1, error: { code: -32_000, message: "Link opening denied by user" } });
    await expect(opening).rejects.toThrow("Link opening denied by user");
  });

  it("ignores messages that are not JSON-RPC 2.0", () => {
    const host = fakeHost();
    host.send({ jsonrpc: "1.0", method: "ui/notifications/tool-result", params: {} });
    expect(host.seen.results).toEqual([]);
  });
});

describe("Bridge capabilities", () => {
  it("reports a host that cannot open links", async () => {
    const host = fakeHost();
    const connected = host.bridge.connect();
    host.send({ id: 1, result: { protocolVersion: PROTOCOL_VERSION, hostCapabilities: {}, hostContext: {} } });
    await expect(connected).resolves.toEqual({ context: {}, canOpenLinks: false });
  });
});
