import DesignSystem
import Foundation
import Store

/// What stands over and under a lift's pins.
nonisolated extension LiftPins {
    /// Every number stands over its pin up to here, then the first and the latest alone.
    private static let allNumbers = 6
    /// Their characters side by side, past which "106.5" runs into "113.5".
    private static let numberRoom = 25
    /// Every day stands under its pin up to here.
    private static let allDays = 7

    /// The pins as DesignSystem draws them.
    func drawn(calendar: Calendar = .iso) -> [LoadPins.Pin] {
        let names = names(calendar)
        let done = pins.filter { $0.best != nil }.map(\.id)
        let ends = Set([done.first, done.last].compactMap(\.self))
        let longest = pins.compactMap { $0.best.map { measure.number($0.value).count } }.max() ?? 0
        let showsAll = pins.count <= Self.allNumbers && longest * pins.count <= Self.numberRoom
        return pins.map { pin in
            LoadPins.Pin(
                id: pin.id, value: pin.best.map { Self.height($0, measure) } ?? 0, added: pin.added,
                tallest: tallest, plate: plate,
                // A friend's strength has no number while their weights are yet to show.
                number: measure == .gain ? nil : pin.best.map { measure.number($0.value) },
                showsNumber: showsAll || ends.contains(pin.id), name: names[pin.id],
                note: pins.count > Self.allDays || each != .workout ? nil : pin.best?.reps.map { "× \($0)" },
                dots: each == .week || each == .month ? pin.dots.count : 0)
        }
    }

    /// "Dec 7", "14"; "Jul" or "J"; "2025" where a year starts.
    private func names(_ calendar: Calendar) -> [Int: String] {
        var names: [Int: String] = [:]
        var before: Date?
        for pin in pins {
            let isNew = before.map { !calendar.isDate($0, equalTo: pin.start, toGranularity: .month) } ?? true
            before = pin.start
            switch each {
            case .workout, .week:
                let isEnd = pin.id == 0 || pin.id == pins.count - 1
                guard pins.count <= Self.allDays || isEnd else { continue }
                let saysMonth = pin.id == 0 || (pins.count > Self.allDays ? isEnd : isNew && pins.count < Self.allDays)
                names[pin.id] =
                    saysMonth
                    ? pin.start.formatted(.dateTime.month(.abbreviated).day()) : pin.start.formatted(.dateTime.day())
            case .month:
                names[pin.id] = pin.start.formatted(
                    .dateTime.month(pins.count <= Self.allNumbers ? .abbreviated : .narrow))
            case .quarter:
                guard pin.id == 0 || calendar.component(.month, from: pin.start) == 1 else { continue }
                // The first year's few months give way when the next year starts right beside them.
                if names[pin.id - 1] != nil { names[pin.id - 1] = nil }
                names[pin.id] = pin.start.formatted(.dateTime.year())
            case .year:
                let year = pin.start.formatted(.dateTime.year())
                names[pin.id] = pins.count <= Self.allNumbers ? year : String(year.suffix(2))
            }
        }
        return names
    }

    /// "A dot for each workout", at the end of the ground: what the picture can't say for itself.
    /// - Parameter friend: "Maya", on a friend's page.
    func caption(friend: String? = nil) -> String? {
        guard !pins.isEmpty else { return nil }
        switch each {
        case .week, .month: return String(localized: "A dot for each workout")
        case .quarter: return String(localized: "A pin for every 3 months")
        case .year: return String(localized: "A pin for each year")
        case .workout: break
        }
        switch measure {
        case .help: return pins.count > 1 ? String(localized: "Shorter is less help") : nil
        case .reps where plate == 1: return String(localized: "A plate for each rep")
        case .hold where plate < 60: return String(localized: "A plate for each \(plate.formatted()) seconds")
        default:
            guard pins.contains(where: { $0.added > 0 }) else { return nil }
            return friend.map { String(localized: "Gold is what \($0) added") }
                ?? String(localized: "Gold is what you added")
        }
    }

    /// "April", "the week of Dec 7" or "Jan to Mar 2025": what a pin of many workouts covers.
    func time(_ pin: Pin, now: Date = .now, calendar: Calendar = .iso) -> String {
        let isThisYear = calendar.isDate(pin.start, equalTo: now, toGranularity: .year)
        switch each {
        case .workout, .week:
            return String(localized: "the week of \(pin.start.formatted(.dateTime.month(.abbreviated).day()))")
        case .month:
            let month = Date.FormatStyle.dateTime.month(.wide)
            return pin.start.formatted(isThisYear ? month : month.year())
        case .quarter:
            let last = calendar.date(byAdding: .month, value: 2, to: pin.start) ?? pin.start
            let month = Date.FormatStyle.dateTime.month(.abbreviated)
            return String(localized: "\(pin.start.formatted(month)) to \(last.formatted(month.year()))")
        case .year: return pin.start.formatted(.dateTime.year())
        }
    }
}
