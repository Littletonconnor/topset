// The web pages a shared link opens have an "Open in Topset" button with a
// topset:// address. iOS opens the app for one only when the app's Info.plist
// claims the scheme; left out, the button does nothing and no build says so.
import type { Problem } from "./problem.ts";

export const APP_PLIST = "apps/ios/Topset/Info.plist";
export const URL_SCHEME = "topset";

const SCHEMES = /<key>CFBundleURLSchemes<\/key>\s*<array>([\s\S]*?)<\/array>/g;

export function checkUrlScheme(plist: string): Problem[] {
  const claimed = [...plist.matchAll(SCHEMES)].some(([, names = ""]) =>
    names.includes(`<string>${URL_SCHEME}</string>`),
  );
  return claimed
    ? []
    : [
        {
          file: APP_PLIST,
          message: `doesn't claim ${URL_SCHEME}://, so "Open in Topset" on a shared link does nothing. List ${URL_SCHEME} under CFBundleURLTypes, CFBundleURLSchemes.`,
        },
      ];
}
