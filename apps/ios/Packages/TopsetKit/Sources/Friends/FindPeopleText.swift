import Contracts
import Foundation

/// The words on Find people, and who a search finds.
enum FindPeopleText {
    /// "214 lifters", or the page's name before the first read.
    static func lifters(_ count: Int?) -> String {
        switch count {
        case nil: String(localized: "Find people")
        case 1: String(localized: "1 lifter")
        case let count?: String(localized: "\(count.formatted()) lifters")
        }
    }

    /// Why the list is shorter than the count: nobody is listed before their own phone has told them. Nil when nobody
    /// is still to hear.
    static func toCome(_ people: FindPeopleRecord) -> String? {
        switch people.toCome {
        case ..<1: nil
        case 1: String(localized: "1 more shows here once Topset has told them.")
        case let more: String(localized: "\(more.formatted()) more show here once Topset has told them.")
        }
    }

    /// "No Jordan yet".
    static func nobody(_ query: String) -> String {
        String(localized: "No \(query.trimmingCharacters(in: .whitespaces)) yet")
    }

    /// Everyone whose first name or last initial starts with what was typed, accents and capitals aside. A whole last
    /// name finds those its initial fits: "sam rodriguez" finds Sam R.
    static func matches(_ people: [FindPeopleRecord.Person], _ query: String) -> [FindPeopleRecord.Person] {
        let typed = words(query)
        guard let first = typed.first else { return [] }
        return people.filter { person in
            let name = words(person.name)
            guard typed.count > 1, let last = typed.last else { return name.contains { $0.hasPrefix(first) } }
            return name.first?.hasPrefix(first) == true && name.count > 1 && name.last?.first == last.first
        }
    }

    private static func words(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: \.isWhitespace).map(String.init)
    }
}
