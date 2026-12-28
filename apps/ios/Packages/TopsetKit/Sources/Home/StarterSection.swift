import DesignSystem
import Store
import SwiftUI
import Training

/// Get set up: what a new lifter may want to do the first time they open the
/// app, as a shelf of cards to swipe. Each is a picture of what it does, and
/// ✕ hides it for good; all of it is still in You.
struct StarterSection: View {
    let rows: [StarterRow]
    /// The lifter's name, for their face on the friend's card.
    let name: String
    /// The practice was closed half way.
    var isPartWay = false
    let onRoute: (HomeRoute) -> Void
    /// Opening this one was enough.
    let onDone: (StarterRow) -> Void
    let onHide: (StarterRow) -> Void

    @Environment(\.skyTime) private var skyTime

    /// Narrow enough that the next card shows at the edge.
    private static let width: CGFloat = 290

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        TitledSection("Get set up") {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s3) {
                    ForEach(rows, id: \.self) { row in
                        card(row, light: light)
                            // The last one left fills the page.
                            .containerRelativeFrame(.horizontal) { page, _ in
                                rows.count == 1 ? page : min(page, Self.width)
                            }
                    }
                }
                // Every card is as tall as the one with the most words.
                .fixedSize(horizontal: false, vertical: true)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private func card(_ row: StarterRow, light: TrailLight) -> some View {
        SetupCard(
            Self.title(row), detail: Self.detail(row, isPartWay: isPartWay), light: light, onOpen: { open(row) },
            onHide: { onHide(row) }
        ) {
            switch row {
            case .friends:
                BallPass(isOpen: true, light: light) { _, size in
                    FriendFace(id: "me", name: name, me: true, size: size, color: .blue)
                }
            case .about: SetupScene(.goal, light: light)
            case .history: SetupScene(.oldWorkouts, light: light)
            case .practice: SetupScene(.practice(button: Self.practiceButton(isPartWay: isPartWay)), light: light)
            case .gym: SetupScene(.gym(metric: WeightUnit.current == .kilograms), light: light)
            case .ai: SetupScene(.ai, light: light)
            }
        }
        .accessibilityIdentifier("starter-\(row.rawValue)")
    }

    private func open(_ row: StarterRow) {
        switch row {
        case .friends: onRoute(.addFriends)
        case .about: onRoute(.aboutYou)
        case .history: onRoute(.importHistory)
        case .practice: onRoute(.practice)
        case .gym: onRoute(.gym)
        case .ai: onRoute(.connectAI)
        }
        // Looking is enough for the gym. The rest leave once they are answered or gone through, or a friend, old
        // workouts or an AI are here.
        if row == .gym { onDone(row) }
    }

    static func practiceButton(isPartWay: Bool) -> String {
        isPartWay ? String(localized: "Continue") : String(localized: "Start")
    }

    static func title(_ row: StarterRow) -> String {
        switch row {
        case .friends: String(localized: "Train with a friend")
        case .about: String(localized: "Set your goal")
        case .history: String(localized: "Lifted before?")
        case .practice: String(localized: "Practice the basics")
        case .gym: String(localized: "Set up your gym")
        case .ai: String(localized: "Connect your AI")
        }
    }

    static func detail(_ row: StarterRow, isPartWay: Bool = false) -> String {
        switch row {
        case .friends: String(localized: "Send a link, then race each week")
        case .about: String(localized: "Your goal and experience set your reps and how fast weights go up")
        case .history:
            String(localized: "Export from Strong, Hevy, Fitbod or MacroFactor, then import it here")
        case .practice:
            isPartWay
                ? String(localized: "Pick up where you left off")
                : String(localized: "Learn how a workout goes on a made-up one")
        case .gym: String(localized: "Get weights you can load with the plates and dumbbells you have")
        case .ai: String(localized: "Claude or ChatGPT can read your log and suggest changes")
        }
    }
}

#Preview {
    ScrollView {
        StarterSection(rows: StarterRow.allCases, name: "Sam", onRoute: { _ in }, onDone: { _ in }, onHide: { _ in })
            .padding()
    }
    .background(Palette.bg)
}
