# RFCs

The few decisions everything else follows: how this repository is built, what it runs on, how it logs, and how the app should feel. Each one is a standalone record of what was decided and the evidence for it.

| RFC              | Covers                                                                                  |
| ---------------- | --------------------------------------------------------------------------------------- |
| 0001             | The agent-first method: the order of checks, verified pushes, no AI needed, no AI costs |
| 0002 to 0007     | One layer each: architecture, types, lint, tests, runtime verification, prose           |
| 0008 Instant     | Every tap answers at once; the speed budgets and motion                                 |
| 0009             | One repository, and types generated from one source                                     |
| 0010             | Third-party services and dependencies, and the test for a new one                       |
| 0015             | Crash reporting and logging                                                             |
| 0019, 0020, 0026 | Progressive disclosure, voice and tone, quiet and native design                         |

## When to change one

- A change that goes against an RFC edits that RFC in the same pull request, so it always says what is true now.
- Write a new RFC only when the maintainer asks for one. A feature, screen, training rule, lint rule, folder or Swift target does not need one: its record is the code, its tests, the design canvas and `TODO.md`.
- Before writing one, look for the RFC that already covers the subject and extend it. Two RFCs never explain the same thing; one of them links to the other.
- Numbers are never reused. The missing ones covered single features or were merged into these on 23 Dec 2026; git history has them.

## How they are written

- **Sections:** Summary, Problem, Goals (each with how it is checked), Proposal (parts ordered by priority), Research (numbered sources, what we learned), Alternatives considered, Tradeoffs and risks.
- **Start with the why,** then the decision. Someone who reads only the Summary knows what is decided and why.
- **Cite evidence.** Prefer primary sources, include the strongest counter-argument, check every number, and say what could not be read in full. Cite with numbered links such as `[[4]](#sources)`.
- **Explain Swift and Apple terms** where they first appear, with the TypeScript or web equivalent. The maintainer reads TypeScript fluently and Swift not at all.
- **Record the decision, not the work behind it.** No experiments, session notes or rollout plans, and no naming who wanted what. An RFC never points to `TODO.md`.
- **Plain, precise language.** Full sentences, short paragraphs, no hype. SVG diagrams live in `rfc/assets/`, named `NNNN-name.svg`, with alt text that states the content.
