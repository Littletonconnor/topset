// TestFlight builds are archived unsigned and signed by a script that lists
// each bundle's entitlements itself, so a key added only to the .entitlements
// file works in Xcode and is missing from every build a lifter installs. iOS
// then refuses the feature at run time. This check names the missing key.
import type { Problem } from "./problem.ts";

export const SIGNING_SCRIPT = "apps/ios/scripts/testflight.sh";

export interface SignedBundle {
  readonly file: string;
  /** How the script's call that signs this bundle starts. */
  readonly call: string;
}

export const SIGNED_BUNDLES: readonly SignedBundle[] = [
  { file: "apps/ios/Topset/Topset.entitlements", call: 'adhoc_sign "$app" ' },
  { file: "apps/ios/TopsetShare/TopsetShare.entitlements", call: 'adhoc_sign "$app/PlugIns/TopsetShare.appex" ' },
  {
    file: "apps/ios/TopsetWidgets/TopsetWidgets.entitlements",
    call: 'adhoc_sign "$app/PlugIns/TopsetWidgets.appex" ',
  },
  { file: "apps/ios/TopsetWatch/TopsetWatch.entitlements", call: 'adhoc_sign "$watch" ' },
];

const KEY = /<key>([^<]+)<\/key>/g;
/** A variable holding entitlements, such as healthkit="<key>…". */
const VARIABLE = /^(\w+)="(<key>.*)"$/gm;

function keysOf(text: string): string[] {
  return [...text.matchAll(KEY)].map(([, key = ""]) => key);
}

/** The entitlements the script signs a bundle with, or null when nothing signs it. */
function signedKeys(call: string, script: string): Set<string> | null {
  const start = script.indexOf(call);
  if (start === -1) {
    return null;
  }
  const after = script.slice(start + call.length);
  const end = after.search(/adhoc_sign|\}/);
  const args = end === -1 ? after : after.slice(0, end);
  const fromVariables = [...script.matchAll(VARIABLE)]
    .filter(([, name = ""]) => args.includes(`$${name}`))
    .flatMap((match) => keysOf(match[2] ?? ""));
  return new Set([...keysOf(args), ...fromVariables]);
}

export function checkSignedEntitlements({ file, call }: SignedBundle, entitlements: string, script: string): Problem[] {
  const signed = signedKeys(call, script);
  if (signed === null) {
    return [
      { file: SIGNING_SCRIPT, message: `nothing here signs the bundle ${file} belongs to (looked for ${call}).` },
    ];
  }
  return keysOf(entitlements)
    .filter((key) => !signed.has(key))
    .map((key) => ({
      file: SIGNING_SCRIPT,
      message: `signs without ${key}, which ${file} has, so the feature fails in every TestFlight build. Add it to that bundle's adhoc_sign call.`,
    }));
}
