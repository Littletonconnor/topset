import type { Metadata } from "next";
import { pageMetadata } from "../../parts/pageMetadata.ts";
import { Phone } from "../../parts/phone.tsx";
import bench from "../../pictures/bench.avif";
import { AllLifts } from "../../sections/allLifts.tsx";
import { Last } from "../../sections/last.tsx";
import { PageTop } from "../../sections/pageTop.tsx";
import { StandardsForAll } from "../../sections/standardsForAll.tsx";

export const metadata: Metadata = pageMetadata({
  path: "/lifts",
  title: "Weight lifting calculators: next weight and 1 rep max",
  about:
    "Put in your last bench, squat or deadlift workout and get your next weight, the plates and a warm-up. Then see how much you should lift.",
});

export default function Page() {
  return (
    <main>
      <PageTop
        title="Weight lifting calculators"
        lead="Put in your last workout. Get your next weight, the plates to load and a warm-up."
      >
        <AllLifts />
      </PageTop>
      <StandardsForAll />
      <Last title="Topset works this out for every lift.">
        <Phone screen={bench} alt="A year of bench press in Topset, from 155 to 215 lb" />
      </Last>
    </main>
  );
}
