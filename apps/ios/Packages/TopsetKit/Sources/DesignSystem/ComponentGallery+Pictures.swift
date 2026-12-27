import SwiftUI

/// The pictures: bars, the other weights and the lifter in the landscape.
extension ComponentGallery {
    @MainActor static var weightBars: some View {
        let loads: [WeightBar] = [
            WeightBar(plates: []),
            WeightBar(plates: [45, 45, 25, 10, 5, 2.5].map { WeightPlate($0, metric: false) }),
            WeightBar(plates: [35, 10].map { WeightPlate($0, metric: false) }),
            WeightBar(plates: [25, 20, 15, 10, 5, 2.5, 1.25].map { WeightPlate($0, metric: true) }, gold: true),
        ]
        return VStack(spacing: 0) {
            ForEach(loads.indices, id: \.self) { loads[$0].frame(height: 148) }
        }
        .cardSurface()
    }

    @MainActor static var gymWeights: some View {
        VStack(spacing: Space.s4) {
            HStack {
                GymWeight(.dumbbell, label: "55")
                GymWeight(.dumbbell, label: "102.5")
            }
            HStack {
                GymWeight(.kettlebell, label: "24")
                GymWeight(.stack, label: "50", share: 0.3)
                GymWeight(.stack, label: "142.5", share: 1)
            }
        }
        .frame(height: 300)
        .cardSurface()
    }

    @MainActor static var liftScenes: some View {
        VStack(spacing: Space.s3) {
            LiftScene("pull-up", light: .day)
            LiftScene("push-up", light: .dusk)
            LiftScene("plank", light: .night, across: 0.7)
            LiftScene("treadmill-run", light: .day, across: 0.6)
        }
        .frame(height: 630)
    }

    /// Each lift's drawing, then the same lift moving: from the drawing's pose to the other end.
    @MainActor static var movingLifts: some View {
        VStack(spacing: Space.s3) {
            ForEach(["back-squat", "bench-press-barbell", "deadlift-barbell"], id: \.self) { drawing in
                if let motion = LiftMotion.read(drawing) {
                    HStack(spacing: 0) {
                        movingLift(motion, drawing, at: nil)
                        ForEach([0, 0.35, 0.65, 1], id: \.self) { movingLift(motion, drawing, at: $0) }
                    }
                }
            }
        }
        .frame(height: 420)
        .background(TrailLight.day.plate.face)
    }

    @MainActor private static func movingLift(_ motion: LiftMotion, _ drawing: String, at pose: Double?) -> some View {
        GeometryReader { proxy in
            LitLifter(
                drawing: drawing, light: .day,
                layout: LiftSceneLayout(
                    size: proxy.size, across: 0.5, share: 1,
                    room: motion.room(feet: DrawingFeet.height(of: drawing))),
                lift: pose.map { (motion, $0) })
        }
    }

    /// A gym, a pool and a road bike, and a scene that runs on behind a button.
    @MainActor static var cardioScenes: some View {
        VStack(spacing: Space.s3) {
            LiftScene("spin-bike", light: .dusk, clear: 90).frame(height: 320)
            LiftScene("rowing-machine", light: .day)
            LiftScene("swimming", light: .day)
            LiftScene("swimming", light: .night)
            LiftScene("outdoor-cycling", light: .day)
            LiftScene("hiit-class", light: .night)
        }
        .frame(height: 1100)
    }

    /// What a finished class shows: its figures, how hard it was and its zones.
    @MainActor static var cardioCards: some View {
        VStack(spacing: Space.s3) {
            RunFiguresCard(
                time: "45:00", distance: nil, unit: "",
                figures: [
                    .init(label: "Avg heart rate", value: "146", unit: "bpm", isHeart: true),
                    .init(label: "Max heart rate", value: "171", unit: "bpm", isHeart: true),
                ])
            Card {
                PillChoice(
                    "How hard was it?",
                    options: ["Easy", "Moderate", "Hard", "All out"].map { .init(id: $0, title: $0) },
                    selected: "Hard"
                ) { _ in }
            }
            ZoneBars([
                .init(zone: 5, share: 0.24, time: "4 min"), .init(zone: 4, share: 0.94, time: "16 min"),
                .init(zone: 3, share: 1, time: "17 min"), .init(zone: 2, share: 0.35, time: "6 min"),
                .init(zone: 1, share: 0.12, time: "2 min"),
            ])
        }
    }

    @MainActor static var sceneCards: some View {
        VStack(spacing: Space.s3) {
            SceneCard(
                "deadlift", title: Text("Add reps, then weight"), detail: Text("Rest 2:30 on big lifts"), light: .day)
            SceneCard("walk", title: Text("Every mile counts"), size: .strip, light: .dusk)
            SceneCard("barbell-row", title: Text("Claude"), detail: Text("Connected in December"), light: .night) {
                AIMark(client: "claude", size: 40)
            }
        }
    }

    @MainActor static var weekLoadBars: some View {
        VStack(spacing: Space.s3) {
            WeekLoadBar(
                plates: [.init(color: .blue, name: "Squat"), .init(color: .blue, name: "Bench", gold: true)],
                planned: 4
            )
            .cardSurface()
            WeekLoadBar(plates: [.init(color: .blue, name: "Workout")], planned: nil).cardSurface()
        }
    }

    @MainActor static var blockStacks: some View {
        VStack(spacing: Space.s3) {
            BlockStacks(done: [5, 4, 2, 0, 0, 0, 0, 0], planned: 5, easy: [4, 8], current: 3, light: .day)
            BlockStacks(
                done: Array(repeating: 0, count: 12), planned: 3, easy: [6, 12], current: nil, light: .dusk)
            BlockStacks(done: [4, 4, 4, 4, 3, 4], planned: 4, easy: [], current: nil, light: .night)
        }
        .frame(height: 700)
    }

    @MainActor static var trailStrips: some View {
        VStack(spacing: Space.s3) {
            trail([3700, 9000, 14_800], light: .day)
            trail([4000, 12_000, 12_000, 12_000], light: .dusk)
            trail([0, 0], light: .night)
        }
        .frame(height: 560)
    }

    @MainActor
    private static func trail(_ metres: [Double], light: TrailLight) -> some View {
        TrailStrip(
            walkers: metres.enumerated().map { TrailWalker(id: "\($0)", metres: $1) }, me: "1", light: light,
            faceSize: 36
        ) { walker in
            let colors = [Palette.plateRed, Palette.plateBlue, Palette.plateGreen, Palette.plateYellow]
            Circle().fill(colors[(Int(walker.id) ?? 0) % colors.count]).frame(width: 36, height: 36)
        }
    }

    @MainActor static var ballPasses: some View {
        VStack(spacing: Space.s3) {
            ballPass(isOpen: true, light: .day)
            ballPass(isOpen: false, light: .dusk)
            ballPass(isOpen: false, light: .night)
        }
        .frame(height: 534)
    }

    @MainActor
    private static func ballPass(isOpen: Bool, light: TrailLight) -> some View {
        BallPass(isOpen: isOpen, light: light, settled: true) { person, size in
            Circle().fill(person == .me ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
        }
    }

    @MainActor static var trailValley: some View {
        TrailValley(
            walkers: [3700, 10_300, 14_800, 14_800].enumerated().map { TrailWalker(id: "\($0)", metres: $1) }, me: "1",
            light: .dusk, covered: 160
        ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
        .frame(height: 760)
    }

    @MainActor static var barGlyphs: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            BarGlyph(plates: [])
            BarGlyph(plates: [45, 25, 2.5].map { WeightPlate($0, metric: false) })
            BarGlyph(plates: [45, 45, 45, 10, 5].map { WeightPlate($0, metric: false) })
            BarGlyph(plates: [25, 20, 15, 10, 5, 2.5].map { WeightPlate($0, metric: true) })
        }
        .padding(Space.s4)
        .cardSurface()
    }

    @MainActor static var sceneChoices: some View {
        VStack(spacing: Space.s3) {
            SceneChoice(
                "Strength", detail: "Lift heavier on the big compound lifts", exerciseID: "deadlift",
                isSelected: true, light: .day
            ) {}
            SceneChoice(
                "Muscle", detail: "Build muscle with more sets", exerciseID: "dumbbell-curl",
                isSelected: false, light: .night
            ) {}
        }
    }

    @MainActor static var pictureTiles: some View {
        VStack(spacing: Space.s3) {
            GearGrid(
                GearPicture.allCases, metric: false, title: { $0.rawValue }, isOn: { $0 != .pullupBar },
                onTap: { _ in })
            PlatePicker(
                plates: [45, 35, 25, 10, 5, 2.5].map { .init(loadLb: $0, stamped: $0, name: "") },
                selected: [45, 25, 10, 5, 2.5], metric: false
            ) { _ in }
            .padding(Space.s4)
            .cardSurface()
        }
    }
}
