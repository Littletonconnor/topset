import DesignSystem
import SwiftUI
import Training

/// The muscle chips above Add exercise: one tap narrows 677 exercises to a
/// body part, the way Fitness and Music filter with a row of chips.
enum MuscleFilter: String, CaseIterable, Identifiable, Sendable {
    case all, chest, back, legs, shoulders, arms, core

    var id: Self { self }

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .chest: String(localized: "Chest")
        case .back: String(localized: "Back")
        case .legs: String(localized: "Legs")
        case .shoulders: String(localized: "Shoulders")
        case .arms: String(localized: "Arms")
        case .core: String(localized: "Core")
        }
    }

    /// The muscle groups the chip stands for; Legs is quads, hamstrings,
    /// glutes and calves.
    private var groups: Set<MuscleGroup> {
        switch self {
        case .all: Set(MuscleGroup.allCases)
        case .chest: [.chest]
        case .back: [.back]
        case .legs: [.quads, .hamstrings, .glutes, .calves]
        case .shoulders: [.shoulders]
        case .arms: [.arms]
        case .core: [.core]
        }
    }

    /// True when one of the exercise's primary muscles is in the chip's
    /// groups. All lets every exercise through, cardio included.
    func includes(_ primaryMuscles: [String]) -> Bool {
        if self == .all { return true }
        return primaryMuscles.contains { name in
            guard let group = Muscle(rawValue: name)?.group else { return false }
            return groups.contains(group)
        }
    }
}

/// A row of chips that scrolls sideways. The chosen chip is filled with ink.
struct MuscleChips: View {
    @Binding var selection: MuscleFilter

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s2) {
                ForEach(MuscleFilter.allCases) { filter in
                    let on = filter == selection
                    Button {
                        Motion.animate(.layout) { selection = filter }
                    } label: {
                        Text(verbatim: filter.title)
                            .font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(on ? Palette.bg : Palette.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(on ? Palette.ink : Palette.fillControl, in: .capsule)
                            .frame(minHeight: HitTarget.min)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, Space.s4)
        }
        .scrollIndicators(.hidden)
        .cue(.selection, trigger: selection)
    }
}
