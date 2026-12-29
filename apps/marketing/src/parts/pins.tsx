import { inOrder } from "./inOrder.ts";
import styles from "./pins.module.css";

/** Each plate as a share of the widest: how wide, how thick, and its colours. */
const PLATES = {
  45: { width: 1, thick: 0.2, color: "blue", ink: "on-plate" },
  25: { width: 0.68, thick: 0.17, color: "green", ink: "on-plate" },
  10: { width: 0.54, thick: 0.13, color: "white", ink: "on-plate-light" },
  5: { width: 0.45, thick: 0.105, color: "black", ink: "on-plate" },
  2.5: { width: 0.38, thick: 0.085, color: "white", ink: "on-plate-light" },
} as const;

export type Plate = keyof typeof PLATES;

export interface PinWeight {
  /** Said above the pin, when there is a weight to say. */
  readonly weight?: string;
  /** Said on the ground under it. */
  readonly name: string;
  readonly note?: string;
  /** What goes on each side of the bar, heaviest first. */
  readonly plates: readonly Plate[];
  readonly look?: "now" | "next";
}

/** Where things stand, in the drawing's own units. */
export interface PinSize {
  readonly width: number;
  readonly height: number;
  readonly ground: number;
  /** The first pin's middle, and how far it is to the next one. */
  readonly start: number;
  readonly step: number;
  readonly plate: number;
  readonly post: number;
  /** Sizes of the weight, the name and the note. */
  readonly type: readonly [number, number, number];
}

/** The light on a pin and its plates: once on a page that has `Pins`, for all of them. */
export function PinLight() {
  return (
    <svg className={styles.light} aria-hidden>
      <linearGradient id="pinPost">
        <stop offset="0" stopColor="#b9c9d1" />
        <stop offset="0.5" stopColor="#7fa0ae" />
        <stop offset="1" stopColor="#36535f" />
      </linearGradient>
      <linearGradient id="pinRound">
        <stop offset="0" stopColor="#ffffff" stopOpacity="0.28" />
        <stop offset="0.5" stopColor="#ffffff" stopOpacity="0" />
        <stop offset="0.5" stopColor="#000000" stopOpacity="0" />
        <stop offset="1" stopColor="#000000" stopOpacity="0.36" />
      </linearGradient>
      <linearGradient id="pinTop" x2="0" y2="1">
        <stop offset="0" stopColor="#ffffff" stopOpacity="0.5" />
        <stop offset="0.16" stopColor="#ffffff" stopOpacity="0.06" />
        <stop offset="0.75" stopColor="#000000" stopOpacity="0" />
        <stop offset="1" stopColor="#000000" stopOpacity="0.28" />
      </linearGradient>
    </svg>
  );
}

/** Each plate and where it lies, from the ground up. */
function stack(plates: readonly Plate[], full: number) {
  let top = full * -0.045;
  return plates.map((plate) => {
    const [width, height] = [PLATES[plate].width * full, PLATES[plate].thick * full];
    top -= height + 1;
    return { plate, width, height, top };
  });
}

function PinPlate({ plate, width, height, top }: ReturnType<typeof stack>[number]) {
  const { color, ink } = PLATES[plate];
  const shape = { x: -width / 2, y: top, width, height, rx: height * 0.3 };
  return (
    <>
      <rect {...shape} className={styles.body} style={{ fill: `var(--color-plate-${color})` }} />
      <rect {...shape} fill="url(#pinRound)" />
      <rect {...shape} fill="url(#pinTop)" />
      <text y={top + height * 0.73} fontSize={height * 0.64} style={{ fill: `var(--color-${ink})` }}>
        {plate}
      </text>
    </>
  );
}

/** Plates lying on each other, the widest `full` across. Turned on its side, it is the end of a bar. */
export function PlateStack({
  plates,
  full,
  from,
}: {
  readonly plates: readonly Plate[];
  readonly full: number;
  readonly from: number;
}) {
  return stack(plates, full).map((placed, place) => (
    <g key={placed.top} className={styles.plate} style={inOrder(from + place)}>
      <PinPlate {...placed} />
    </g>
  ));
}

function Pin({ pin, size, order }: { readonly pin: PinWeight; readonly size: PinSize; readonly order: number }) {
  const { ground, plate: full, post, type, height } = size;
  const [weight, name, note] = type;
  const thin = full * 0.032;
  const weightSize = pin.look === "now" ? weight * 1.35 : weight;
  return (
    <g className={pin.look === undefined ? undefined : styles[pin.look]}>
      <g transform={`translate(${size.start + size.step * order} ${ground})`}>
        <ellipse className={styles.shadow} cy={3} rx={full * 0.62} ry={full * 0.05} />
        <rect x={-thin} y={-post} width={thin * 2} height={post} rx={thin} fill="url(#pinPost)" />
        <rect
          className={styles.foot}
          x={full * -0.3}
          y={full * -0.045}
          width={full * 0.6}
          height={full * 0.05}
          rx={full * 0.02}
        />
        <PlateStack plates={pin.plates} full={full} from={order * 2} />
        {pin.weight !== undefined && (
          <text className={styles.weight} y={-post - weight * 0.42} fontSize={weightSize}>
            {pin.weight}
          </text>
        )}
      </g>
      <g className={styles.names} transform={`translate(${size.start + size.step * order} ${height})`}>
        <text y={pin.note === undefined ? name * -1.4 : note * -1.1 - name} fontSize={name}>
          {pin.name}
        </text>
        {pin.note !== undefined && (
          <text className={styles.note} y={note * -1.1} fontSize={note}>
            {pin.note}
          </text>
        )}
      </g>
    </g>
  );
}

interface PinsProps {
  readonly pins: readonly PinWeight[];
  readonly wide: PinSize;
  readonly narrow: PinSize;
}

/** Weights as the plates that make them, a loading pin each. The words beside them say the same. */
export function Pins({ pins, wide, narrow }: PinsProps) {
  return [wide, narrow].map((size) => (
    <svg
      key={size.width}
      className={size === wide ? styles.wide : styles.narrow}
      viewBox={`0 0 ${size.width} ${size.height}`}
      preserveAspectRatio="xMidYMax meet"
      aria-hidden
    >
      {pins.map((pin, order) => (
        <Pin key={pin.name + (pin.note ?? "")} pin={pin} size={size} order={order} />
      ))}
    </svg>
  ));
}
