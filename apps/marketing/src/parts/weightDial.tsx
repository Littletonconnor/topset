import styles from "./weightDial.module.css";

const RADIUS = 230;
/** The marks, a tenth of a pound each, and the average the needle points at. */
const MARKS = Array.from({ length: 81 }, (_, place) => 1784 + place);
const AVERAGE = 182.4;
const TURN = 15;

const angleOf = (pounds: number): number => (pounds - AVERAGE) * TURN;

const lengthOf = (mark: number): number => {
  if (mark % 10 === 0) {
    return 30;
  }
  return mark % 5 === 0 ? 20 : 12;
};

/** The scale from the app's Body page, at a week's average. */
export function WeightDial({ className }: { readonly className?: string | undefined }) {
  return (
    <svg className={className} viewBox="-245 -240 490 215" aria-hidden>
      <circle className={styles.rim} r={RADIUS} />
      <path className={styles.needle} d={`M0 0V${34 - RADIUS}`} />
      {MARKS.map((mark) => (
        <g key={mark} transform={`rotate(${angleOf(mark / 10)})`}>
          <path className={mark % 10 === 0 ? styles.pound : styles.mark} d={`M0 ${8 - RADIUS}v${lengthOf(mark)}`} />
          {mark % 10 === 0 && (
            <text className={styles.number} y={62 - RADIUS}>
              {mark / 10}
            </text>
          )}
        </g>
      ))}
    </svg>
  );
}
