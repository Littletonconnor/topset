import DesignSystem
import Store
import SwiftUI

/// What setup no longer asks, offered under a new lifter's workout for when it
/// helps them: practice, workouts from another app, their gym and their AI. A
/// row leaves once it's done, and Hide puts the rest away for good; each is
/// still in You.
struct StarterSection: View {
    let rows: [StarterRow]
    let onRoute: (HomeRoute) -> Void
    /// These rows are finished with.
    let onDone: ([StarterRow]) -> Void

    var body: some View {
        TitledSection("When you're ready", action: ("Hide", { onDone(rows) })) {
            VStack(spacing: 0) {
                ForEach(rows, id: \.self) { row in
                    if row != rows.first {
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + Self.icon + Space.s3)
                    }
                    Button {
                        open(row)
                    } label: {
                        label(row)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("starter-\(row.rawValue)")
                }
            }
            .cardSurface()
        }
    }

    private static let icon: CGFloat = 30

    private func label(_ row: StarterRow) -> some View {
        HStack(spacing: Space.s3) {
            RowIcon(Self.symbol(row)).frame(width: Self.icon).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Self.title(row)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: Self.detail(row)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
    }

    private func open(_ row: StarterRow) {
        switch row {
        case .practice: onRoute(.practice)
        case .history: onRoute(.importHistory)
        case .gym: onRoute(.gym)
        case .ai: onRoute(.connectAI)
        }
        // Looking is enough for these two. Old workouts and an AI leave once they are here.
        if row == .practice || row == .gym { onDone([row]) }
    }

    static func symbol(_ row: StarterRow) -> String {
        switch row {
        case .practice: "hand.tap"
        case .history: "square.and.arrow.down"
        case .gym: "dumbbell"
        case .ai: "sparkles"
        }
    }

    static func title(_ row: StarterRow) -> String {
        switch row {
        case .practice: String(localized: "Practice logging a set")
        case .history: String(localized: "Bring your old workouts")
        case .gym: String(localized: "Check your gym")
        case .ai: String(localized: "Connect your AI")
        }
    }

    static func detail(_ row: StarterRow) -> String {
        switch row {
        case .practice: String(localized: "One minute on a made-up bench workout")
        case .history: String(localized: "From MacroFactor, Strong, Hevy, Fitbod or a file")
        case .gym: String(localized: "Weights round to the plates and dumbbells you have")
        case .ai: String(localized: "Claude, ChatGPT and others can read your log and draft programs")
        }
    }
}

#Preview {
    StarterSection(rows: StarterRow.allCases, onRoute: { _ in }, onDone: { _ in })
        .padding()
        .background(Palette.bg)
}
