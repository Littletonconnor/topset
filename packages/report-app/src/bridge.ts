// The View side of the MCP Apps bridge (SEP-1865, protocol 2026-01-26):
// JSON-RPC 2.0 over postMessage with the chat app that hosts the iframe.
// Only the messages this report uses are spoken; the official SDK would add
// about 130 KB gzipped for the same handshake.

export const PROTOCOL_VERSION = "2026-01-26";
const APP_INFO = { name: "topset-report", version: "1.0.0" };

/** Where messages go and come from: window.parent in the iframe, a fake in tests. */
export interface Port {
  post: (message: Record<string, unknown>) => void;
  listen: (handler: (data: unknown) => void) => void;
}

export interface HostContext {
  theme: "light" | "dark" | null;
  locale: string | null;
}

export interface BridgeHandlers {
  /** A CallToolResult: content, structuredContent, isError. */
  toolResult: (result: Record<string, unknown>) => void;
  toolCancelled: (reason: string | null) => void;
  /** Only the fields the host sent; merge them into what you have. */
  hostContext: (context: Partial<HostContext>) => void;
}

interface Pending {
  resolve: (result: unknown) => void;
  reject: (error: Error) => void;
}

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/** Reads the fields this app uses from a host context, ignoring the rest. */
export function readHostContext(value: unknown): Partial<HostContext> {
  if (!isRecord(value)) {
    return {};
  }
  const context: Partial<HostContext> = {};
  if (value.theme === "light" || value.theme === "dark") {
    context.theme = value.theme;
  }
  if (typeof value.locale === "string") {
    context.locale = value.locale;
  }
  return context;
}

export class Bridge {
  private readonly port: Port;
  private readonly handlers: BridgeHandlers;
  private readonly pending = new Map<number, Pending>();
  private nextId = 1;

  constructor(port: Port, handlers: BridgeHandlers) {
    this.port = port;
    this.handlers = handlers;
    port.listen((data) => {
      this.receive(data);
    });
  }

  /** The handshake: ui/initialize, then ui/notifications/initialized. Returns what the host told us. */
  async connect(): Promise<{ context: Partial<HostContext>; canOpenLinks: boolean }> {
    const result = await this.request("ui/initialize", {
      appInfo: APP_INFO,
      appCapabilities: { availableDisplayModes: ["inline"] },
      protocolVersion: PROTOCOL_VERSION,
    });
    this.notify("ui/notifications/initialized", {});
    if (!isRecord(result)) {
      return { context: {}, canOpenLinks: false };
    }
    const capabilities = result.hostCapabilities;
    return {
      context: readHostContext(result.hostContext),
      canOpenLinks: isRecord(capabilities) && isRecord(capabilities.openLinks),
    };
  }

  async openLink(url: string): Promise<void> {
    await this.request("ui/open-link", { url });
  }

  sizeChanged(width: number, height: number): void {
    this.notify("ui/notifications/size-changed", { width, height });
  }

  request(method: string, params: Record<string, unknown>): Promise<unknown> {
    const id = this.nextId;
    this.nextId += 1;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.port.post({ jsonrpc: "2.0", id, method, params });
    });
  }

  notify(method: string, params: Record<string, unknown>): void {
    this.port.post({ jsonrpc: "2.0", method, params });
  }

  private receive(data: unknown): void {
    if (!isRecord(data) || data.jsonrpc !== "2.0") {
      return;
    }
    const method = data.method;
    const id = data.id;
    if (typeof method !== "string") {
      if (typeof id === "number") {
        this.settle(id, data);
      }
      return;
    }
    if (typeof id === "number" || typeof id === "string") {
      this.answer(id, method);
    } else {
      this.onNotification(method, data.params);
    }
  }

  private settle(id: number, data: Record<string, unknown>): void {
    const waiting = this.pending.get(id);
    if (waiting === undefined) {
      return;
    }
    this.pending.delete(id);
    const error = data.error;
    if (isRecord(error)) {
      waiting.reject(new Error(typeof error.message === "string" ? error.message : "Host refused the request"));
    } else {
      waiting.resolve(data.result);
    }
  }

  /** Requests from the host. Teardown and ping need only an empty result. */
  private answer(id: number | string, method: string): void {
    if (method === "ui/resource-teardown" || method === "ping") {
      this.port.post({ jsonrpc: "2.0", id, result: {} });
      return;
    }
    this.port.post({ jsonrpc: "2.0", id, error: { code: -32_601, message: `Method not found: ${method}` } });
  }

  private onNotification(method: string, params: unknown): void {
    if (method === "ui/notifications/tool-result" && isRecord(params)) {
      this.handlers.toolResult(params);
    } else if (method === "ui/notifications/tool-cancelled") {
      const reason = isRecord(params) && typeof params.reason === "string" ? params.reason : null;
      this.handlers.toolCancelled(reason);
    } else if (method === "ui/notifications/host-context-changed") {
      this.handlers.hostContext(readHostContext(params));
    }
  }
}
