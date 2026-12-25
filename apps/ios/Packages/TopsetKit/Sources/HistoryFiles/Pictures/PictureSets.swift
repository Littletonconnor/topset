import Foundation

/// The sets written in one row of text, in the ways apps and notebooks write
/// them: "185 lb × 8 @ 8", "8 reps × 185 lbs", "3 × 8 @ 185", "185 × 8, 8, 7".
struct PictureSets {
    /// The unit a bare number is in, unless the row says otherwise.
    let unit: HistoryFile.Unit

    /// The row's sets, and the text before the first one: a notebook writes the lift there.
    func read(_ text: String) -> (before: String, sets: [PictureLog.LoggedSet]) {
        let text = Self.plain(text)
        if let found = blocks(text) ?? loadsFirst(text) ?? repsFirst(text) ?? repsOnly(text) {
            return (found.before, found.sets.map { marked($0, in: text) })
        }
        return (text, [])
    }

    /// Dashes, crosses and spaces written one way.
    static func plain(_ text: String) -> String {
        var out = text.replacing("×", with: "x").replacing("✕", with: "x").replacing("*", with: "x")
            .replacing("\u{00A0}", with: " ")
        out = out.replacing(#/(\d),(\d{1,2})(?=\s*(?:kg|kgs|x)\b)/#) { "\($0.1).\($0.2)" }
        return out
    }

    /// "3 x 8 @ 185", "3x8 185 lb", "3 sets of 8 at 185": sets, reps, then the load.
    private func blocks(_ text: String) -> (before: String, sets: [PictureLog.LoggedSet])? {
        let pattern =
            #/(?i)(?:^|\s)(\d{1,2})\s*(?:sets?\s*)?(?:x|of)\s*(\d{1,3})\s*(?:reps?)?\s*(?:@|at|x|,|\s|-)\s*(\d{2,4}(?:\.\d{1,2})?)\s*(lbs?|kgs?)?(?![\d.]|\s*(?:x|reps?))/#
        guard let match = text.firstMatch(of: pattern), let count = Int(match.1), let reps = Int(match.2),
            let load = Double(match.3), (1...10).contains(count), (1...50).contains(reps)
        else { return nil }
        // "@ 8" is an effort, not a load.
        guard load > 10 else { return nil }
        let set = PictureLog.LoggedSet(loadLb: pounds(load, match.4), reps: reps)
        return (
            before(text, match.range), (0..<count).map { _ in PictureLog.LoggedSet(loadLb: set.loadLb, reps: reps) }
        )
    }

    /// "185 lb x 8", and the reps of more sets after it: "185 x 8, 8, 7".
    private func loadsFirst(_ text: String) -> (before: String, sets: [PictureLog.LoggedSet])? {
        let pattern =
            #/(?i)(\d{1,4}(?:\.\d{1,2})?)\s*(lbs?|kgs?)?\s*(?:x|for)\s*(\d{1,3})(?![\d.]|\s*(?:lbs?|kgs?)\b)((?:\s*[,\/]\s*\d{1,2}(?![\d.]|\s*(?:x|lbs?|kgs?)))*)/#
        var sets: [PictureLog.LoggedSet] = []
        var start: Range<String.Index>?
        for match in text.matches(of: pattern) {
            guard let load = Double(match.1), let first = Int(match.3) else { continue }
            let more = match.4.split { !$0.isNumber }.compactMap { Int($0) }
            for reps in [first] + more where (1...100).contains(reps) {
                sets.append(PictureLog.LoggedSet(loadLb: load > 0 ? pounds(load, match.2) : nil, reps: reps))
            }
            if start == nil { start = match.range }
        }
        return start.map { (before(text, $0), sets) }.flatMap { $0.1.isEmpty ? nil : $0 }
    }

    /// "8 reps x 185 lb", "8 x 185 lb", "8 reps 185 lb": the unit says which number is the load.
    private func repsFirst(_ text: String) -> (before: String, sets: [PictureLog.LoggedSet])? {
        let pattern =
            #/(?i)(\d{1,3})\s*(?:reps?\s*(?:x|at|@|of|with|·|•|-)?|x|@)\s*(\d{1,4}(?:\.\d{1,2})?)\s*(lbs?|kgs?)\b/#
        let matches = text.matches(of: pattern)
        let sets = matches.compactMap { match -> PictureLog.LoggedSet? in
            guard let reps = Int(match.1), let load = Double(match.2), (1...100).contains(reps) else { return nil }
            return PictureLog.LoggedSet(loadLb: load > 0 ? pounds(load, match.3) : nil, reps: reps)
        }
        guard let first = matches.first, !sets.isEmpty else { return nil }
        return (before(text, first.range), sets)
    }

    /// "12 reps", "x 12": a lift with no weight.
    private func repsOnly(_ text: String) -> (before: String, sets: [PictureLog.LoggedSet])? {
        let pattern = #/(?i)(?:(?:^|\s)x\s*(\d{1,3})(?:\s*reps?)?|(?:^|\s)(\d{1,3})\s*reps?)\s*(?=$|@|\(|rpe|rir)/#
        guard let match = text.firstMatch(of: pattern), let reps = (match.1 ?? match.2).flatMap({ Int($0) }),
            (1...100).contains(reps)
        else { return nil }
        return (before(text, match.range), [PictureLog.LoggedSet(loadLb: nil, reps: reps)])
    }

    /// The effort and warm-up mark in the row, which stand for each set in it.
    private func marked(_ set: PictureLog.LoggedSet, in text: String) -> PictureLog.LoggedSet {
        var set = set
        if let match = text.firstMatch(of: #/(?i)(?:rpe\s*|@\s*(?:rpe\s*)?)(\d{1,2}(?:\.5)?)(?![\d.]|\s*(?:lb|kg))/#),
            let value = Double(match.1), (1...10).contains(value)
        {
            set.rpe = HistoryFile.Builder.rpe(value)
        } else if let match = text.firstMatch(of: #/(?i)(?:(\d)\s*rir|rir\s*(\d))/#),
            let left = (match.1 ?? match.2).flatMap({ Double($0) })
        {
            set.rpe = HistoryFile.Builder.rpeFromRIR(left)
        }
        set.isWarmup = text.contains(#/(?i)^\s*w\b|\bwarm-?\s?up\b/#)
        return set
    }

    private func pounds(_ value: Double, _ written: Substring?) -> Double {
        switch written?.lowercased().first {
        case "l": HistoryFile.Unit.pounds.pounds(value)
        case "k": HistoryFile.Unit.kilograms.pounds(value)
        default: unit.pounds(value)
        }
    }

    /// What stands before the first set, without its own number: "Set 1", "1.", "W".
    private func before(_ text: String, _ range: Range<String.Index>) -> String {
        String(text[..<range.lowerBound])
            .replacing(#/(?i)(?:^|\s)(?:set\s*)?(?:\d{1,2}[.):]?|w|d|f)\s*$/#, with: "")
            .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ":-–—·•|,")))
    }
}
