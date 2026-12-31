import type { Metadata } from "next";
import { PROGRAMS } from "../../../parts/catalog.ts";
import { DayPhone } from "../../../parts/dayPhone.tsx";
import { pageMetadata } from "../../../parts/pageMetadata.ts";
import { otherPrograms, programPage } from "../../../parts/programPages.ts";
import { ProgramShelf } from "../../../parts/programShelf.tsx";
import { Section } from "../../../parts/section.tsx";
import { WeekChoice } from "../../../parts/weekChoice.tsx";
import { dayNames } from "../../../parts/weekdays.ts";
import { AddWeight } from "../../../sections/addWeight.tsx";
import { BeforeYouStart } from "../../../sections/beforeYouStart.tsx";
import { Footer } from "../../../sections/footer.tsx";
import { Last } from "../../../sections/last.tsx";
import { ProgramWeek } from "../../../sections/programWeek.tsx";
import { WhyEachLift } from "../../../sections/whyEachLift.tsx";

interface Props {
  readonly params: Promise<{ readonly program: string }>;
}

/** A page for each program, and no others. */
export const dynamicParams = false;
export const generateStaticParams = () => PROGRAMS.map(({ id }) => ({ program: id }));

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { program, search, lead } = programPage((await params).program);
  return pageMetadata({
    path: `/programs/${program.id}`,
    title: search,
    titleEndings: [": every lift, set and rep", ": lifts, sets and reps", ", set by set"],
    about: lead,
    aboutEndings: [
      " Every lift with its sets and reps, when to add weight, and a swap for each one.",
      " Every lift with its sets and reps, and when to add weight.",
      " Every lift with its sets and reps.",
    ],
  });
}

export default async function Page({ params }: Props) {
  const page = programPage((await params).program);
  const { program, version } = page;
  const [day] = version.days;
  const others = otherPrograms(program);
  return (
    <>
      <main>
        <WeekChoice start={version.days.length}>
          <ProgramWeek page={page} />
          <AddWeight page={page} />
          <WhyEachLift page={page} />
        </WeekChoice>
        <BeforeYouStart page={page} />
        <Section
          tone="gray"
          topic="More programs"
          title="Not quite the one?"
          rest={`There are ${others.length} more.`}
          wide={<ProgramShelf programs={others} />}
        />
        <Last title={`Topset picks the ${page.harder === undefined ? "weight" : "reps"} for every set.`}>
          {day !== undefined && <DayPhone day={day} weekday={dayNames(program, version)[0] ?? ""} />}
        </Last>
      </main>
      <Footer />
    </>
  );
}
