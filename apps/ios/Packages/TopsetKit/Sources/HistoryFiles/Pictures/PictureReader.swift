import Foundation

/// Turns the text of pictures into workouts. Each row is a day, a lift's
/// name, headings, or sets; sets go to the nearest name above them.
public struct PictureReader: Sendable {
    private let unit: HistoryFile.Unit
    private let isLift: @Sendable (String) -> Bool
    private let days: PictureDay

    /// Below this the phone was guessing at the letters.
    static let faint = 0.5

    /// - Parameters:
    ///   - unit: what a bare number is in: the lifter's own unit.
    ///   - isLift: whether Topset knows a name, which tells "Bench Press" from the notes and buttons around it.
    public init(
        unit: HistoryFile.Unit, now: Date = .now, calendar: Calendar = .current,
        isLift: @escaping @Sendable (String) -> Bool
    ) {
        self.unit = unit
        self.isLift = isLift
        days = PictureDay(now: now, calendar: calendar)
    }

    /// The workouts in some pictures, in the order they were picked. A picture
    /// with no day on it carries on from the one before, unless it opens with
    /// another workout's title.
    public func read(_ pictures: [[PictureText]]) -> PictureLog {
        var workouts: [PictureLog.Workout] = []
        for picture in pictures {
            for (index, page) in read(picture).enumerated() {
                var found = page
                if found.lifts.first?.name.isEmpty == true {
                    let unnamed = found.lifts.removeFirst()
                    carryOn(unnamed.sets, from: found, isFirst: index == 0, in: &workouts)
                    if found.lifts.isEmpty { continue }
                }
                if let same = workouts.firstIndex(where: { $0.day != nil && $0.day == found.day }) {
                    join(found, to: &workouts[same])
                } else if index == 0, found.day == nil, let last = workouts.last,
                    found.name == nil || found.name == last.name
                {
                    join(found, to: &workouts[workouts.count - 1])
                } else {
                    workouts.append(found)
                }
            }
        }
        for index in workouts.indices { markOdd(&workouts[index]) }
        return PictureLog(workouts: workouts)
    }

    /// One picture's workouts: a new day under some lifts starts another.
    private func read(_ picture: [PictureText]) -> [PictureLog.Workout] {
        let sets = PictureSets(unit: unit)
        var page = PicturePage(isLift: isLift)
        var table: PictureTable?
        for row in PictureRow.rows(picture) {
            if let headings = PictureTable(headings: row, unit: unit) {
                table = headings
                continue
            }
            var (name, found) = table?.set(in: row).map { ("", [$0]) } ?? sets.read(row.text)
            if found.isEmpty {
                if let day = days.read(row.text) { page.add(day: day) } else { page.add(line: row.text) }
                continue
            }
            if row.confidence < Self.faint { for index in found.indices { found[index].isUnsure = true } }
            if !PicturePage.couldBeName(name) { name = "" }
            page.add(found, under: name)
        }
        return page.workouts
    }

    /// Sets a picture opens with under no name go on from the last lift of the picture before, when it is the same workout.
    private func carryOn(
        _ sets: [PictureLog.LoggedSet], from page: PictureLog.Workout, isFirst: Bool,
        in workouts: inout [PictureLog.Workout]
    ) {
        guard isFirst, let last = workouts.indices.last, let lift = workouts[last].lifts.indices.last,
            page.day == nil || page.day == workouts[last].day
        else { return }
        workouts[last].lifts[lift].carryOn(sets)
    }

    /// Two pictures of one long workout often show a lift twice: the fuller one stands.
    private func join(_ more: PictureLog.Workout, to workout: inout PictureLog.Workout) {
        workout.name = workout.name ?? more.name
        for lift in more.lifts {
            if let index = workout.lifts.firstIndex(where: { $0.name.lowercased() == lift.name.lowercased() }) {
                if lift.sets.count > workout.lifts[index].sets.count { workout.lifts[index].sets = lift.sets }
            } else {
                workout.lifts.append(lift)
            }
        }
    }

    /// A weight far from the lift's others lost or gained a digit: 1850 among 185s.
    private func markOdd(_ workout: inout PictureLog.Workout) {
        for lift in workout.lifts.indices {
            let sets = workout.lifts[lift].sets
            let loads = sets.filter { !$0.isWarmup }.compactMap(\.loadLb).sorted()
            guard !loads.isEmpty else { continue }
            let usual = loads[loads.count / 2]
            for index in sets.indices {
                guard let load = sets[index].loadLb else { continue }
                if load > usual * 2.5 || load > 1_500 || (load < usual / 4 && !sets[index].isWarmup) {
                    workout.lifts[lift].sets[index].isUnsure = true
                }
            }
        }
    }
}
