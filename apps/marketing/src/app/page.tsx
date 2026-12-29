import { Facts } from "../sections/facts.tsx";
import { Footer } from "../sections/footer.tsx";
import { Friends } from "../sections/friends.tsx";
import { InTheGym } from "../sections/inTheGym.tsx";
import { Last } from "../sections/last.tsx";
import { NextWeight } from "../sections/nextWeight.tsx";
import { Opening } from "../sections/opening.tsx";
import { OutsideTheApp } from "../sections/outsideTheApp.tsx";
import { Price } from "../sections/price.tsx";
import { Privacy } from "../sections/privacy.tsx";
import { Programs } from "../sections/programs.tsx";
import { Progress } from "../sections/progress.tsx";
import { Switching } from "../sections/switching.tsx";
import { TheRest } from "../sections/theRest.tsx";
import { YourAi } from "../sections/yourAi.tsx";

export default function Page() {
  return (
    <>
      <main>
        <Opening />
        <Facts />
        <NextWeight />
        <InTheGym />
        <OutsideTheApp />
        <Progress />
        <Switching />
        <Programs />
        <Friends />
        <YourAi />
        <TheRest />
        <Privacy />
        <Price />
        <Last />
      </main>
      <Footer />
    </>
  );
}
