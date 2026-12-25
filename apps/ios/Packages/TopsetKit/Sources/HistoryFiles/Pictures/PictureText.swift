/// One piece of text the phone read in a picture, and where it stood. Places
/// run from 0 to 1, from the picture's top left.
public struct PictureText: Sendable, Equatable {
    public let text: String
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    /// How sure the phone is of the letters, 0 to 1.
    public let confidence: Double

    public init(_ text: String, x: Double, y: Double, width: Double, height: Double, confidence: Double = 1) {
        self.text = text
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.confidence = confidence
    }

    var middle: Double { y + height / 2 }
}

/// Text standing side by side in a picture, read left to right: "1", "185" and "8" of a table are one row.
struct PictureRow {
    struct Word {
        let text: String
        /// The word's own middle, across.
        let x: Double
    }

    let text: String
    let words: [Word]
    let confidence: Double

    init(_ pieces: [PictureText]) {
        let pieces = pieces.sorted { $0.x < $1.x }
        text = pieces.map(\.text).joined(separator: " ")
        confidence = pieces.map(\.confidence).min() ?? 1
        words = pieces.flatMap { piece in
            // Letters are about as wide as each other, so a word's place in the text is its place across.
            let perLetter = piece.width / Double(max(piece.text.count, 1))
            var words: [Word] = []
            var start: Int?
            for (index, character) in (Array(piece.text) + [" "]).enumerated() {
                if character == " " {
                    if let from = start {
                        let word = piece.text.dropFirst(from).prefix(index - from)
                        words.append(Word(text: String(word), x: piece.x + perLetter * Double(from + index) / 2))
                    }
                    start = nil
                } else if start == nil {
                    start = index
                }
            }
            return words
        }
    }

    /// The rows of a picture, top to bottom.
    static func rows(_ pieces: [PictureText]) -> [PictureRow] {
        var rows: [[PictureText]] = []
        for piece in pieces.sorted(by: { $0.middle < $1.middle }) {
            if let first = rows.last?.first, abs(piece.middle - first.middle) < min(piece.height, first.height) * 0.6 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        return rows.map(PictureRow.init)
    }
}
