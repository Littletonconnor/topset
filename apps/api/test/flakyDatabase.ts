// A database that can go down: a relay in front of the test Postgres that
// passes everything on, refuses connections, or goes silent without closing
// them, the way a database behind a dead network does.
import { connect, createServer } from "node:net";
import type { AddressInfo, Socket } from "node:net";

export interface FlakyDatabase {
  /** The test database's address, through the relay. */
  readonly url: string;
  /** Closes every connection and refuses new ones. */
  readonly refuse: () => void;
  /** Swallows everything on the connections open now. New ones work, as after a network came back. */
  readonly goSilent: () => void;
  readonly recover: () => void;
  readonly close: () => Promise<void>;
}

type Pair = readonly [near: Socket, far: Socket];

/** Passes everything between two sockets, and closes each when the other does. */
function join(pair: Pair, pairs: Set<Pair>): void {
  const [near, far] = pair;
  pairs.add(pair);
  near.pipe(far);
  far.pipe(near);
  for (const socket of pair) {
    socket.on("error", () => undefined);
    socket.on("close", () => {
      near.destroy();
      far.destroy();
      pairs.delete(pair);
    });
  }
}

export async function flakyDatabase(databaseUrl: string): Promise<FlakyDatabase> {
  const target = new URL(databaseUrl);
  const port = target.port === "" ? 5432 : Number(target.port);
  const pairs = new Set<Pair>();
  let refusing = false;
  const relay = createServer((near) => {
    if (refusing) {
      near.resetAndDestroy();
      return;
    }
    const far = connect(port, target.hostname);
    join([near, far], pairs);
  });
  await new Promise<void>((resolve) => {
    relay.listen(0, "127.0.0.1", resolve);
  });
  const url = new URL(databaseUrl);
  url.hostname = "127.0.0.1";
  // A listening TCP server's address is always an object.
  url.port = String((relay.address() as AddressInfo).port);
  const hangUp = () => {
    for (const [near] of pairs) {
      near.destroy();
    }
  };
  return {
    url: url.toString(),
    refuse: () => {
      refusing = true;
      hangUp();
    },
    goSilent: () => {
      for (const [near, far] of pairs) {
        near.unpipe(far);
        far.unpipe(near);
        near.on("data", () => undefined);
        far.on("data", () => undefined);
      }
    },
    recover: () => {
      refusing = false;
    },
    close: async () =>
      new Promise((resolve) => {
        relay.close(() => {
          resolve();
        });
        hangUp();
      }),
  };
}
