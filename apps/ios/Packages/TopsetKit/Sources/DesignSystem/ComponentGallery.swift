import SwiftUI

/// Every shared component in each of its states, with fixed content: the
/// preview to check a component change against, and what the baseline test
/// renders in light and dark and compares with reviewed images. Glass
/// controls (`PrimaryButton`) are left out: the system draws glass, and an
/// offscreen render shows none of it.
public enum ComponentGallery {
    public struct Entry: Identifiable {
        /// File-name safe, such as "stat-tiles".
        public let id: String
        public let view: AnyView
    }

    private static let days = ["M", "T", "W", "T ", "F", "S", "S "]

    @MainActor public static var entries: [Entry] {
        [
            Entry(id: "secondary-button", view: AnyView(SecondaryButton("Add a note", systemImage: "plus") {})),
            Entry(id: "card", view: AnyView(card)),
            Entry(id: "card-buttons", view: AnyView(cardButtons)),
            Entry(id: "empty-card", view: AnyView(emptyCard)),
            Entry(id: "proposal-cards", view: AnyView(proposalCards)),
            // The largest text size stacks them, a layout of its own.
            Entry(
                id: "proposal-cards-largest-text",
                view: AnyView(proposalCards.dynamicTypeSize(.accessibility5))),
            Entry(id: "notices", view: AnyView(notices)),
            Entry(id: "markers", view: AnyView(markers)),
            Entry(id: "stat-figures", view: AnyView(statFigures)),
            Entry(id: "toggle-strip", view: AnyView(toggleStrip)),
            Entry(id: "badges", view: AnyView(badges)),
            Entry(id: "new-best", view: AnyView(newBest)),
            Entry(id: "section-labels", view: AnyView(sectionLabels)),
            Entry(id: "week-row", view: AnyView(weekRow)),
            Entry(id: "choice-rows", view: AnyView(choiceRows)),
            Entry(id: "change-rows", view: AnyView(changeRows)),
            Entry(id: "pill-buttons", view: AnyView(pillButtons)),
            Entry(id: "symbols", view: AnyView(symbols)),
            Entry(id: "exercise-drawings", view: AnyView(exerciseDrawings)),
            Entry(id: "weight-bars", view: AnyView(weightBars)),
            Entry(id: "gym-weights", view: AnyView(gymWeights)),
            Entry(id: "lift-scenes", view: AnyView(liftScenes)),
        ]
    }

    @MainActor private static var weightBars: some View {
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

    @MainActor private static var gymWeights: some View {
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

    @MainActor private static var liftScenes: some View {
        VStack(spacing: Space.s3) {
            LiftScene("pull-up", light: .day)
            LiftScene("push-up", light: .dusk)
            LiftScene("plank", light: .night, across: 0.7)
        }
        .frame(height: 470)
    }

    @MainActor private static var card: some View {
        VStack(spacing: Space.s3) {
            Card(.hero) {
                Text(verbatim: "Strength 5-Day").font(.topsetTitle1).foregroundStyle(Palette.ink)
            }
            Card {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: "Upper A").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: "Bench press 185 × 8 @ 8").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    @MainActor private static var statFigures: some View {
        Card {
            HStack(alignment: .top, spacing: Space.s4) {
                StatFigure("Time", value: "58", unit: "min", delta: "+4 min vs last")
                StatFigure("Sets", value: "18", delta: "−2 vs last")
                StatFigure("Best", value: "225", unit: nil, detail: "Thu 10 Dec")
            }
        }
    }

    @MainActor private static var toggleStrip: some View {
        ToggleStrip(
            items: days, selected: ["M", "W", "F"], letter: { $0.trimmingCharacters(in: .whitespaces) },
            name: { $0 }, onChange: { _ in })
    }

    @MainActor private static var badges: some View {
        HStack(spacing: Space.s2) {
            Badge(verbatim: "Week 4 of 8")
            Badge(verbatim: "Default")
        }
    }

    @MainActor private static var newBest: some View {
        HStack(spacing: Space.s3) {
            NewBestMark()
            NewBestMark(.star)
        }
    }

    @MainActor private static var sectionLabels: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(verbatim: "Today")
            SectionLabel(verbatim: "New bests", accent: true)
        }
    }

    @MainActor private static var choiceRows: some View {
        VStack(spacing: Space.s3) {
            ChoiceRow("Strength", detail: "Heavier lifts, fewer reps", isSelected: true) {}
            ChoiceRow("Muscle", detail: "More sets, moderate loads", badge: "Popular", isSelected: false) {}
        }
    }

    @MainActor private static var changeRows: some View {
        VStack(spacing: Space.s2) {
            ChangeRow(.added, from: nil, to: "Incline press 3 × 8–10 @ 8")
            ChangeRow(.removed, from: "Leg extension 3 × 12–15 @ 8", to: nil)
            ChangeRow(.changed, from: "185 × 8 @ 8", to: "190 × 8 @ 8")
        }
    }

    @MainActor private static var symbols: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s4) {
                ForEach(["house", "list.bullet.rectangle", "calendar", "person"], id: \.self) {
                    Image(systemName: $0).font(.title2).foregroundStyle(Palette.ink)
                }
            }
            HStack(spacing: Space.s3) {
                RowIcon("chart.bar.doc.horizontal")
                RowIcon("clock.arrow.circlepath")
                RowIcon("sparkles", prominent: true)
                RowIcon("scalemass")
                RowIcon("bell")
            }
        }
    }

    @MainActor private static var exerciseDrawings: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon("back-squat", size: 44)
            ExerciseIcon("barbell-bench-press", size: 44)
            ExerciseIcon("deadlift", size: 44)
            ExerciseIcon("overhead-press", size: 44)
            ExerciseIcon("barbell-row", size: 44)
        }
    }

    /// Monday and today (Wednesday) lifted, Friday and Saturday planned ahead, Tuesday a missed planned day.
    @MainActor private static var weekRow: some View {
        let monday = Date(timeIntervalSince1970: 1_797_206_400)
        return WeekRow(
            days: ["M", "T", "W", "T", "F", "S", "S"].enumerated().map { index, letter in
                WeekRowDay(
                    date: monday.addingTimeInterval(Double(index) * 86_400), letter: letter, isToday: index == 2,
                    past: index < 2, lifted: [0, 2].contains(index), planned: [0, 1, 2, 4, 5].contains(index))
            })
    }

    @MainActor private static var pillButtons: some View {
        HStack(spacing: Space.s2) {
            Button("Swap") {}.buttonStyle(.pill)
            Button("Start") {}.buttonStyle(.pillProminent)
        }
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: Space.s5) {
            ForEach(ComponentGallery.entries) { entry in
                SectionLabel(verbatim: entry.id)
                entry.view
            }
        }
        .padding(Space.s4)
    }
    .background(Palette.bg)
}
