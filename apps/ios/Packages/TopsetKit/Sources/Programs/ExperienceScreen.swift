import DesignSystem
import SwiftUI
import Training

/// How long the lifter has lifted, asked the first time a program is found
/// for them, because signing up doesn't. A tap answers it and moves on. It
/// decides the program in a first year, and how fast weights are expected to go up.
struct ExperienceScreen: View {
    let onPick: (Experience) -> Void

    var body: some View {
        List {
            Section {
                ForEach(Experience.allCases, id: \.self) { level in
                    SceneChoice(
                        level.title, detail: Self.detail(level), exerciseID: Self.drawing(level), isSelected: false
                    ) { onPick(level) }
                }
                .sceneChoiceRow()
            } header: {
                Text("How long have you been lifting?").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .textCase(nil)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, Space.s3)
                    .listRowInsets(EdgeInsets())
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// How weights go up from here, as `Pace.prior` expects them to.
    static func detail(_ level: Experience) -> String {
        switch level {
        case .new: String(localized: "Weights go up fastest in your first year")
        case .intermediate: String(localized: "Weight goes up once you hit the top of your reps")
        case .advanced: String(localized: "Smaller gains, so each jump takes longer to earn")
        }
    }

    static func drawing(_ level: Experience) -> String {
        switch level {
        case .new: "goblet-squat"
        case .intermediate: "barbell-row"
        case .advanced: "back-squat"
        }
    }
}

#Preview {
    NavigationStack {
        ExperienceScreen { _ in }
    }
}
