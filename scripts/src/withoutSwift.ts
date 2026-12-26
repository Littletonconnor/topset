// What a Swift check does on a machine with neither Xcode nor Docker. A Mac
// may skip it, because its owner may only work on the API. Linux may not: a
// skip there let `pnpm verify` pass, and the same check then failed in CI.
export function withoutSwift(platform: string, isCi: boolean): 0 | 1 {
  const maySkip = platform === "darwin" && !isCi;
  process.stderr.write(
    maySkip
      ? "swift: skipped, needs Xcode.\n"
      : "swift: needs Docker, which isn't running. In a cloud session start it with " +
          "`setsid nohup dockerd >/tmp/dockerd.log 2>&1 &`, then run this again.\n",
  );
  return maySkip ? 0 : 1;
}
