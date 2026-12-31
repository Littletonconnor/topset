import { startsFromFloor } from "@topset/training/warmups.ts";
import type { Metadata } from "next";
import { exerciseOf } from "../../../parts/catalog.ts";
import { panelOf } from "../../../parts/drawings.ts";
import { LIFT_LINKS, liftPage } from "../../../parts/liftPages.ts";
import type { LiftPage } from "../../../parts/liftPages.ts";
import { pageMetadata } from "../../../parts/pageMetadata.ts";
import { Phone } from "../../../parts/phone.tsx";
import { ProgramShelf } from "../../../parts/programShelf.tsx";
import { Section } from "../../../parts/section.tsx";
import { inSentence } from "../../../parts/words.ts";
import bench from "../../../pictures/bench.avif";
import { Footer } from "../../../sections/footer.tsx";
import { HowTo } from "../../../sections/howTo.tsx";
import { InsteadOf } from "../../../sections/insteadOf.tsx";
import { Last } from "../../../sections/last.tsx";
import { LiftCalculator } from "../../../sections/liftCalculator.tsx";
import { PageTop } from "../../../sections/pageTop.tsx";
import { Standards } from "../../../sections/standards.tsx";

interface Props {
  readonly params: Promise<{ readonly lift: string }>;
}

/** A page for each of these lifts, and no others. */
export const dynamicParams = false;
export const generateStaticParams = () => LIFT_LINKS.map(({ slug }) => ({ lift: slug }));

/** What the calculator gives back beside the weight. */
const extrasFor = ({ exercise }: LiftPage): string =>
  exerciseOf(exercise).loading_type === "dumbbell" ? "a warm-up" : "the plates and warm-ups";

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const lift = liftPage((await params).lift);
  const { slug, short, standards } = lift;
  const also = standards === undefined ? "how to do it" : "how to do it and how much you should lift";
  return pageMetadata({
    path: `/lifts/${slug}`,
    title: `${short} calculator`,
    titleEndings:
      standards === undefined
        ? [": your next weight"]
        : [": your next weight and 1 rep max", ": next weight and 1 rep max", ": your next weight"],
    about: `Put in your last ${inSentence(short)} workout and get your next weight, with ${extrasFor(lift)}. Then ${also}.`,
  });
}

export default async function Page({ params }: Props) {
  const lift = liftPage((await params).lift);
  const { short, search, exercise, standards } = lift;
  const { loading_type: loading, mechanic, movement_pattern } = exerciseOf(exercise);
  const levels = standards !== undefined;
  return (
    <>
      <main>
        <PageTop
          topic={`${short} calculator`}
          title={search}
          lead={`Put in your last workout. Get your next weight, with ${extrasFor(lift)}.`}
        >
          <LiftCalculator
            kit={{ loading, mechanic, fromFloor: startsFromFloor(exercise, movement_pattern, loading) }}
            aims={lift.aims}
            aim={lift.aim}
            start={lift.start}
            scene={loading === "barbell" ? null : panelOf(exercise)}
          />
        </PageTop>
        <HowTo lift={lift} />
        {levels && <Standards exercise={exercise} ask={standards} />}
        <InsteadOf lift={lift} tone={levels ? "white" : "gray"} />
        <Section
          tone={levels ? "gray" : "white"}
          topic="Programs"
          title={lift.want}
          rest="Start one of these."
          wide={<ProgramShelf programs={lift.programs} />}
        />
        <Last title="Topset works this out for every lift.">
          <Phone screen={bench} alt="A year of bench press in Topset, from 155 to 215 lb" />
        </Last>
      </main>
      <Footer />
    </>
  );
}
