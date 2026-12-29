"use client";

import { useState } from "react";
import type { CSSProperties } from "react";
import you from "../pictures/faceYou.avif";
import maya from "../pictures/faceMaya.avif";
import land from "../pictures/tugLand.webp";
import landNarrow from "../pictures/tugLandNarrow.webp";
import team from "../pictures/tugTeam.avif";
import teamNarrow from "../pictures/tugTeamNarrow.avif";
import { Picture } from "./picture.tsx";
import { Scene } from "./scene.tsx";
import styles from "./tugOfWar.module.css";

/** The week, a workout at a time: how many of your sets are done, and how far that has pulled the rope toward you. */
const WEEK = [
  { done: 13, pull: 0.45, title: "Maya’s pulling ahead", left: "3 days left" },
  { done: 26, pull: -0.3, title: "You’re pulling ahead", left: "2 days left" },
  { done: 39, pull: -0.7, title: "Maya’s slipping", left: "1 day left" },
  { done: 52, pull: -1.25, title: "You win", left: "Maya buys the coffee" },
] as const;
const PLAN = 52;
const MAYA = { done: 19, plan: 50 } as const;

interface SideProps {
  readonly name: string;
  readonly face: typeof you;
  readonly done: number;
  readonly plan: number;
}

function Side({ name, face, done, plan }: SideProps) {
  const share: CSSProperties & { readonly "--share": number } = { "--share": done / plan };
  return (
    <div className={styles.side}>
      <Picture src={face} alt="" />
      <p>
        <b>{name}</b>
        <span>
          {done} of {plan} sets
        </span>
      </p>
      <i className={styles.track} style={share} aria-hidden />
    </div>
  );
}

/** A tug of war with a friend. Finishing a workout pulls the rope, as it does in the app. */
export function TugOfWar() {
  const [workout, setWorkout] = useState(0);
  const { done, pull, title, left } = WEEK[workout] ?? WEEK[0];
  const isWon = workout === WEEK.length - 1;
  const rope: CSSProperties & { readonly "--pull": number } = { "--pull": pull };
  return (
    <Scene wide={land} narrow={landNarrow} className={styles.scene}>
      <div className={styles.words} aria-live="polite">
        <p>Tug of war · {left}</p>
        <h3 key={title}>{title}</h3>
      </div>
      <picture className={styles.team} style={rope}>
        <source media="(width >= 900px)" srcSet={team.src} width={team.width} height={team.height} />
        <img
          src={teamNarrow.src}
          width={teamNarrow.width}
          height={teamNarrow.height}
          alt="You and Maya at each end of a rope"
          loading="lazy"
          decoding="async"
        />
      </picture>
      <div className={styles.card}>
        <Side name="You" face={you} done={done} plan={PLAN} />
        <Side name="Maya" face={maya} done={MAYA.done} plan={MAYA.plan} />
        <button
          type="button"
          onClick={() => {
            setWorkout(isWon ? 0 : workout + 1);
          }}
        >
          {isWon ? "Play again" : "Finish a workout"}
        </button>
      </div>
    </Scene>
  );
}
