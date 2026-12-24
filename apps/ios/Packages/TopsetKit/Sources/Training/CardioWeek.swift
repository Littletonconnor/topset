// A lifter's weeks of cardio in time, the one measure every kind shares: how
// long they rode, ran, walked and did everything else each Monday to Sunday.

/// One Monday-to-Sunday week of cardio.
public struct CardioWeek: Hashable, Sendable, Identifiable {
    /// One piece of cardio: its day, its time and which it was.
    public struct Piece: Hashable, Sendable {
        public var localDate: String
        public var seconds: Double
        public var family: CardioFamily

        public init(localDate: String, seconds: Double, family: CardioFamily) {
            self.localDate = localDate
            self.seconds = seconds
            self.family = family
        }
    }

    /// The week's Monday, "2026-12-21".
    public let monday: String
    private var times: [CardioFamily: Double] = [:]
    private var counts: [CardioFamily: Int] = [:]

    public var id: String { monday }
    public var seconds: Double { times.values.reduce(0, +) }

    public init(monday: String) { self.monday = monday }

    public func seconds(_ family: CardioFamily) -> Double { times[family] ?? 0 }
    public func count(_ family: CardioFamily) -> Int { counts[family] ?? 0 }

    /// The last `count` weeks up to the one `today` is in, oldest first. A
    /// week with nothing in it is there with zeros, so a chart keeps its gap.
    public static func last(_ count: Int, of pieces: [Piece], through today: String) -> [CardioWeek] {
        let thisMonday = LocalDay.weekStart(today)
        var weeks = (0..<max(count, 0)).reversed().map {
            CardioWeek(monday: LocalDay.adding(-7 * $0, to: thisMonday))
        }
        for piece in pieces {
            let ago = LocalDay.daysBetween(LocalDay.weekStart(piece.localDate), thisMonday) / 7
            guard ago >= 0, ago < weeks.count else { continue }
            weeks[weeks.count - 1 - ago].times[piece.family, default: 0] += piece.seconds
            weeks[weeks.count - 1 - ago].counts[piece.family, default: 0] += 1
        }
        return weeks
    }
}
