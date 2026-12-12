// Connecting an AI: what Topset's consent page sends and gets back. An AI app
// signs the lifter in through Supabase, which sends the browser to this page;
// the lifter picks what the AI may do, and the API keeps that grant on the
// AI's connection before telling Supabase to issue the AI its tokens.
import { z } from "zod";
import { Scope } from "./audit.ts";

/** Supabase's id for one pending sign-in, from the consent page's query string. */
export const AuthorizationID = z
  .string()
  .min(1)
  .max(100)
  .regex(/^[\w-]+$/);

/** The AI asking, whether Topset could confirm which app it is, and whether the lifter still has to choose. */
export const ConsentDetails = z.object({
  /** "Claude". What the page and every attribution call it. */
  client_name: z.string().min(1).max(40),
  /**
   * True when Topset recognised the app by where it sends the lifter back.
   * False: the name is the one the app gave itself, and the page says so.
   */
  client_verified: z.boolean(),
  /** The lifter's sign-in email, so they can tell which account they are connecting. */
  email: z.string().nullable(),
  /** Set when this AI was already approved: the page sends the browser straight there. */
  redirect_url: z.url().nullable(),
  /** No Topset profile yet: the lifter sets up the app on their iPhone first. */
  needs_profile: z.boolean(),
});

/** The lifter's answer. training:read is always part of an approval: without it no tool works. */
export const ConsentDecision = z
  .object({
    authorization_id: AuthorizationID,
    approve: z.boolean(),
    scopes: z.array(Scope).max(Scope.options.length),
  })
  .strict()
  .refine((decision) => !decision.approve || decision.scopes.includes("training:read"), {
    message: "An approval includes training:read.",
    path: ["scopes"],
  });

/** Where the browser goes next: back to the AI app, with a code or an error. */
export const ConsentRedirect = z.object({ redirect_url: z.url() });

/**
 * Protected Resource Metadata (RFC 9728), served at /.well-known/oauth-protected-resource:
 * how an AI app learns that Topset's MCP server signs in through Supabase Auth.
 * No scopes are listed: Supabase knows only the OpenID ones, and Topset's own
 * are chosen on the consent page.
 */
export const ProtectedResourceMetadata = z.object({
  resource: z.url(),
  authorization_servers: z.array(z.url()).min(1),
  bearer_methods_supported: z.array(z.literal("header")),
  resource_name: z.string().min(1),
});

export type ConsentDetails = z.infer<typeof ConsentDetails>;
export type ConsentDecision = z.infer<typeof ConsentDecision>;
export type ConsentRedirect = z.infer<typeof ConsentRedirect>;
export type ProtectedResourceMetadata = z.infer<typeof ProtectedResourceMetadata>;
