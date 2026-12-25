import Foundation
import Training

extension HistoryFile {
    /// What the share card says about a file before Topset opens: how many
    /// workouts, which days, and the best recent set of the lifts done most.
    public struct Glance: Sendable, Equatable {
        public struct Lift: Sendable, Equatable, Identifiable {
            /// The name the lifter's old app gives it.
            public let name: String
            /// "185 lb × 8", in the file's own unit.
            public let best: String
            public var id: String { name }
        }

        public let source: Source
        public let workouts: Int
        /// "Nov 3 to Dec 21", or months and years once it goes back further.
        public let span: String
        public let lifts: [Lift]
    }

    /// What reading a shared file found.
    public enum Look: Sendable, Equatable {
        case ready(Glance)
        /// Not an export of workouts, and why.
        case notWorkouts(Problem)
        /// Too large to read inside another app, or unreadable there: Topset reads it.
        case later
    }

    /// The share extension has about 120 MB to work in, and a workbook unzips
    /// to many times its size. Years of sets are under this.
    static let glanceBytes = 2_000_000
    static let glanceLifts = 3
    /// Only sets this recent, back from the last workout, count as recent.
    static let recentWindow: TimeInterval = 8 * 7 * 86_400

    /// Reads a waiting file for the share card, off the main actor.
    @concurrent
    public static func look(at url: URL) async -> Look {
        // A file that can't be read here still waits for Topset, which says what is wrong with it.
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe), data.count <= glanceBytes else {
            return .later
        }
        do throws(Problem) {
            let file = try read(data)
            return file.workouts.isEmpty ? .notWorkouts(.empty) : .ready(file.glance())
        } catch {
            return .notWorkouts(error)
        }
    }

    func glance(now: Date = .now, calendar: Calendar = .current) -> Glance {
        let days = workouts.map(\.startedAt)
        let last = days.max() ?? now
        return Glance(
            source: source, workouts: workouts.count,
            span: Self.span(from: days.min() ?? now, to: last, now: now, calendar: calendar),
            lifts: bestLifts(since: last.addingTimeInterval(-Self.recentWindow)))
    }

    /// The lifts with the most working sets, each with its best one.
    private func bestLifts(since: Date) -> [Glance.Lift] {
        var counts: [String: Int] = [:]
        var best: [String: (max: Double, loadLb: Double, reps: Int)] = [:]
        for item in workouts.lazy.filter({ $0.startedAt >= since }).flatMap(\.exercises) {
            for set in item.sets where !set.isWarmup {
                guard let load = set.loadLb, load > 0 else { continue }
                counts[item.name, default: 0] += 1
                let max = E1RM.epley(loadLb: load, reps: set.reps, rir: 0)
                if max > best[item.name]?.max ?? 0 { best[item.name] = (max, load, set.reps) }
            }
        }
        return counts.sorted { $0.value > $1.value || ($0.value == $1.value && $0.key < $1.key) }
            .prefix(Self.glanceLifts)
            .compactMap { name, _ in
                best[name].map { Glance.Lift(name: name, best: "\(loadText($0.loadLb)) × \($0.reps)") }
            }
    }

    /// The load as the file has it. One whose unit nobody wrote down is shown bare.
    private func loadText(_ pounds: Double) -> String {
        switch unit {
        case .pounds: loadLabel(pounds, unit: .pounds)
        case .kilograms: loadLabel(pounds, unit: .kilograms)
        case nil: Training.loadText(pounds, unit: .pounds)
        }
    }

    static func span(from first: Date, to last: Date, now: Date, calendar: Calendar) -> String {
        let recent = (calendar.dateComponents([.month], from: first, to: now).month ?? 12) < 12
        var style = recent ? Date.FormatStyle.dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).year()
        style.timeZone = calendar.timeZone
        if let locale = calendar.locale { style.locale = locale }
        let from = first.formatted(style)
        let to = last.formatted(style)
        return from == to ? from : String(localized: "\(from) to \(to)")
    }
}
