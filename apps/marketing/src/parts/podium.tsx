import faceAlex from "../pictures/faceAlex.avif";
import faceMaya from "../pictures/faceMaya.avif";
import faceYou from "../pictures/faceYou.avif";
import { inOrder } from "./inOrder.ts";
import styles from "./podium.module.css";

/** Where each stands: the middle of the step, the top of it, and the plate that is their medal. */
const PLACES = [
  { name: "You", face: faceYou, x: 82, top: 126, medal: "silver", place: "2ND", size: 28, order: 1 },
  { name: "Maya", face: faceMaya, x: 193, top: 80, medal: "gold", place: "1ST", size: 34, order: 2 },
  { name: "Alex", face: faceAlex, x: 304, top: 164, medal: "bronze", place: "3RD", size: 28, order: 0 },
] as const;
const FACE = 26;

/** Three friends and how a challenge ended. */
export function Podium({ className }: { readonly className?: string | undefined }) {
  return (
    <svg className={className} viewBox="0 0 386 280" aria-hidden>
      <linearGradient id="podiumStep">
        <stop offset="0" stopColor="#2f7480" />
        <stop offset="0.5" stopColor="#1d5560" />
        <stop offset="1" stopColor="#123e47" />
      </linearGradient>
      {PLACES.map(({ name, face, x, top, medal, place, size, order }) => (
        <g key={name} className={styles.step} style={inOrder(order)}>
          <g transform={`translate(${x} ${top})`}>
            <rect x={-52} width={104} height={320} rx={5} fill="url(#podiumStep)" />
            <rect className={styles.edge} x={-50} width={100} height={2} />
            <clipPath id={`podium${name}`}>
              <circle cy={44} r={FACE} />
            </clipPath>
            <circle className={styles.ring} cy={44} r={FACE + 3} />
            <image
              href={face.src}
              x={-FACE}
              y={44 - FACE}
              width={FACE * 2}
              height={FACE * 2}
              clipPath={`url(#podium${name})`}
            />
            <text className={styles.name} y={92}>
              {name}
            </text>
            <g transform={`translate(0 ${-size - 1})`} className={styles[medal]}>
              <circle r={size} />
              <circle className={styles.dish} r={size * 0.66} />
              <text y={size * 0.12} fontSize={size * 0.44}>
                {place}
              </text>
            </g>
          </g>
        </g>
      ))}
    </svg>
  );
}
