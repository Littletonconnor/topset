import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A muscle's weekly sets from next week on: the choices two sets apart
/// inside its range or on the way to it, and one button to change
/// it. The change is a new version of the program, so the change log undoes it.
struct MuscleSetsSheet: View {
    let choice: MuscleChoice
    /// The change in sets a week; 0 changes nothing.
    let onChange: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var picked: Double
    /// What each number did for this lifter, once a year of workouts is read.
    @State private var own: OwnSets?

    init(choice: MuscleChoice, onChange: @escaping (Int) -> Void) {
        self.choice = choice
        self.onChange = onChange
        _picked = State(initialValue: choice.line.sets)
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
                } footer: {
                    Text("\(range) The sets go to the lifts that train it, one at a time, from next week.")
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
        .task { own = await OwnSetsReader.read(choice.line.group, in: context.container, at: .now) }
    }

    private func option(_ sets: Double) -> some View {
        Button {
            picked = sets
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: String(localized: "\(HouseText.sets(sets)) sets a week"))
                        .foregroundStyle(Palette.ink)
                    if let note = note(sets) {
                        Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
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

    /// "Now", and what the lifter's own log says about a number.
    private func note(_ sets: Double) -> String? {
        let known = own.flatMap {
            OwnSetsText.note(on: sets, planned: choice.line.sets, own: $0, band: choice.line.band)
        }
        return known ?? (sets == choice.line.sets ? String(localized: "Now") : nil)
    }

    private var range: String { Self.range(choice.line.band) }

    /// "Most people do best on 10 to 20.", or "up to 20" for a muscle other lifts already train.
    static func range(_ band: Bounds) -> String {
        band.min > 0
            ? String(localized: "Most people do best on \(Int(band.min)) to \(Int(band.max)).")
            : String(localized: "Most people do best on up to \(Int(band.max)).")
    }

    /// The steps from now, and the lifter's own best number between them.
    private var options: [Double] {
        let steps = Self.options(now: choice.line.sets, band: choice.line.band)
        guard let best = own?.answer(planned: choice.line.sets, band: choice.line.band)?.stretch.sets,
            !steps.contains(Double(best))
        else { return steps }
        return (steps + [Double(best)]).sorted()
    }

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
