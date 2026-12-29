import styles from "./numberField.module.css";

interface FieldProps {
  readonly label: string;
  readonly value: string;
  readonly decimal?: boolean;
  readonly onChange: (value: string) => void;
}

/** A number to type, with what it is above it. */
export function NumberField({ label, value, decimal = false, onChange }: FieldProps) {
  return (
    <label className={`${styles.field} ${decimal ? styles.whole : ""}`}>
      <span>{label}</span>
      <input
        value={value}
        inputMode={decimal ? "decimal" : "numeric"}
        maxLength={decimal ? 6 : 2}
        autoComplete="off"
        onFocus={(event) => {
          event.target.select();
        }}
        onChange={(event) => {
          onChange(event.target.value);
        }}
      />
    </label>
  );
}
