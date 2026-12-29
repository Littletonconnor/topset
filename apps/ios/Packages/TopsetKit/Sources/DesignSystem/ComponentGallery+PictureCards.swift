import SwiftUI

/// The leaderboard's gold card, and plates seen from the side, with fixed content.
extension ComponentGallery {
    /// The cup in front of its plate, and someone doing the lift of a record.
    @MainActor static var goldCards: some View {
        VStack(spacing: Space.s3) {
            GoldCard("Leaderboard", detail: "2 trophies to catch Maya", picture: .cup(.open))
            GoldCard("Leaderboard", detail: "You hold the squat record", picture: .lift("back-squat"))
        }
    }

    /// Plates seen from the side: a muscle's sets, and whole bars.
    @MainActor static var loadsEdgeOn: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                SetSleeve(done: 12, target: 16, most: 16).frame(width: 180, height: 22)
                SetSleeve(done: 9, target: 10, most: 16).frame(width: 180, height: 22)
                frontBar([45, 45, 45, 25], metric: false)
                frontBar([25, 20, 10, 2.5], metric: true)
                frontBar([], metric: false)
            }
        }
    }

    @MainActor private static func frontBar(_ plates: [Double], metric: Bool) -> some View {
        FrontBar(plates: plates.map { WeightPlate($0, metric: metric) }).frame(width: 220, height: 44)
    }
}

/// Waiting on you's cards: each kind of picture, at each hour.
extension ComponentGallery {
    @MainActor static var waitingCards: some View {
        VStack(spacing: Space.s3) {
            waitingCard(
                .init(
                    id: "week", title: "How week 3 went", detail: "Next week could go lighter", button: "See",
                    picture: .lift("back-squat")
                ) {})
            waitingCard(
                .init(
                    id: "draft", title: "Strength 2", detail: "Claude · new program", button: "Review",
                    picture: .lift("deadlift"), client: "claude"
                ) {}, light: .dusk)
            waitingCard(
                .init(
                    id: "sore", title: "Shoulder feeling better?", detail: "Bring Bench Press back", button: "Yes",
                    picture: .lift("barbell-bench-press"), decline: .init("No") {}
                ) {})
            waitingCard(
                .init(
                    id: "ask", title: "Maya turned on Most miles", detail: "A new one starts every Monday",
                    button: "Join",
                    picture: .person { Circle().fill(Palette.plateYellow).frame(width: $0, height: $0) },
                    decline: .init("Not now") {}
                ) {})
            waitingCard(
                .init(
                    id: "won", title: "Riley won Walks and runs", detail: "by 4.5 mi", button: "See",
                    picture: .cup(.init("figure.run", color: .green), winners: ["Riley"]) { _, size in
                        Circle().fill(Palette.plateRed).frame(width: size, height: size)
                    }
                ) {}, light: .night)
            waitingCard(
                .init(
                    id: "reminder", title: "Remind you at 5 PM?", detail: "You start workouts around 5:30 PM",
                    button: "Remind me", picture: .clock(minutes: 17 * 60)
                ) {}, light: .dusk)
            waitingCard(maxDay)
        }
        .frame(width: 312)
    }

    private static var maxDay: WaitingItem {
        .init(
            id: "max-day", title: "Move max day back a week?", detail: "You missed a week of heavy sets.",
            button: "Move it",
            picture: .days(
                from: Date(timeIntervalSince1970: 1_801_915_200), to: Date(timeIntervalSince1970: 1_802_520_000)),
            decline: .init("Keep it") {}
        ) {}
    }

    @MainActor private static func waitingCard(_ item: WaitingItem, light: TrailLight = .day) -> some View {
        WaitingCard(item: item, light: light, onHide: still).fixedSize(horizontal: false, vertical: true)
    }
}

/// Get set up's cards, each with its picture.
extension ComponentGallery {
    @MainActor static var setupCards: some View {
        VStack(spacing: Space.s3) {
            SetupCard(
                "Train with a friend", detail: "Send a link, then race each week", light: .day, onOpen: still,
                onHide: still
            ) {
                BallPass(isOpen: true, light: .day, settled: true) { _, size in
                    Circle().fill(Palette.plateBlue).frame(width: size, height: size)
                }
            }
            setupCard(
                "Set your goal", "Your goal and experience set your reps and how fast weights go up",
                .goal, .day)
            setupCard(
                "Lifted before?", "Export from Strong, Hevy, Fitbod or MacroFactor, then import it here", .oldWorkouts,
                .day)
            setupCard(
                "Practice the basics", "Learn how a workout goes on a made-up one", .practice(button: "Start"), .dusk)
            setupCard(
                "Set up your gym", "Keep only the exercises and weights your gym has",
                .gym(metric: false), .day)
            setupCard(
                "Connect your AI", "Claude or ChatGPT can read your log and suggest changes", .ai, .night)
        }
        .frame(width: 290)
    }

    /// The gallery is a picture: its buttons do nothing.
    @MainActor private static func still() {}

    @MainActor
    private static func setupCard(
        _ title: String, _ detail: String, _ picture: SetupScene.Kind, _ light: TrailLight
    ) -> some View {
        SetupCard(title, detail: detail, light: light, onOpen: still, onHide: still) {
            SetupScene(picture, light: light)
        }
    }
}
