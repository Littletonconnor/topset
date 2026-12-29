// The site is plain files: `next build` writes them to out/ and Railway's CDN
// serves them, so there is no server to run or pay for.
import type { NextConfig } from "next";

const config: NextConfig = {
  output: "export",
  reactStrictMode: true,
  typedRoutes: true,
  // Each page is a folder with an index.html, which any file host serves at its address.
  trailingSlash: true,
};

export default config;
