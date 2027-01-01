import Link from "next/link";
import { sceneOf } from "../parts/drawings.ts";
import { LIFT_LINKS, liftPage } from "../parts/liftPages.ts";
import { Picture } from "../parts/picture.tsx";
import text from "../parts/text.module.css";
import styles from "./allLifts.module.css";

/** Every lift with a calculator of its own. */
export function AllLifts() {
  return (
    <ul className={styles.lifts}>
      {LIFT_LINKS.map(({ slug, name }, place) => (
        <li key={slug}>
          <Link href={`/lifts/${slug}`} prefetch={false}>
            <Picture src={sceneOf(liftPage(slug).exercise)} alt="" first={place < 4} />
            <h2 className={text.heading}>{name}</h2>
          </Link>
        </li>
      ))}
    </ul>
  );
}
