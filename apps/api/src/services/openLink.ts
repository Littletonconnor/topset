// The https links Topset hands an AI app. Each opens the iPhone app on that
// screen once the app claims the domain, and otherwise a page with an "Open
// in Topset" button. Chats open https links where they may refuse topset://.

/** The API's public origin: where AI apps connect and where app links point. */
export const APP_ORIGIN = "https://mcp.gettopset.app";

/** What an app link can open, as the first part of its path. */
export const LINK_KINDS = ["proposals", "reports"] as const;
export type LinkKind = (typeof LINK_KINDS)[number];

/** https://mcp.gettopset.app/open/<kind>/<id> */
export const openLink = (kind: LinkKind, id: string): string => `${APP_ORIGIN}/open/${kind}/${id}`;

/** The topset:// link the iPhone app reads, for the same screen. */
export const schemeLink = (kind: LinkKind, id: string): string => `topset://${kind}/${id}`;

/** https://mcp.gettopset.app/p/<code>: the page of a program sent to a friend. */
export const programLink = (code: string): string => `${APP_ORIGIN}/p/${code}`;

/** https://mcp.gettopset.app/w/<code>: the page of a workout or PR a lifter sent. */
export const workoutLink = (code: string): string => `${APP_ORIGIN}/w/${code}`;
