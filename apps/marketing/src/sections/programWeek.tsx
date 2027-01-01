import type { Day, Version } from "../parts/catalog.ts";
import { exerciseOf } from "../parts/catalog.ts";
import { drawingOf, sceneOf } from "../parts/drawings.ts";
import { Picture } from "../parts/picture.tsx";
import type { ProgramPage } from "../parts/programPages.ts";
import text from "../parts/text.module.css";
import { ForDays, WeekSwitch } from "../parts/weekChoice.tsx";
import { dayNames, weekNote } from "../parts/weekdays.ts";
import { setsText } from "../parts/words.ts";
import { PageTop } from "./pageTop.tsx";
import styles from "./programWeek.module.css";

function DayTile({ day, weekday, first }: { readonly day: Day; readonly weekday: string; readonly first: boolean }) {
  const [lead] = day.lifts;
  return (
    <li className={styles.day}>
      {lead !== undefined && (
        <Picture
          src={sceneOf(lead.exercise)}
          alt={exerciseOf(lead.exercise).name}
          className={styles.scene}
          first={first}
        />
      )}
      <div className={styles.words}>
        <h2 className={text.heading}>{day.name}</h2>
        <p className={text.soft}>{weekday}</p>
        <ul className={styles.lifts}>
          {day.lifts.map((lift) => (
            <li key={lift.exercise} className={styles.lift}>
              <Picture src={drawingOf(lift.exercise)} alt="" className={styles.drawing} />
              <span className={styles.name}>{exerciseOf(lift.exercise).name}</span>
              <span className={styles.sets}>{setsText(lift)}</span>
            </li>
          ))}
        </ul>
      </div>
    </li>
  );
}

function Week({ version, weekdays, first }: { version: Version; weekdays: readonly string[]; first: boolean }) {
  return (
    <div className={styles.week}>
      <ol className={`${styles.days} ${styles[`days${version.days.length}`] ?? ""}`}>
        {version.days.map((day, place) => (
          <DayTile key={day.name} day={day} weekday={weekdays[place] ?? ""} first={first} />
        ))}
      </ol>
      <p className={`${text.soft} ${styles.note}`}>{weekNote(version, weekdays)}</p>
    </div>
  );
}

/** Every workout in the week, lift by lift. */
export function ProgramWeek({ page }: { readonly page: ProgramPage }) {
  const { program, version, search, lead } = page;
  const counts = program.versions.map(({ days }) => days.length);
  return (
    <PageTop
      crumbs={{
        path: `/programs/${program.id}`,
        name: program.name,
        under: { to: "/programs", name: "Programs" },
      }}
      title={search}
      lead={lead}
    >
      {counts.length > 1 && (
        <div className={styles.switch}>
          <WeekSwitch options={counts} />
        </div>
      )}
      {program.versions.map((one) => (
        <ForDays key={one.days.length} days={[one.days.length]}>
          <Week version={one} weekdays={dayNames(program, one)} first={one === version} />
        </ForDays>
      ))}
    </PageTop>
  );
}
