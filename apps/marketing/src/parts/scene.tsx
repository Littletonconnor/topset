import type { ReactNode } from "react";
import type { Drawing } from "./drawings.ts";
import styles from "./scene.module.css";

interface SceneProps {
  readonly wide: Drawing;
  /** The same land for a phone, when the wide one can't be cropped to it. */
  readonly narrow?: Drawing;
  readonly className?: string | undefined;
  readonly children?: ReactNode;
}

/** The land behind a picture, edge to edge, and what stands on it. What moves in it moves as it scrolls into view. */
export function Scene({ wide, narrow = wide, className = "", children }: SceneProps) {
  return (
    <div className={`${styles.scene} ${className}`}>
      <picture>
        <source media="(width >= 900px)" srcSet={wide.src} width={wide.width} height={wide.height} />
        <img
          src={narrow.src}
          width={narrow.width}
          height={narrow.height}
          alt=""
          className={styles.land}
          loading="lazy"
          decoding="async"
        />
      </picture>
      {children}
    </div>
  );
}
