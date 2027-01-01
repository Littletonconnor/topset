import type { Metadata, Viewport } from "next";
import type { ReactNode } from "react";
import { Footer } from "../sections/footer.tsx";
import { TopBar } from "../sections/topBar.tsx";
import "./tokens.css";
import "./globals.css";

const TITLE = "Topset: workout tracker and strength log for iPhone";
const DESCRIPTION =
  "Log a set in one tap, and Topset works out the weight for your next one. 1,807 exercises, 34 ready-made programs and no ads.";

export const metadata: Metadata = {
  metadataBase: new URL("https://gettopset.app"),
  title: TITLE,
  description: DESCRIPTION,
  alternates: { canonical: "/" },
  openGraph: { title: TITLE, description: DESCRIPTION, url: "/", siteName: "Topset", type: "website" },
  twitter: { card: "summary_large_image" },
};

export const viewport: Viewport = { themeColor: "#f2f2f7" };

export default function Layout({ children }: { readonly children: ReactNode }) {
  return (
    <html lang="en">
      <body>
        <TopBar />
        {children}
        <Footer />
      </body>
    </html>
  );
}
