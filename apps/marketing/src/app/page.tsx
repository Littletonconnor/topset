import { Phone } from "../parts/phone.tsx";
import { PinLight } from "../parts/pins.tsx";
import finished from "../pictures/finished.avif";
import { BuildYourOwn } from "../sections/buildYourOwn.tsx";
import { Challenges } from "../sections/challenges.tsx";
import { Footer } from "../sections/footer.tsx";
import { InTheGym } from "../sections/inTheGym.tsx";
import { Last } from "../sections/last.tsx";
import { MainPoints } from "../sections/mainPoints.tsx";
import { NextWeight } from "../sections/nextWeight.tsx";
import { Opening } from "../sections/opening.tsx";
import { OutsideTheApp } from "../sections/outsideTheApp.tsx";
import { Price } from "../sections/price.tsx";
import { Programs } from "../sections/programs.tsx";
import { Progress } from "../sections/progress.tsx";
import { TheRest } from "../sections/theRest.tsx";
import { YourAi } from "../sections/yourAi.tsx";

export default function Page() {
  return (
    <>
      <PinLight />
      <main>
        <Opening />
        <MainPoints />
        <NextWeight />
        <InTheGym />
        <Programs />
        <BuildYourOwn />
        <Challenges />
        <YourAi />
        <OutsideTheApp />
        <Progress />
        <TheRest />
        <Price />
        <Last title="Know your next set before you get there.">
          <Phone
            screen={finished}
            alt="Workout complete: a new best bench press, and the weight for every lift next time"
          />
        </Last>
      </main>
      <Footer />
    </>
  );
}
