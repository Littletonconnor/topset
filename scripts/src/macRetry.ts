// GitHub drops a job that waits 15 minutes for a Mac and marks its run failed.
// ios-retry.yml puts such a job back in the queue, but only for the workflows
// and jobs it names. A Mac job it leaves out never runs on a busy day, and its
// red run looks like a failed test.
import type { Problem } from "./problem.ts";

export const RETRY_WORKFLOW = ".github/workflows/ios-retry.yml";
export const isWorkflow = (file: string): boolean => /^\.github\/workflows\/[^/]+\.yml$/.test(file);

const MAC = /^ {4}runs-on: xcode-/;

/** The names of a workflow's jobs that run on a Mac. */
export function macJobs(workflow: string): string[] {
  const jobs: string[] = [];
  let job = "";
  for (const line of workflow.split("\n")) {
    job = /^ {2}([\w-]+):$/.exec(line)?.[1] ?? job;
    if (MAC.test(line)) {
      jobs.push(job);
    }
  }
  return jobs;
}

/** The workflows ios-retry.yml watches and the jobs it asks again for. */
function retried(retry: string): { workflows: string[]; jobs: string[] } {
  return {
    workflows: /^ {4}workflows: \[(.+)\]$/m.exec(retry)?.[1]?.split(", ") ?? [],
    jobs: [
      ...(/for name in (.+); do/.exec(retry)?.[1]?.split(" ") ?? []),
      ...[...retry.matchAll(/\$\(dropped ([\w-]+)\)/g)].map(([, job = ""]) => job),
    ],
  };
}

export function checkMacRetry(file: string, workflow: string, retry: string): Problem[] {
  const jobs = macJobs(workflow);
  if (jobs.length === 0) {
    return [];
  }
  const name = /^name: (.+)$/m.exec(workflow)?.[1] ?? "";
  const asked = retried(retry);
  return [
    ...(asked.workflows.includes(name) ? [] : [`the workflow ${name}`]),
    ...jobs.filter((job) => !asked.jobs.includes(job)).map((job) => `its job ${job}`),
  ].map((missing) => ({
    file,
    message: `runs on a Mac, but ${RETRY_WORKFLOW} doesn't ask again for ${missing} when GitHub has no Mac free. Name it there.`,
  }));
}
