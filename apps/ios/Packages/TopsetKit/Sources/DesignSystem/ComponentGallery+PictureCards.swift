import SwiftUI

/// The pinned cards' pictures under their words, with fixed content.
extension ComponentGallery {
    @MainActor static var pictureCards: some View {
        VStack(spacing: Space.s3) {
            PictureCard(height: 176, foot: 64, aside: 158, ink: TrailLight.dusk.ink) {
                PictureWords("New best today", [.init("305 × 5")], detail: "Back Squat", isNews: true)
            } picture: {
                LiftScene("back-squat", light: .dusk, across: 0.77, tallest: 152)
            }
            PictureCard(height: 176, foot: RisingDots.foot, aside: 158, ink: TrailLight.day.ink) {
                PictureWords("Back Squat", [.init("Up 11")], detail: "Est. max 283 · 12 weeks")
            } picture: {
                LiftScene("back-squat", light: .day, across: 0.8, tallest: 152)
                    .overlay {
                        RisingDots([272, 270, 274, 275, 278, 278, 283], ink: TrailLight.day.ink, trailing: 154)
                    }
            }
            PictureCard(height: 204, foot: 116, ink: TrailLight.day.ink) {
                PictureWords("Upper Lower", [.init("Week 3", "of 8")], detail: "2 workouts left this week")
            } picture: {
                BlockStacks(
                    done: [4, 4, 2, 0, 0, 0, 0, 0], planned: 4, easy: [8], current: 3, light: .day, share: 0.26)
            }
            PictureCard(height: 164, aside: 178) {
                PictureWords("Goal · Deadlift", [.init("40", "to go")], detail: "Up 25 since Oct 3")
            } picture: {
                goalBar(now: [45, 45, 45, 45, 25], toGo: [10, 10])
            }
            PictureCard(height: 176, foot: 52, aside: 178, ink: TrailLight.night.ink) {
                PictureWords(
                    "Sleep last night", [.init("7", "h", isTight: true), .init("40", "m", isTight: true)],
                    detail: "40 min over your usual")
            } picture: {
                NightWeek(
                    [428, 405, 440, 372, nil, 418, 460], usual: 420, letters: ["F", "S", "S", "M", "T", "W", "T"])
            }
            weightCard
        }
    }

    @MainActor static var weightCard: some View {
        PictureCard(height: 164, aside: 178) {
            PictureWords("Body weight", [.init("182.4")], detail: "Down 1.7 since Nov 20")
        } picture: {
            WeightDial(now: 182.4, from: 184.1)
        }
    }

    /// Each card before it has a number.
    @MainActor static var pictureAsks: some View {
        VStack(spacing: Space.s3) {
            PictureCard(height: 164, aside: 178) {
                PictureAsk("Pick a lift and a weight to chase", button: "Set a goal")
            } picture: {
                goalBar(now: [], toGo: [])
            }
            PictureCard(height: 176, foot: 52, aside: 178, ink: TrailLight.night.ink) {
                PictureAsk("See your week of sleep", button: "Connect Health")
            } picture: {
                NightWeek(Array(repeating: nil, count: 7), usual: nil)
            }
            PictureCard(height: 164, aside: 178) {
                PictureAsk("See which way your weight is heading", button: "Log body weight")
            } picture: {
                WeightDial(now: nil)
            }
            PictureCard(height: 152, aside: 178) {
                PictureAsk("Every day you train fills in here")
            } picture: {
                MonthPlates(leading: 1, trained: Array(repeating: false, count: 31), today: 17)
                    .frame(width: 150, height: 128).padding(Space.s3)
            }
        }
    }

    /// Plates seen from the side: a muscle's sets, whole bars, and a month of days.
    @MainActor static var loadsEdgeOn: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                SetSleeve(done: 12, target: 16, most: 16).frame(width: 180, height: 22)
                SetSleeve(done: 9, target: 10, most: 16).frame(width: 180, height: 22)
                frontBar([45, 45, 45, 25], metric: false)
                frontBar([25, 20, 10, 2.5], metric: true)
                frontBar([], metric: false)
                MonthPlates(leading: 1, trained: (1...31).map { [3, 7, 8, 10, 14, 15].contains($0) }, today: 17)
                    .frame(width: 150, height: 128)
            }
        }
    }

    @MainActor private static func frontBar(_ plates: [Double], metric: Bool) -> some View {
        FrontBar(plates: plates.map { WeightPlate($0, metric: metric) }).frame(width: 220, height: 44)
    }

    @MainActor private static func goalBar(now: [Double], toGo: [Double]) -> some View {
        GoalBar(
            now: now.map { WeightPlate($0, metric: false) }, toGo: toGo.map { WeightPlate($0, metric: false) },
            leading: Space.s2
        )
        .frame(width: 198, height: 164)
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
        WaitingCard(item: item, light: light).fixedSize(horizontal: false, vertical: true)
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
                "Set up your gym", "Get weights you can load with the plates and dumbbells you have",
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
