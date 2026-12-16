// /v1/me, /v1/settings, /v1/gyms and /v1/connections: who the lifter is and
// how the app is set up, sent from the phone so their AI reads the same week,
// limits, gym and progression rule; and deleting their data or account.
// Thin: parse, call a service.
import { Hono } from "hono";
import { AppleRevoke, AthleteProfile, GymSpec, SettingsSpec } from "@topset/schema/athlete.ts";
import { ConnectionPreferences } from "@topset/schema/connectionPreferences.ts";
import { ConnectionID, GymID } from "@topset/schema/ids.ts";
import { getAthlete, saveAthlete } from "../services/athletes.ts";
import { SignInNotRemoved, deleteAccount, deleteTrainingData } from "../services/deleteAccount.ts";
import { listConnections, revokeConnection, setConnectionPreferences } from "../services/connectionPreferences.ts";
import { deleteGym, listGyms, saveGym } from "../services/gyms.ts";
import { getSettings, saveSettings } from "../services/settings.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";

const body = async (c: { req: { json: () => Promise<unknown> } }): Promise<unknown> => c.req.json().catch(() => null);

export function meRoutes(options: Pick<HttpOptions, "deps" | "logger" | "removeSignIn" | "revokeApple" | "signIn">) {
  const { deps, logger, removeSignIn, revokeApple, signIn } = options;
  return new Hono<HttpEnv>()
    .get("/", async (c) => {
      const athlete = await getAthlete(deps, c.get("caller"));
      return athlete === null ? c.json({ error: "not_found" }, 404) : c.json(athlete);
    })
    .put("/", lifterOnly, async (c) => {
      const profile = AthleteProfile.safeParse(await body(c));
      if (!profile.success) {
        return c.json({ error: "invalid_input", message: "Send a whole AthleteProfile." }, 400);
      }
      await saveAthlete(deps, c.get("caller"), profile.data);
      return c.body(null, 204);
    })
    .delete("/", lifterOnly, async (c) => {
      try {
        await deleteAccount(deps, c.get("caller"), removeSignIn);
      } catch (error) {
        if (!(error instanceof SignInNotRemoved)) {
          throw error;
        }
        // The rows are gone; only the sign-in is left, and the app sends the delete again.
        logger.log("error", "sign-in not removed", { route: "/v1/me", err: error });
        return c.json({ error: "sign_in_not_removed", message: "Your data is deleted. Try again to finish." }, 502);
      }
      if (signIn.mode === "supabase" && removeSignIn === undefined) {
        // The rows are gone, but without SUPABASE_SECRET_KEY the Supabase user stays.
        logger.log("warn", "sign-in kept", { route: "/v1/me", reason: "no_secret_key" });
      }
      return c.body(null, 204);
    })
    .post("/apple-revoke", lifterOnly, async (c) => {
      const request = AppleRevoke.safeParse(await body(c));
      if (!request.success) {
        return c.json({ error: "invalid_input", message: "Send authorization_code from Sign in with Apple." }, 400);
      }
      if (revokeApple === undefined) {
        logger.log("warn", "apple grant kept", { route: "/v1/me/apple-revoke", reason: "no_apple_key" });
        return c.body(null, 204);
      }
      try {
        await revokeApple(request.data.authorization_code);
      } catch (error) {
        logger.log("error", "apple grant not revoked", { route: "/v1/me/apple-revoke", err: error });
        return c.json(
          { error: "apple_refused", message: "Apple didn't end the sign-in. Delete the account anyway." },
          502,
        );
      }
      return c.body(null, 204);
    })
    .delete("/data", lifterOnly, async (c) => {
      await deleteTrainingData(deps, c.get("caller"));
      return c.body(null, 204);
    });
}

export function settingsRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => {
      const settings = await getSettings(deps, c.get("caller"));
      return settings === null ? c.json({ error: "not_found" }, 404) : c.json(settings);
    })
    .put("/", async (c) => {
      const spec = SettingsSpec.safeParse(await body(c));
      if (!spec.success) {
        return c.json({ error: "invalid_input", message: "Send a whole SettingsSpec." }, 400);
      }
      await saveSettings(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    });
}

export function gymRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json({ gyms: await listGyms(deps, c.get("caller")) }))
    .put("/:id", async (c) => {
      const spec = GymSpec.safeParse(await body(c));
      if (!spec.success || spec.data.id !== c.req.param("id")) {
        return c.json({ error: "invalid_input", message: "Send a whole GymSpec whose id matches the path." }, 400);
      }
      await saveGym(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    })
    .delete("/:id", async (c) => {
      const id = GymID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteGym(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}

export function connectionRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json({ connections: await listConnections(deps, c.get("caller")) }))
    .put("/:id/preferences", async (c) => {
      const preferences = ConnectionPreferences.safeParse(await body(c));
      if (!preferences.success) {
        return c.json({ error: "invalid_input", message: "Send all three switches." }, 400);
      }
      const id = ConnectionID.safeParse(c.req.param("id"));
      const connection = id.success
        ? await setConnectionPreferences(deps, c.get("caller"), { id: id.data, preferences: preferences.data })
        : null;
      return connection === null ? c.json({ error: "not_found" }, 404) : c.json(connection);
    })
    .delete("/:id", async (c) => {
      const id = ConnectionID.safeParse(c.req.param("id"));
      const revoked = id.success && (await revokeConnection(deps, c.get("caller"), id.data));
      return revoked ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}
