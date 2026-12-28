/// A day of the week, Monday first, as the schema spells it.
public enum Weekday: String, Codable, Hashable, Sendable, CaseIterable, Comparable {
    case mon, tue, wed, thu, fri, sat, sun

    /// 1 for Monday through 7 for Sunday.
    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }

    /// "Mon".
    public var short: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    /// "Monday".
    public var name: String {
        switch self {
        case .mon: "Monday"
        case .tue: "Tuesday"
        case .wed: "Wednesday"
        case .thu: "Thursday"
        case .fri: "Friday"
        case .sat: "Saturday"
        case .sun: "Sunday"
        }
    }

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool { lhs.number < rhs.number }
}
