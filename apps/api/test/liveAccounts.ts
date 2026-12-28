// Stands in for Supabase Auth in front of the real API, for the UI tests that
// sign in: any email gets an account and any 6 digits are its code. One phone's
// session can be ended from outside, as Supabase does when it is revoked.
import { randomUUID } from "node:crypto";

export interface LiveUser {
  readonly id: string;
  readonly email: string;
}

export interface AuthAnswer {
  readonly status: number;
  readonly body: unknown;
}

/** What a refused refresh token gets, which the phone reads as signed out. */
const ENDED: AuthAnswer = { status: 400, body: { error_code: "refresh_token_not_found", msg: "Session ended" } };

export class LiveAccounts {
  private readonly users = new Map<string, LiveUser>();
  /** Live tokens, access and refresh, by whose they are. */
  private readonly tokens = new Map<string, LiveUser>();
  private readonly now: () => Date;
  /** Who signed in last. */
  latest: LiveUser | null = null;

  constructor(now: () => Date) {
    this.now = now;
  }

  /** The account an email has, made the first time it is asked for. */
  user(email: string): LiveUser {
    const known = this.users.get(email);
    if (known !== undefined) {
      return known;
    }
    const made = { id: randomUUID(), email };
    this.users.set(email, made);
    return made;
  }

  /** Every session of an account stops working, on every phone. */
  end(email: string): void {
    for (const [token, user] of this.tokens) {
      if (user.email === email) {
        this.tokens.delete(token);
      }
    }
  }

  claims(token: string): { sub: string; clientId: null; email: string } | null {
    const user = this.tokens.get(token);
    return user === undefined ? null : { sub: user.id, clientId: null, email: user.email };
  }

  /** Supabase Auth's answer to a request, or null for a path that isn't its own. */
  answer(path: string, body: Buffer): AuthAnswer | null {
    switch (path) {
      case "/auth/v1/otp":
      case "/auth/v1/logout": {
        return { status: 200, body: {} };
      }
      case "/auth/v1/verify": {
        const { email } = JSON.parse(body.toString("utf8")) as { email: string };
        return { status: 200, body: this.session(this.user(email)) };
      }
      case "/auth/v1/token": {
        const { refresh_token: refresh } = JSON.parse(body.toString("utf8")) as { refresh_token: string };
        const user = this.tokens.get(refresh);
        return user === undefined ? ENDED : { status: 200, body: this.session(user) };
      }
      default: {
        return null;
      }
    }
  }

  private session(user: LiveUser) {
    this.latest = user;
    const [access, refresh] = [`access.${randomUUID()}`, `refresh.${randomUUID()}`];
    this.tokens.set(access, user);
    this.tokens.set(refresh, user);
    return {
      access_token: access,
      refresh_token: refresh,
      expires_in: 3600,
      expires_at: Math.floor(this.now().getTime() / 1000) + 3600,
      user: { id: user.id, email: user.email },
    };
  }
}
