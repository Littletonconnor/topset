import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A muscle's weekly sets from next week on: the choices two sets apart
/// inside its range or on the way to it, Topset's suggestion marked, and one button to change
/// it. The change is a new version of the program, so the change log undoes it.
struct MuscleSetsSheet: View {
    let choice: MuscleChoice
    /// The change in sets a week; 0 changes nothing.
    let onChange: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var picked: Double

    init(choice: MuscleChoice, onChange: @escaping (Int) -> Void) {
        self.choice = choice
        self.onChange = onChange
        _picked = State(initialValue: choice.suggested ?? choice.line.sets)
    }

    var body: some View {
        NavigationStack {
            List {
                SceneSection(
                    SceneCard(
                        choice.line.group.liftID, title: Text("^[\(Int(picked.rounded())) set](inflect: true) a week"),
                        size: .strip))
                Section {
                    ForEach(options, id: \.self) { sets in
                        option(sets)
                    }
                } header: {
                    SectionLabel(verbatim: range)
                } footer: {
                    Text("The sets go to the lifts that train it, one at a time, from next week.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(PlanReview.name(choice.line.group))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton("Change from next week") {
                    onChange(Int((picked - choice.line.sets).rounded()))
                }
                .disabled(picked == choice.line.sets)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func option(_ sets: Double) -> some View {
        Button {
            picked = sets
        } label: {
            HStack {
                Text(verbatim: String(localized: "\(HouseText.sets(sets)) sets a week"))
                    .foregroundStyle(Palette.ink)
                if sets == choice.suggested {
                    Text("Suggested").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                if sets == choice.line.sets {
                    Text("Now").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer()
                Image(systemName: "checkmark").foregroundStyle(Palette.accentText)
                    .opacity(sets == picked ? 1 : 0)
                    .accessibilityHidden(sets != picked)
            }
            .contentShape(.rect)
        }
        .accessibilityAddTraits(sets == picked ? .isSelected : [])
    }

    /// "Range 10–20 sets a week".
    private var range: String {
        String(localized: "Range \(Int(choice.line.band.min))–\(Int(choice.line.band.max)) sets a week")
    }

    private var options: [Double] { Self.options(now: choice.line.sets, band: choice.line.band) }

    /// Now, and two and four sets either side, inside the range. Off the range, now and the steps
    /// back toward it, two sets at a time, never past its far end.
    static func options(now: Double, band: Bounds) -> [Double] {
        let steps = [now - 4, now - 2, now, now + 2, now + 4]
        if now < band.min {
            return steps.filter { $0 >= now && $0 <= band.max }
        }
        if now > band.max {
            return steps.filter { $0 <= now && $0 >= max(1, band.min) }
        }
        return steps.filter { $0 == now || ($0 >= max(1, band.min) && $0 <= band.max) }
    }
}
