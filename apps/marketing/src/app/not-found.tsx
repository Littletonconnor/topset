import Link from "next/link";
import { Section } from "../parts/section.tsx";

export default function NotFound() {
  return (
    <main>
      <Section id="join" title="Nothing here.">
        <p>
          <Link href="/">Go to Topset</Link>
        </p>
      </Section>
    </main>
  );
}
