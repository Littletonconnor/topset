import type { WeightUnit } from "@topset/training/units.ts";
import { inOrder } from "./inOrder.ts";
import styles from "./loadedBar.module.css";

/** Each plate's radius, thickness and the size of its picture, in the app's millimetres and pixels. */
const FULL = { radius: 225, thickness: 38, picture: [360, 630] } as const;
const PLATES: Readonly<
  Record<string, { readonly radius: number; readonly thickness: number; readonly picture: readonly [number, number] }>
> = {
  "lb-45": FULL,
  "lb-35": { radius: 185, thickness: 34, picture: [301, 522] },
  "lb-25": { radius: 150, thickness: 32, picture: [251, 426] },
  "lb-10": { radius: 115, thickness: 24, picture: [194, 330] },
  "lb-5": { radius: 95, thickness: 18, picture: [160, 274] },
  "lb-2.5": { radius: 78, thickness: 14, picture: [131, 227] },
  "kg-25": FULL,
  "kg-20": FULL,
  "kg-15": { radius: 185, thickness: 34, picture: [301, 522] },
  "kg-10": { radius: 150, thickness: 32, picture: [251, 426] },
  "kg-5": { radius: 115, thickness: 24, picture: [194, 330] },
  "kg-2.5": { radius: 95, thickness: 18, picture: [160, 274] },
  "kg-1.25": { radius: 78, thickness: 14, picture: [131, 227] },
};

/** The drawing's own size, and one millimetre of the bar in it. */
const VIEW = { width: 720, height: 480 };
const MM = 0.8;
const PER_PIXEL = MM / 1.7;
/** Where the sleeve ends, and how much of it holds plates. */
const SLEEVE = 418;
const ROOM = 369;
const COLLAR = { x: 206 + SLEEVE * 0.866 * MM, y: 226 };

/** The point this far out along the bar, from the angle its pictures were taken. */
const at = (out: number) => ({ x: COLLAR.x - out * 0.866 * MM, y: COLLAR.y + out * 0.0868 * MM });

/** Turns a circle on a plate's face into the same circle seen from the side. */
function onFace(out: number): string {
  const { x, y } = at(out);
  return `matrix(${0.5 * MM} ${0.15 * MM} 0 ${0.985 * MM} ${x} ${y})`;
}

interface Placed {
  readonly key: string;
  readonly name: string;
  readonly middle: number;
  readonly face: number;
  readonly radius: number;
}

/** Every plate that fits, against the collar first. */
function place(plates: readonly number[], unit: WeightUnit): Placed[] {
  const placed: Placed[] = [];
  let out = 1;
  for (const plate of plates) {
    const name = `${unit}-${plate}`;
    const { thickness, radius } = PLATES[name] ?? FULL;
    if (out + thickness > ROOM) {
      break;
    }
    placed.push({ key: `${name}-${out}`, name, radius, middle: out + thickness / 2, face: out + thickness });
    out += thickness;
  }
  return placed;
}

function Plate({ plate: { name, middle }, order }: { readonly plate: Placed; readonly order: number }) {
  const [width, height] = (PLATES[name] ?? FULL).picture.map((pixels) => (pixels / 0.8) * PER_PIXEL);
  const { x, y } = at(middle);
  return (
    <image
      className={styles.plate}
      href={`/pictures/bar/${name}.webp`}
      x={x - (width ?? 0) / 2}
      y={y - (height ?? 0) / 2}
      width={width}
      height={height}
      style={inOrder(order)}
    />
  );
}

function Bar() {
  const [width, height] = [2700 * PER_PIXEL, 343 * PER_PIXEL];
  const { x, y } = at(0);
  return (
    <image
      href="/pictures/bar/bar.webp"
      x={x - (width * 640) / 2700}
      y={y - (height * 235) / 343}
      width={width}
      height={height}
    />
  );
}

/** What is in front of the outside plate: the bar's shadow on it, then the sleeve through it. */
function Front({ face, radius }: Placed) {
  const [from, to] = [at(face), at(SLEEVE + 60)];
  const [width, height] = [144 * PER_PIXEL, 272 * PER_PIXEL];
  return (
    <>
      <clipPath id="outside">
        <circle r={radius - 5} transform={onFace(face)} />
      </clipPath>
      <clipPath id="sleeve">
        <circle r={25} transform={onFace(face)} />
        <path d={`M${from.x} ${from.y - 25 * MM}V${from.y + 25 * MM}L${to.x} ${to.y + 25 * MM}V${to.y - 25 * MM}Z`} />
      </clipPath>
      <g clipPath="url(#outside)">
        <image
          href="/pictures/bar/cast.webp"
          x={from.x - (width * 136) / 144}
          y={from.y - (height * 12) / 272}
          width={width}
          height={height}
        />
      </g>
      <g clipPath="url(#sleeve)">
        <Bar />
      </g>
    </>
  );
}

interface LoadedBarProps {
  /** Plates on one side, heaviest first. */
  readonly plates: readonly number[];
  readonly unit: WeightUnit;
  readonly className: string | undefined;
  /** False where the bar already stands in a scene. */
  readonly land?: boolean;
}

/** A bar with these plates on, drawn the way the app draws one. The words beside it say the same. */
export function LoadedBar({ plates, unit, className, land = true }: LoadedBarProps) {
  const placed = place(plates, unit);
  const last = placed.at(-1);
  return (
    <svg
      className={className}
      viewBox={`0 0 ${VIEW.width} ${VIEW.height}`}
      preserveAspectRatio="xMinYMax slice"
      aria-hidden
    >
      {land && <image href="/pictures/bar/day.webp" width={VIEW.width} height={VIEW.height} />}
      <Bar />
      {placed.map((plate, order) => (
        <Plate key={plate.key} plate={plate} order={order} />
      ))}
      {last !== undefined && <Front {...last} />}
    </svg>
  );
}
