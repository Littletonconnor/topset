// A QR code of one of Topset's links, for a page open on a computer: the
// lifter points an iPhone at it. Every link Topset sends fits one size of code,
// version 3 with a quarter of it spare for a bad picture (ISO/IEC 18004), so
// this draws only that size.

/** Modules on a side. */
const SIDE = 29;
/** Bytes of data in the code, then the bytes that repair it. */
const DATA_BYTES = 44;
const REPAIR_BYTES = 26;
/** The longest link that fits: the data less its 12-bit header and 4-bit end. */
const LINK_BYTES = 42;
/** Error correction M with mask 0, already carrying its own repair bits. */
const FORMAT = 0b101_0100_0001_0010;

type Grid = (boolean | null)[][];

/** Multiplies in GF(256) with the QR polynomial. */
function times(a: number, b: number): number {
  let product = 0;
  for (let bit = 7; bit >= 0; bit -= 1) {
    product = (product << 1) ^ ((product >> 7) * 285) ^ (((b >> bit) & 1) * a);
  }
  return product;
}

/** The Reed–Solomon bytes a reader repairs the data with. */
function repairBytes(data: readonly number[]): number[] {
  let divisor = [1];
  for (let i = 0, root = 1; i < REPAIR_BYTES; i += 1, root = times(root, 2)) {
    const shifted = [...divisor, 0];
    divisor = shifted.map((value, at) => value ^ times(divisor[at - 1] ?? 0, root));
  }
  return data.reduce<number[]>(
    (left, byte) => {
      const factor = byte ^ (left[0] ?? 0);
      return divisor.slice(1).map((value, at) => (left[at + 1] ?? 0) ^ times(value, factor));
    },
    Array.from({ length: REPAIR_BYTES }, () => 0),
  );
}

/** The link as the code's bits: how it's written, its length, its bytes, the filler and the repair bytes. */
function bitsOf(link: string): boolean[] {
  const bytes = [...new TextEncoder().encode(link)];
  if (bytes.length > LINK_BYTES) {
    throw new Error("A link this long needs a larger QR code.");
  }
  const nibbles = [4, bytes.length >> 4, bytes.length & 15, ...bytes.flatMap((byte) => [byte >> 4, byte & 15]), 0];
  const data = Array.from({ length: DATA_BYTES }, (_, at) => {
    const high = nibbles[at * 2];
    const filler = (at - bytes.length) % 2 === 0 ? 236 : 17;
    return high === undefined ? filler : (high << 4) | (nibbles[at * 2 + 1] ?? 0);
  });
  return [...data, ...repairBytes(data)].flatMap((byte) =>
    Array.from({ length: 8 }, (_, bit) => ((byte >> (7 - bit)) & 1) === 1),
  );
}

/** Rings around a centre: the shapes a camera finds the code by. */
function stamp(grid: Grid, centre: { row: number; column: number }, dark: readonly boolean[]): void {
  const reach = dark.length - 1;
  for (let down = -reach; down <= reach; down += 1) {
    for (let across = -reach; across <= reach; across += 1) {
      const line = grid[centre.row + down];
      const column = centre.column + across;
      if (line !== undefined && column >= 0 && column < SIDE) {
        line[column] = dark[Math.max(Math.abs(down), Math.abs(across))] ?? false;
      }
    }
  }
}

/** Everything that is the same in every code of this size. */
function frame(): Grid {
  const grid: Grid = Array.from({ length: SIDE }, (_row, row) =>
    Array.from({ length: SIDE }, (_column, column) => {
      if (row === 6) {
        return column % 2 === 0;
      }
      return column === 6 ? row % 2 === 0 : null;
    }),
  );
  const finder = [true, true, false, true, false];
  stamp(grid, { row: 3, column: 3 }, finder);
  stamp(grid, { row: 3, column: SIDE - 4 }, finder);
  stamp(grid, { row: SIDE - 4, column: 3 }, finder);
  stamp(grid, { row: SIDE - 7, column: SIDE - 7 }, [true, false, true]);
  const set = (row: number, column: number, dark: boolean): void => {
    const line = grid[row];
    if (line !== undefined) {
      line[column] = dark;
    }
  };
  // The format goes in twice, around the top left corner and split over the other two.
  const beside = [0, 1, 2, 3, 4, 5, 7, 8];
  for (let bit = 0; bit < 15; bit += 1) {
    const dark = ((FORMAT >> bit) & 1) === 1;
    if (bit < 8) {
      set(beside[bit] ?? 0, 8, dark);
      set(8, SIDE - 1 - bit, dark);
    } else {
      set(8, beside[14 - bit] ?? 0, dark);
      set(SIDE - 15 + bit, 8, dark);
    }
  }
  set(SIDE - 8, 8, true);
  return grid;
}

/** Column pairs from the right edge, up one and down the next, stepping over the timing column. */
function* path(): Generator<{ row: number; column: number }> {
  let up = true;
  for (let right = SIDE - 1; right > 0; right -= right === 8 ? 3 : 2) {
    for (let step = 0; step < SIDE; step += 1) {
      const row = up ? SIDE - 1 - step : step;
      yield { row, column: right };
      yield { row, column: right - 1 };
    }
    up = !up;
  }
}

/** The code's rows, true where it is dark. */
export function qrRows(link: string): readonly (readonly boolean[])[] {
  const grid = frame();
  const bits = bitsOf(link);
  let next = 0;
  for (const { row, column } of path()) {
    const line = grid[row];
    if (line?.[column] === null) {
      // Mask 0 turns over every other module, so no part of the code is one flat colour.
      line[column] = (bits[next] ?? false) !== ((row + column) % 2 === 0);
      next += 1;
    }
  }
  return grid.map((line) => line.map((dark) => dark === true));
}

/** The code as a drawing, dark on whatever is behind it. */
export function qrSvg(link: string): string {
  const cells = qrRows(link).flatMap((line, row) =>
    line.flatMap((dark, column) => (dark ? [`M${column} ${row}h1v1h-1z`] : [])),
  );
  return `<svg viewBox="0 0 ${SIDE} ${SIDE}" shape-rendering="crispEdges" role="img" aria-label="QR code"><path d="${cells.join("")}"/></svg>`;
}
