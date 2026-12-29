import type { StaticImageData } from "next/image";
import type { ReactNode } from "react";
import { Picture } from "../parts/picture.tsx";
import { PlateCalendar } from "../parts/plateCalendar.tsx";
import { Podium } from "../parts/podium.tsx";
import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import bestLeft from "../pictures/bestLeft.avif";
import bestRight from "../pictures/bestRight.avif";
import bestScene from "../pictures/bestScene.webp";
import calendarScene from "../pictures/calendarScene.webp";
import cardioScene from "../pictures/cardioScene.webp";
import liftRun from "../pictures/liftRun.avif";
import podiumScene from "../pictures/podiumScene.webp";
import styles from "./theRest.module.css";

interface TileProps {
  readonly title: string;
  readonly what: string;
  readonly scene: StaticImageData;
  readonly className?: string | undefined;
  readonly children?: ReactNode;
}

/** A picture that fills its tile, with its words on the sky. */
function Tile({ title, what, scene, className = "", children }: TileProps) {
  return (
    <li className={className}>
      <Scene wide={scene} className={styles.tile}>
        <h3>{title}</h3>
        <p>{what}</p>
        {children}
      </Scene>
    </li>
  );
}

function Runner() {
  return (
    <>
      <svg className={styles.road} viewBox="0 0 386 96" aria-hidden>
        <path className={styles.ahead} d="M260 34Q328 35 400 24" />
        <g className={styles.behind}>
          <path className={styles.edge} d="M-20 48Q116 48 252 34" />
          <path className={styles.path} d="M-20 48Q116 48 252 34" />
        </g>
      </svg>
      <Picture src={liftRun} alt="" className={styles.runner} />
    </>
  );
}

export function TheRest() {
  return (
    <Section
      tone="gray"
      topic="And the rest"
      title="All of it is included."
      rest={"No\u00A0higher plan to upgrade to."}
    >
      <ul className={styles.parts}>
        <Tile title="New best" what="Back Squat, est. max up 7 lb" scene={bestScene} className={styles.best}>
          <Picture src={bestLeft} alt="" className={styles.left} />
          <Picture src={bestRight} alt="" className={styles.right} />
        </Tile>
        <Tile
          title="Every day you trained"
          what="Gold is a new best."
          scene={calendarScene}
          className={styles.calendar}
        >
          <PlateCalendar />
        </Tile>
        <Tile title="Cardio counts too" what="Runs, rides, classes and steps." scene={cardioScene}>
          <Runner />
        </Tile>
        <Tile title="See who’s strongest" what="A trophy for every challenge you win." scene={podiumScene}>
          <Podium className={styles.podium} />
        </Tile>
      </ul>
    </Section>
  );
}
