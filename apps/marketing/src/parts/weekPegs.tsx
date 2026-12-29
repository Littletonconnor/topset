import type { PegWeek } from "./weeks.ts";
import styles from "./weekPegs.module.css";

/** Two drawings of the same four weeks: one for a wide page, one for a phone. */
const SIZES = {
  wide: { width: 1200, height: 420, ground: 320, plate: [104, 31], post: 8, over: [44, 26], type: [40, 21, 20] },
  narrow: { width: 350, height: 290, ground: 214, plate: [46, 17], post: 4, over: [28, 16], type: [20, 14, 13] },
} as const;

type Size = keyof typeof SIZES;

function Stack({ week, x, size }: { readonly week: PegWeek; readonly x: number; readonly size: Size }) {
  const { ground, plate, post } = SIZES[size];
  const [width, thick] = plate;
  const tall = thick * 5 + SIZES[size].over[1];
  return (
    <>
      <rect x={x - post / 2} y={ground - tall} width={post} height={tall} rx={post / 2} fill={`url(#${size}Post)`} />
      {Array.from({ length: week.plates }, (_, place) => {
        const gold = week.gold && place === week.plates - 1;
        const at = { x: x - width / 2, y: ground - thick * (place + 1), width, height: thick - 2, rx: thick * 0.29 };
        return (
          <g key={at.y}>
            <rect {...at} fill={`url(#${size}${gold ? "Gold" : "Blue"})`} />
            <rect {...at} fill={`url(#${size}Shade)`} />
          </g>
        );
      })}
    </>
  );
}

const FILLS = {
  Post: ["0 #7f97a3", "0.4 #e9f1f4", "1 #5f7884"],
  Blue: ["0 #1668d6", "0.1 #2e8bfa", "0.32 #6db5ff", "0.6 #1f80f5", "1 #0b50b4"],
  Gold: ["0 #c98f00", "0.32 #ffd75e", "0.6 #f2b300", "1 #a87700"],
  Shade: ["0 #ffffff73", "0.14 #ffffff1f", "0.3 #ffffff00", "0.72 #04204f00", "1 #04204f61"],
} as const;

function Fills({ size }: { readonly size: Size }) {
  return (
    <defs>
      {Object.entries(FILLS).map(([name, stops]) => (
        <linearGradient key={name} id={`${size}${name}`} x2={name === "Shade" ? 0 : 1} y2={name === "Shade" ? 1 : 0}>
          {stops.map((stop) => (
            <stop key={stop} offset={stop.split(" ")[0]} stopColor={stop.split(" ")[1]} />
          ))}
        </linearGradient>
      ))}
    </defs>
  );
}

interface PegsProps {
  readonly weeks: readonly PegWeek[];
  /** What the four weeks show, for a screen reader. */
  readonly label: string;
}

function Pegs({ weeks, label, size }: PegsProps & { readonly size: Size }) {
  const { width, height, ground, plate, over, type } = SIZES[size];
  const top = ground - plate[1] * 5 - over[0];
  return (
    <svg className={`${styles.pegs} ${styles[size]}`} viewBox={`0 0 ${width} ${height}`} role="img" aria-label={label}>
      <Fills size={size} />
      <image href={`/pictures/weeks-${size}.webp`} width={width} height={height} />
      <rect y={ground} width={width} height={height - ground} className={styles.ground} />
      {weeks.map((week, place) => {
        const x = (width * (place + 0.5)) / 4;
        return (
          <g key={x} textAnchor="middle">
            <Stack week={week} x={x} size={size} />
            <text x={x} y={top} fontSize={type[0]} className={styles.top}>
              {week.top}
            </text>
            <text x={x} y={ground + type[1] * 2.1} fontSize={type[1]} className={styles.under}>
              {week.under}
            </text>
            <text x={x} y={ground + type[1] * 2.1 + type[2] * 1.6} fontSize={type[2]} className={styles.week}>
              Week {place + 1}
            </text>
          </g>
        );
      })}
    </svg>
  );
}

/** Four weeks of a lift as plates on four pegs. */
export function WeekPegs({ weeks, label }: PegsProps) {
  return (
    <>
      <Pegs weeks={weeks} label={label} size="wide" />
      <Pegs weeks={weeks} label={label} size="narrow" />
    </>
  );
}
