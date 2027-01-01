// Every built page, checked as it will be served: nothing missing, nothing broken, and light enough to open at once.
import { readdirSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import {
  addresses,
  attributes,
  builtPage,
  isBuilt,
  pageAt,
  picturesIn,
  pictureWeight,
  scriptWeight,
} from "./builtSite.ts";

const { budgets } = JSON.parse(readFileSync(new URL("../../../perf-budgets.json", import.meta.url), "utf8")) as {
  budgets: { id: string; limit: number }[];
};

function limitOf(id: "site_scripts" | "site_pictures"): number {
  const budget = budgets.find((row) => row.id === id);
  if (budget === undefined) {
    throw new Error(`perf-budgets.json has no ${id}.`);
  }
  return budget.limit;
}

const idsIn = (page: string): Set<string> => new Set(attributes(page, "[a-zA-Z]+", "id"));
const text = (page: string, tag: string): string => new RegExp(`<${tag}[^>]*>(.*?)</${tag}>`).exec(page)?.[1] ?? "";
const described = (page: string): string => /<meta name="description" content="([^"]*)"/.exec(page)?.[1] ?? "";

it("has the home page, a page for each program and each big lift, and one that lists each kind", () => {
  expect(addresses.filter((address) => /^\/programs\/./.test(address))).toHaveLength(34);
  expect(addresses.filter((address) => /^\/lifts\/./.test(address))).toHaveLength(8);
  expect(addresses).toEqual(expect.arrayContaining(["/", "/programs/", "/lifts/"]));
});

it("lets the iPhone app use passkeys made for this site", () => {
  const file = JSON.parse(builtPage(".well-known/apple-app-site-association")) as unknown;
  expect(file).toEqual({ webcredentials: { apps: ["ZB22VWXUUQ.app.topset.Topset"] } });
});

describe.each(addresses)("%s", (address) => {
  const page = pageAt(address);

  it("has every picture, script and stylesheet it names, all from this site", () => {
    const files = [
      ...picturesIn(page),
      ...attributes(page, "script", "src"),
      ...attributes(page, "link", "href").filter((href) => href.startsWith("/_next/")),
    ];
    expect(files.length).toBeGreaterThan(20);
    expect(files.filter((file) => !isBuilt(file))).toEqual([]);
  });

  it("has a place for every link on it", () => {
    const links = attributes(page, "a", "href").filter((href) => !href.startsWith("https://"));
    const broken = links.filter((link) => {
      const [path = "", id] = link.split("#");
      const target = path === "" ? page : pageAt(path);
      return target === "" || (id !== undefined && !idsIn(target).has(id));
    });
    expect(links.length).toBeGreaterThan(4);
    expect(broken).toEqual([]);
  });

  it("says what it is once, in one heading", () => {
    expect(page.match(/<h1/g)).toHaveLength(1);
  });

  it("gives each id to one thing, so a link or a drawing's light finds the right one", () => {
    expect(attributes(page, "[a-zA-Z]+", "id")).toHaveLength(idsIn(page).size);
  });

  it("keeps room for every picture before it loads", () => {
    const pictures = attributes(page, "img", "src").length;
    expect(attributes(page, "img", "width")).toHaveLength(pictures);
    expect(attributes(page, "img", "height")).toHaveLength(pictures);
  });

  it("gives search engines its own address and a result that isn't cut short", () => {
    expect(page).toContain(`<link rel="canonical" href="https://gettopset.app${address}"`);
    expect(text(page, "title").length).toBeLessThanOrEqual(70);
    expect(described(page).length).toBeGreaterThan(40);
    expect(described(page).length).toBeLessThanOrEqual(160);
  });

  it("shows a picture when its link is shared", () => {
    const [, picture = ""] = /<meta property="og:image" content="https:\/\/gettopset\.app([^"?]*)/.exec(page) ?? [];
    expect(isBuilt(picture)).toBe(picture !== "");
    expect(picture).not.toBe("");
  });

  it("holds its scripts and pictures to their budgets", () => {
    expect(scriptWeight(page)).toBeLessThanOrEqual(limitOf("site_scripts"));
    expect(pictureWeight(page)).toBeLessThanOrEqual(limitOf("site_pictures"));
  });
});

it("never says the same thing about two pages", () => {
  const pages = addresses.map(pageAt);
  expect(new Set(pages.map((page) => text(page, "title"))).size).toBe(pages.length);
  expect(new Set(pages.map((page) => text(page, "h1"))).size).toBe(pages.length);
  expect(new Set(pages.map(described)).size).toBe(pages.length);
});

it("shows where each page sits, on the page and to search engines", () => {
  for (const address of addresses.filter((one) => one.split("/").length > 3)) {
    const page = pageAt(address);
    const [, data = "{}"] = /<script type="application\/ld\+json">(.*?)<\/script>/.exec(page) ?? [];
    const { itemListElement: steps } = JSON.parse(data) as { itemListElement: { item: string }[] };
    const [, list = ""] = address.split("/");
    expect(steps.map(({ item }) => item)).toEqual(
      ["/", `/${list}/`, address].map((path) => `https://gettopset.app${path}`),
    );
    expect(attributes(page, "a", "href")).toContain(`/${list}/`);
  }
});

it("lists every program and lift on one page each", () => {
  const listed = new Set(["/programs/", "/lifts/"].flatMap((list) => attributes(pageAt(list), "a", "href")));
  expect(addresses.filter((address) => address !== "/" && !listed.has(address))).toEqual([]);
});

it("tells search engines the site's name and icon", () => {
  const [, data = "{}"] = /<script type="application\/ld\+json">(.*?)<\/script>/.exec(pageAt("/")) ?? [];
  const { "@graph": things } = JSON.parse(data) as { "@graph": { "@type": string; name: string; logo?: string }[] };
  expect(things.map((thing) => [thing["@type"], thing.name])).toEqual([
    ["WebSite", "Topset"],
    ["Organization", "Topset"],
  ]);
  expect(isBuilt(new URL(things[1]?.logo ?? "").pathname)).toBe(true);
});

it("gives every program a poster of its own", () => {
  const folder = new URL("../public/pictures/posters/", import.meta.url);
  const posters = readdirSync(folder).map((file) => readFileSync(new URL(file, folder)).toString("base64"));
  expect(posters).toHaveLength(34);
  expect(new Set(posters).size).toBe(posters.length);
});

it("puts every page within two taps of the home page", () => {
  const first = attributes(pageAt("/"), "a", "href");
  const second = first.filter((href) => href.startsWith("/")).flatMap((href) => attributes(pageAt(href), "a", "href"));
  const reached = new Set([...first, ...second]);
  expect(addresses.filter((address) => address !== "/" && !reached.has(address))).toEqual([]);
});

it("has a page for an address that isn't there", () => {
  expect(builtPage("404.html")).toContain("Nothing here.");
});
