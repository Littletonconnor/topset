import Contracts
import Foundation

/// An injury or limit to work around: "Left shoulder" and "No overhead
/// pressing". Every AI that connects reads these before suggesting exercises.
public struct TrainingLimit: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    /// Where: "Left shoulder". At most 40 characters.
    public var area: String
    /// What to avoid: "No overhead pressing". At most 280 characters.
    public var note: String
    /// When it started, "2026-09-01", if they said.
    public var since: String?

    public init(area: String, note: String, since: String? = nil, id: String = ULID.make()) {
        self.id = id
        self.area = String(area.prefix(40))
        self.note = String(note.prefix(280))
        self.since = since
    }

    /// Reads one line as typed in onboarding: "Left shoulder, no overhead
    /// pressing" becomes the area and what to avoid. Without a comma, colon or
    /// dash the whole line is both. Nil when the line is blank.
    public static func parse(_ line: String) -> TrainingLimit? {
        let text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let separators: Set<Character> = [",", ":", "–", "—", "-"]
        guard let split = text.firstIndex(where: separators.contains) else {
            return TrainingLimit(area: text, note: text)
        }
        let area = text[..<split].trimmingCharacters(in: .whitespaces)
        let rest = text[text.index(after: split)...].trimmingCharacters(in: .whitespaces)
        guard !area.isEmpty, !rest.isEmpty else { return TrainingLimit(area: text, note: text) }
        return TrainingLimit(area: area, note: rest.prefix(1).uppercased() + rest.dropFirst())
    }
}
