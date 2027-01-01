import { ProgramBuilder } from "../parts/programBuilder.tsx";
import { Section } from "../parts/section.tsx";

export function BuildYourOwn() {
  return (
    <Section title="Or build your own." rest="Add a set, and see what every muscle gets in a week.">
      <ProgramBuilder />
    </Section>
  );
}
