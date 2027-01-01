import type { Metadata } from "next";
import { PROGRAMS } from "../../parts/catalog.ts";
import { pageMetadata } from "../../parts/pageMetadata.ts";
import { Phone } from "../../parts/phone.tsx";
import workout from "../../pictures/workout.avif";
import { AllPrograms, ShelfLinks } from "../../sections/allPrograms.tsx";
import { Last } from "../../sections/last.tsx";
import { PageTop } from "../../sections/pageTop.tsx";

export const metadata: Metadata = pageMetadata({
  path: "/programs",
  title: `${PROGRAMS.length} workout programs, set by set`,
  about:
    "Pick a workout program by goal, days a week or the kit you own. Each one has every lift with its sets and reps, and when to add weight.",
});

export default function Page() {
  return (
    <main>
      <PageTop
        title="Workout programs"
        lead={`${PROGRAMS.length} of them, with every lift, set and rep. Pick by what you want, the days you have or what you own.`}
      >
        <ShelfLinks />
      </PageTop>
      <AllPrograms />
      <Last title="Topset runs any of them for you.">
        <Phone screen={workout} alt="A bench press workout in Topset, with set 3 filled in at 190 lb for 6 reps" />
      </Last>
    </main>
  );
}
