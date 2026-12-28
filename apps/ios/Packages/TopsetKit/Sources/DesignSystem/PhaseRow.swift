import SwiftUI

/// One phase of a program in a list: the lift it opens with, its name, when it
/// runs, and that lift's sets and reps, which is what changes from one phase to
/// the next. The one running now says so in place of a chevron.
public struct PhaseRow: View {
    /// What the row ends with: a chevron, "Now", or nothing for the page already open.
    public enum Mark: Sendable { case opens, now, none }

    private let liftID: String?
    private let name: String
    private let when: String
    private let work: String?
    private let mark: Mark

    /// Where the words start, for a divider between two rows.
    public static let inset: CGFloat = Space.s4 + 48 + Space.s3

    /// - Parameter work: "Back Squat 4 × 6–8".
    public init(_ name: String, liftID: String?, when: String, work: String?, mark: Mark = .opens) {
        self.name = name
        self.liftID = liftID
        self.when = when
        self.work = work
        self.mark = mark
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            if let liftID { ExerciseIcon(liftID, size: 48) }
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: when).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if let work {
                    Text(verbatim: work).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            switch mark {
            case .opens: Chevron()
            case .now: Badge(verbatim: String(localized: "Now"))
            case .none: EmptyView()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
