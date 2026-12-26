// Swift source with what is not code taken out, so a check that reads names
// never finds one in a comment or in the words of a string. Code inside a
// string, "\(like.this)", stays.

const IN_CODE = /\/\/[^\n]*|\/\*[\s\S]*?\*\/|#"[\s\S]*?"#|"""|"|[()]|[^"/#()]+|[\s\S]/y;
const IN_STRING = /\\\(|\\[\s\S]|"""|"|\n|[^"\\\n]+/y;

/** A comment, or a raw string, which holds no code. */
const DROPPED = /^(?:\/[/*]|#")/;

/** What the reader is inside: a string and the quotes that end it, or code and how many parentheses are open. */
type Place = { readonly quotes: string } | { readonly quotes: null; open: number };

/** What a piece of a string leaves behind, moving in or out of the string. */
function readString(places: Place[], quotes: string, piece: string): string {
  if (piece === quotes) {
    places.pop();
    return "";
  }
  if (piece === String.raw`\(`) {
    places.push({ quotes: null, open: 1 });
    return " (";
  }
  return piece === "\n" ? "\n" : "";
}

/** What a piece of code leaves behind: itself, or nothing for a comment. */
function readCode(places: Place[], place: { open: number }, piece: string): string {
  if (piece === '"' || piece === '"""') {
    places.push({ quotes: piece });
    return '""';
  }
  if (piece === "(" || piece === ")") {
    place.open += piece === "(" ? 1 : -1;
    if (place.open === 0 && places.length > 1) {
      places.pop();
    }
    return piece;
  }
  const kept = piece.startsWith('#"') ? '""' : "";
  return DROPPED.test(piece) ? `${kept}${piece.replaceAll(/[^\n]/g, "")}` : piece;
}

/** The text with comments and the words of strings removed and every line kept. */
export function swiftCode(text: string): string {
  const places: Place[] = [{ quotes: null, open: 0 }];
  let code = "";
  for (let at = 0; at < text.length;) {
    const place = places.at(-1) ?? { quotes: null, open: 0 };
    const pattern = place.quotes === null ? IN_CODE : IN_STRING;
    pattern.lastIndex = at;
    const piece = pattern.exec(text)?.[0] ?? text.charAt(at);
    at += piece.length;
    code += place.quotes === null ? readCode(places, place, piece) : readString(places, place.quotes, piece);
  }
  return code;
}
