// Ported from packages/training/src/programFit.ts and fitBody.ts. Fixtures: fit.json.

extension ProgramFit {
    /// Weekly sets a muscle being brought up needs: two over where Topset
    /// starts a muscle for the lifter's experience (8, 10, 12).
    public static let focusFloor: [Experience: Double] = [.new: 10, .intermediate: 12, .advanced: 14]
    /// A muscle being brought up comes within the first this many lifts of a day.
    public static let focusEarly = 2
    /// Fewer sets a new lifter may start a group at.
    public static let newLifterAllowance = 2.0
    /// A program this short only keeps muscle, which takes about 4 sets a group a week.
    public static let stintWeeks = 2
    public static let keepSets = 4.0

    /// The fewest weekly sets a new program gives a group.
    public static func groupFloor(_ range: Bounds, weeks: Int, experience: Experience) -> Double {
        if range.min == 0 { return 0 }
        if weeks <= stintWeeks { return Swift.min(range.min, keepSets) }
        return experience == .new ? range.min - newLifterAllowance : range.min
    }

    static func daysRow(_ input: Input) -> Row {
        let mine = input.lifter.weekdays
        let count = input.days.count
        let tooMany = fix(.days, "Days", "\(count) days a week. You train \(mine.count).", fix: "Drop a day")
        guard input.schedule == "set_days" else {
            return !mine.isEmpty && count > mine.count ? tooMany : ok(.days, "Days", "\(count) a week, any days")
        }
        let used = input.days.compactMap(\.weekday)
        if let twice = used.enumerated().first(where: { used.firstIndex(of: $0.element) != $0.offset })?.element {
            return fix(.days, "Days", "Two days fall on \(name(twice)).", fix: "Move one to another day")
        }
        if !mine.isEmpty, count > mine.count { return tooMany }
        if !mine.isEmpty,
            let off = input.days.first(where: { $0.weekday.map { !mine.contains($0) } ?? false }),
            let weekday = off.weekday
        {
            let move = mine.first { !used.contains($0) }.map { "Move \(off.name) to \(name($0))" }
            return fix(.days, "Days", "\(off.name) is on \(name(weekday)), not one of your days.", fix: move)
        }
        let sorted = weekdays.filter(used.contains).map { String(name($0).prefix(3)) }
        return ok(.days, "Days", "\(count) a week" + (sorted.isEmpty ? "" : ": \(sorted.joined(separator: ", "))"))
    }

    static func timeRow(_ input: Input) -> Row {
        let mins = input.days.map(\.minutes)
        let low = mins.min() ?? 0
        let high = mins.max() ?? 0
        let span = low == high ? "\(low)" : "\(low)–\(high)"
        guard let limit = input.lifter.sessionMinutes else { return ok(.time, "Time", "About \(span) min a day") }
        guard let worst = longest(input, over: limit) else {
            return ok(.time, "Time", "About \(span) min a day. Yours are \(limit).")
        }
        let count = input.days.filter { $0.minutes > limit }.count
        let more = count > 1 ? " and \(count - 1) more" : ""
        let drop = trim(worst, to: limit)
        let change = drop.map { "Drop \($0) \($0 == 1 ? "set" : "sets") from \(worst.name)" }
        let detail = "About \(worst.minutes) min on \(worst.name)\(more). Yours are \(limit)."
        return fix(.time, "Time", detail, fix: change)
    }

    /// The day that runs longest past the lifter's session, the first of any tie.
    static func longest(_ input: Input, over limit: Int) -> Day? {
        input.days.filter { $0.minutes > limit }
            .reduce(nil) { (best: Day?, day) in day.minutes > (best?.minutes ?? 0) ? day : best }
    }

    /// How many sets bring a day back to the lifter's session; nil when no number short of all of them does.
    static func trim(_ day: Day, to limit: Int) -> Int? {
        let sets = day.exercises.reduce(0) { $0 + $1.sets }
        guard sets > 0, day.minutes > 0 else { return nil }
        let drop = Int((Double(day.minutes - limit) / (Double(day.minutes) / Double(sets))).rounded(.up))
        return drop > 0 && drop < sets ? drop : nil
    }

    static func kitRow(_ input: Input) -> Row? {
        guard let gym = input.gym else { return nil }
        let short = input.days.flatMap { $0.exercises.filter { !$0.isInGym } }
        // A lift the lifter took out says more than one that only lacks a machine, so it is named first.
        let removed = short.filter(\.isRemoved)
        guard let first = removed.first ?? short.first else { return ok(.kit, "Equipment", "All in \(gym.name)") }
        let lacking = short.count - max(1, removed.count)
        let more = lacking > 0 ? " \(lacking) more \(lacking == 1 ? "needs" : "need") what \(gym.name) lacks." : ""
        if !removed.isEmpty {
            let others = removed.count - 1
            let out = others > 0 ? " \(others) more \(others == 1 ? "isn't" : "aren't") either." : ""
            let detail = "\(first.name) isn't in \(gym.name).\(out)\(more)"
            return fix(.kit, "Equipment", detail, fix: "Swap \(first.name)")
        }
        let needs = first.missingEquipment.map { $0.replacingAll("_", with: " ") }.joined(separator: ", ")
        return fix(.kit, "Equipment", "\(first.name) needs \(needs).\(more)", fix: "Swap \(first.name)")
    }

    static func limitRows(_ input: Input) -> [Row] {
        input.lifter.constraints.map { limit in
            let title = capitalized(limit.area)
            guard let rule = LimitRules.rule(area: limit.area, note: limit.note) else {
                return Row(check: .limit, title: title, detail: limit.note, status: .note, fix: nil)
            }
            let hits = input.days.flatMap { day in
                day.exercises.filter { $0.movementPattern.map(rule.patterns.contains) ?? false }
                    .map { ($0.name, day.name) }
            }
            guard let first = hits.first else { return ok(.limit, title, "No \(rule.label)") }
            let more = hits.count > 1 ? " and \(hits.count - 1) more" : ""
            return fix(.limit, title, "\(first.0) on \(first.1)\(more)", fix: "Swap \(first.0)")
        }
    }

    static func name(_ weekday: String) -> String { weekdayNames[weekday] ?? weekday }

    static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    /// "side_delts" → "Side delts".
    public static func muscleName(_ raw: String) -> String { capitalized(raw.replacingAll("_", with: " ")) }
}

extension String {
    /// Every `target` replaced, without Foundation.
    func replacingAll(_ target: Character, with replacement: String) -> String {
        reduce(into: "") { out, char in
            if char == target { out += replacement } else { out.append(char) }
        }
    }
}
