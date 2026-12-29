// How long each kind of call took in a load test, and the table that says so.

function msAt(sorted: readonly number[], share: number): string {
  return String(Math.round(sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * share))] ?? 0)).padStart(6);
}

export class LoadTimes {
  private readonly byName = new Map<string, number[]>();
  private failed = 0;

  add(name: string, ms: number, worked: boolean): void {
    this.byName.set(name, [...(this.byName.get(name) ?? []), ms]);
    this.failed += worked ? 0 : 1;
  }

  /** Calls a second, failures, then a row for each kind of call. */
  report(seconds: number): string {
    const calls = [...this.byName.values()].reduce((sum, list) => sum + list.length, 0);
    const rows = [...this.byName].map(([name, list]) => {
      const sorted = list.toSorted((a, b) => a - b);
      const cells = [String(list.length).padStart(6), msAt(sorted, 0.5), msAt(sorted, 0.95), msAt(sorted, 1)];
      return name.padEnd(22) + cells.join(" ");
    });
    return [
      `${Math.round(calls / seconds)} calls a second, ${this.failed} failed.`,
      `${"".padEnd(22)} calls    p50    p95    max  (ms)`,
      ...rows,
    ].join("\n");
  }
}
