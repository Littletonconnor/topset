import type { StaticImageData } from "next/image";
import { Picture } from "./picture.tsx";
import styles from "./phone.module.css";

interface PhoneProps {
  readonly screen: StaticImageData;
  readonly alt: string;
  /** Sets `--phone`, the width of the screen, and where the phone sits. */
  readonly className?: string | undefined;
  readonly first?: boolean;
}

/** An iPhone showing one of the app's screens. */
export function Phone({ screen, alt, className = "", first = false }: PhoneProps) {
  return (
    <div className={`${styles.phone} ${className}`}>
      <Picture src={screen} alt={alt} className={styles.screen} first={first} />
    </div>
  );
}
