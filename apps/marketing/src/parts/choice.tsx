import styles from "./choice.module.css";

interface ChoiceProps<Value extends string | number> {
  /** Groups its buttons, so it is different for each switch on a page. */
  readonly name: string;
  /** What is being chosen, for a screen reader. */
  readonly label: string;
  readonly options: readonly { readonly value: Value; readonly text: string }[];
  readonly chosen: Value;
  readonly onChoose: (value: Value) => void;
  readonly size?: "small" | "full" | undefined;
}

/** One of a few, side by side, like the switch in the app. */
export function Choice<Value extends string | number>(props: ChoiceProps<Value>) {
  const { name, label, options, chosen, onChoose, size } = props;
  return (
    <fieldset className={`${styles.choice} ${size === undefined ? "" : styles[size]}`} aria-label={label}>
      {options.map(({ value, text }) => (
        <label key={value} className={styles.option}>
          <input
            type="radio"
            name={name}
            value={value}
            checked={value === chosen}
            onChange={() => {
              onChoose(value);
            }}
          />
          <span>{text}</span>
        </label>
      ))}
    </fieldset>
  );
}
