// pnpm format, format:check and lint:swift: swift-format and SwiftLint over
// every Swift file, or over the files named after the command. And the iOS
// package's gen: the Swift API types and client from openapi.json.
//
//   node scripts/swift.ts format [files]        rewrite in place
//   node scripts/swift.ts format:check [files]  fail on any difference
//   node scripts/swift.ts lint [files]          SwiftLint, every finding an error
//   node scripts/swift.ts openapi               write the generated API files
//   node scripts/swift.ts openapi:check         fail if they are out of date
//
// On a Mac the pinned Xcode's tools run directly. On Linux they run in the
// official `swift` Docker image of the version in .swift-version, so a cloud
// agent, Linux CI and a Mac format the same way. With neither, the command
// says so and passes, except in CI, where it fails.
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { openRepo } from "./src/repoFiles.ts";
import { GENERATOR_PACKAGE, OPENAPI_DOCUMENT, OPENAPI_OUTPUTS, joinGenerated } from "./src/swiftOpenApi.ts";
import {
  SWIFTLINT,
  SWIFT_VERSION_FILE,
  XCODE_VERSION_FILE,
  ownedSwiftFiles,
  swiftLintBinary,
  swiftLintBundleUrl,
} from "./src/swiftToolchain.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const pin = (file: string): string => readFileSync(join(root, file), "utf8").trim();

function succeeded(command: string, argv: readonly string[]): boolean {
  return spawnSync(command, argv, { stdio: "ignore" }).status === 0;
}

/** How Swift tools run here: directly with Xcode, in Docker, or not at all. */
function backend(): "xcode" | "docker" | null {
  if (process.platform === "darwin" && succeeded("xcrun", ["--find", "swift-format"])) {
    return "xcode";
  }
  if (process.platform === "linux" && succeeded("docker", ["info"])) {
    return "docker";
  }
  return null;
}

function xcodeEnv(): NodeJS.ProcessEnv {
  const app = `/Applications/Xcode_${pin(XCODE_VERSION_FILE)}.app`;
  return existsSync(app) && process.env.DEVELOPER_DIR === undefined
    ? { ...process.env, DEVELOPER_DIR: `${app}/Contents/Developer` }
    : process.env;
}

/** SwiftLint's pinned release bundle, downloaded once and checked against its checksum. */
function swiftLintDir(): string {
  const dir = join(root, "node_modules", ".cache", "swiftlint", SWIFTLINT.version);
  const marker = join(dir, "SwiftLintBinary.artifactbundle", "info.json");
  if (existsSync(marker)) {
    return dir;
  }
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  const zip = join(dir, "bundle.zip");
  const download = spawnSync("curl", ["-fsSL", "-o", zip, swiftLintBundleUrl(SWIFTLINT.version)], { stdio: "inherit" });
  if (download.status !== 0) {
    throw new Error(`Could not download SwiftLint ${SWIFTLINT.version}.`);
  }
  const sha = createHash("sha256").update(readFileSync(zip)).digest("hex");
  if (sha !== SWIFTLINT.sha256) {
    rmSync(dir, { recursive: true, force: true });
    throw new Error(`SwiftLint ${SWIFTLINT.version} has checksum ${sha}, not the pinned ${SWIFTLINT.sha256}.`);
  }
  spawnSync("unzip", ["-q", "-o", zip, "-d", dir], { stdio: "inherit" });
  return dir;
}

function run(tool: "xcode" | "docker", argv: readonly string[], mounts: readonly string[] = []): number {
  if (tool === "xcode") {
    const [command = "", ...rest] = argv;
    return spawnSync(command, rest, { cwd: root, stdio: "inherit", env: xcodeEnv() }).status ?? 1;
  }
  const user = `${process.getuid?.() ?? 0}:${process.getgid?.() ?? 0}`;
  const volumes = [
    ...[root, ...mounts].flatMap((dir) => ["-v", `${dir}:${dir}`]),
    ...proxyCertificates().flatMap((dir) => ["-v", `${dir}:${dir}:ro`]),
  ];
  // The Ubuntu 24.04 build: SwiftLint's Linux binary links libxml2.so.2, which 26.04 images lack.
  const image = `swift:${pin(SWIFT_VERSION_FILE)}-noble`;
  const docker = [
    "run",
    "--rm",
    "--user",
    user,
    "-e",
    "HOME=/tmp",
    ...proxyFlags(),
    ...volumes,
    "-w",
    root,
    image,
    ...argv,
  ];
  return spawnSync("docker", docker, { stdio: "inherit" }).status ?? 1;
}

const PROXY_VARIABLES = ["HTTPS_PROXY", "HTTP_PROXY", "NO_PROXY", "SSL_CERT_FILE", "GIT_SSL_CAINFO"];

/** Behind an HTTPS proxy, as in a cloud sandbox, the container shares the host's network and proxy settings. */
function proxyFlags(): string[] {
  const set = PROXY_VARIABLES.filter((name) => process.env[name] !== undefined);
  return set.length === 0 ? [] : ["--network", "host", ...set.flatMap((name) => ["-e", name])];
}

function proxyCertificates(): string[] {
  const files = ["SSL_CERT_FILE", "GIT_SSL_CAINFO"].flatMap((name) => process.env[name] ?? []);
  return [...new Set(files.map((file) => dirname(file)))];
}

function formatter(tool: "xcode" | "docker"): string[] {
  return tool === "xcode" ? ["xcrun", "swift-format"] : ["swift", "format"];
}

function swiftLint(tool: "xcode" | "docker", files: readonly string[]): number {
  const dir = swiftLintDir();
  const binary = swiftLintBinary(process.platform, process.arch);
  if (binary === null) {
    throw new Error(`SwiftLint has no build for ${process.platform}.`);
  }
  const argv = [join(dir, binary), "lint", "--quiet", "--no-cache", "--force-exclude", ...files];
  return run(tool, argv, [dir]);
}

/** Builds the pinned generator (once; later builds are incremental), runs it per output, and joins each result. */
function openApi(tool: "xcode" | "docker", check: boolean): number {
  const work = join(root, GENERATOR_PACKAGE, ".build", "gen");
  rmSync(work, { recursive: true, force: true });
  const binary = `${GENERATOR_PACKAGE}/.build/release/swift-openapi-generator`;
  const steps = [`swift build -q -c release --package-path ${GENERATOR_PACKAGE} --product swift-openapi-generator`];
  for (const output of OPENAPI_OUTPUTS) {
    mkdirSync(join(work, output.mode), { recursive: true });
    writeFileSync(join(work, `${output.mode}.yaml`), `${output.config}\n`);
    const out = relative(root, join(work, output.mode));
    // The generator prints its whole configuration; show it only when it fails.
    const generate = `${binary} generate ${OPENAPI_DOCUMENT} --config ${out}.yaml --output-directory ${out}`;
    steps.push(`{ log=$(${generate} 2>&1) || { echo "$log" >&2; false; }; }`);
  }
  const status = run(tool, ["bash", "-c", steps.join(" && ")]);
  if (status !== 0) {
    return status;
  }
  const stale = OPENAPI_OUTPUTS.filter((output) => {
    const dir = join(work, output.mode);
    const files = Object.fromEntries(readdirSync(dir).map((name) => [name, readFileSync(join(dir, name), "utf8")]));
    const text = joinGenerated(files);
    const path = join(root, output.file);
    const current = existsSync(path) ? readFileSync(path, "utf8") : null;
    if (!check && current !== text) {
      mkdirSync(dirname(path), { recursive: true });
      writeFileSync(path, text);
    }
    return current !== text;
  });
  if (check && stale.length > 0) {
    process.stderr.write(`Out of date: ${stale.map((output) => output.file).join(", ")}. Run pnpm gen.\n`);
    return 1;
  }
  return 0;
}

const [command = "", ...named] = process.argv.slice(2);
const cwd = process.env.INIT_CWD ?? process.cwd();
const owned = ownedSwiftFiles(openRepo(root).files);
const files =
  named.length === 0
    ? owned
    : ownedSwiftFiles(named.map((file) => relative(root, resolve(cwd, file)))).filter((file) => owned.includes(file));
const tool = backend();

const openApiCommand = command === "openapi" || command === "openapi:check";

if (!["format", "format:check", "lint"].includes(command) && !openApiCommand) {
  process.stderr.write("usage: node scripts/swift.ts format|format:check|lint [files] | openapi[:check]\n");
  process.exitCode = 64;
} else if (files.length === 0 && !openApiCommand) {
  process.exitCode = 0;
} else if (tool === null) {
  const why = "swift: skipped, needs Xcode on a Mac or Docker on Linux.";
  process.stderr.write(`${why}${process.env.CI === undefined ? "" : " CI must run it."}\n`);
  process.exitCode = process.env.CI === undefined ? 0 : 1;
} else if (openApiCommand) {
  process.exitCode = openApi(tool, command === "openapi:check");
} else if (command === "lint") {
  process.exitCode = swiftLint(tool, files);
} else {
  const mode = command === "format" ? ["format", "--in-place"] : ["lint", "--strict"];
  process.exitCode = run(tool, [...formatter(tool), ...mode, "--parallel", ...files]);
}
