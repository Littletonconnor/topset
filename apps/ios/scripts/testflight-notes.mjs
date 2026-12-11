#!/usr/bin/env node
// Waits for an uploaded build to finish processing in App Store Connect, then
// sets its TestFlight "What to Test" note, so the TestFlight app shows which
// pull request the build came from.
//
//   node scripts/testflight-notes.mjs <version> <build-number> <notes>
//
// Reads ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY (the .p8 text) from the
// environment. Node's own crypto signs the API token, so this needs no
// packages. Exits non-zero if the build fails processing or never appears.

import { createPrivateKey, sign } from "node:crypto";

const [version, buildNumber, notes] = process.argv.slice(2);
if (!version || !buildNumber || notes === undefined) {
  console.error("usage: testflight-notes.mjs <version> <build-number> <notes>");
  process.exit(64);
}
const { ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY } = process.env;
if (!ASC_KEY_ID || !ASC_ISSUER_ID || !ASC_PRIVATE_KEY) {
  console.error("testflight-notes: set ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY");
  process.exit(64);
}

const bundleId = "app.topset.Topset";
const api = "https://api.appstoreconnect.apple.com/v1";
const pollSeconds = 30;
const timeoutMinutes = 40;

const key = createPrivateKey(ASC_PRIVATE_KEY);
const base64url = (value) => Buffer.from(value).toString("base64url");

// An App Store Connect token is an ES256 JWT that lives at most 20 minutes.
function token() {
  const now = Math.floor(Date.now() / 1000);
  const header = base64url(JSON.stringify({ alg: "ES256", kid: ASC_KEY_ID, typ: "JWT" }));
  const payload = base64url(
    JSON.stringify({ iss: ASC_ISSUER_ID, iat: now, exp: now + 15 * 60, aud: "appstoreconnect-v1" }),
  );
  const signature = sign("sha256", Buffer.from(`${header}.${payload}`), { key, dsaEncoding: "ieee-p1363" });
  return `${header}.${payload}.${base64url(signature)}`;
}

async function call(method, path, body) {
  const response = await fetch(`${api}${path}`, {
    method,
    headers: { Authorization: `Bearer ${token()}`, "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  if (!response.ok) {
    throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
  }
  return response.json();
}

const sleep = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));

const apps = await call("GET", `/apps?filter[bundleId]=${bundleId}&limit=1`);
const appId = apps.data[0]?.id;
if (!appId) {
  throw new Error(`No App Store Connect app has the bundle ID ${bundleId}.`);
}

const query =
  `/builds?filter[app]=${appId}` +
  `&filter[version]=${encodeURIComponent(buildNumber)}` +
  `&filter[preReleaseVersion.version]=${encodeURIComponent(version)}&limit=1`;
const deadline = Date.now() + timeoutMinutes * 60 * 1000;
let build;
while (Date.now() < deadline) {
  build = (await call("GET", query)).data[0];
  const state = build?.attributes.processingState ?? "not listed yet";
  console.log(`testflight-notes: ${version} (${buildNumber}) is ${state}`);
  if (state === "VALID") break;
  if (state === "FAILED" || state === "INVALID") {
    throw new Error(`App Store Connect marked ${version} (${buildNumber}) ${state}.`);
  }
  await sleep(pollSeconds);
}
if (build?.attributes.processingState !== "VALID") {
  throw new Error(`${version} (${buildNumber}) did not finish processing in ${timeoutMinutes} minutes.`);
}

// One note per language; the app's primary language is English (U.S.).
const whatsNew = notes.slice(0, 4000);
const localizations = await call("GET", `/builds/${build.id}/betaBuildLocalizations`);
const existing = localizations.data.find((item) => item.attributes.locale === "en-US");
if (existing) {
  await call("PATCH", `/betaBuildLocalizations/${existing.id}`, {
    data: { type: "betaBuildLocalizations", id: existing.id, attributes: { whatsNew } },
  });
} else {
  await call("POST", "/betaBuildLocalizations", {
    data: {
      type: "betaBuildLocalizations",
      attributes: { locale: "en-US", whatsNew },
      relationships: { build: { data: { type: "builds", id: build.id } } },
    },
  });
}
console.log(`testflight-notes: ${version} (${buildNumber}) is ready, with its What to Test note set.`);
