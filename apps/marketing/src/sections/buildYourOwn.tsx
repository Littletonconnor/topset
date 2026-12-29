import { ProgramBuilder } from "../parts/programBuilder.tsx";
import { Section } from "../parts/section.tsx";

export function BuildYourOwn() {
  return (
    <Section tone="gray" topic="Your own program" title="Or build your own." rest="Watch what every muscle gets.">
      <ProgramBuilder />
    </Section>
  );
}
