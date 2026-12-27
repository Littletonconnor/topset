import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A muscle coming up, or its six weeks over: its sets, its best set from the
/// start to now, how the other lifts held, and what comes next.
struct BringUpProgressScreen: View {
    let run: BringUpRun
    /// The program as it is now.
    let plan: ProgramSpec
    let onEven: () -> Void
    let onAnother: () -> Void

    @Environment(\.modelContext) private var context
    @State private var result: BringUpResult?
    @State private var goesEven = true

    var body: some View {
        let isDone = run.isDone()
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header(isDone: isDone)
                sets
                if let result, !result.lifts.isEmpty {
                    TitledSection("Best set") { lifts(result.lifts) }
                }
                if isDone { TitledSection("What’s next") { choices } }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(BringUpText.names(run.muscles))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            dock(isDone: isDone).padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: goesEven)
        .task { result = await BringUpResult.read(run, in: context.container) }
    }

    private func header(isDone: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: BringUpText.progress(run)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if !isDone {
                Text("Trained first until \(run.endsOn.formatted(.dateTime.month(.wide).day())).")
                    .font(.topsetBody).foregroundStyle(Palette.ink2)
            } else if let others = result.flatMap(BringUpText.others) {
                Text(verbatim: others).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Space.s2)
    }

    private var sets: some View {
        VStack(spacing: 0) {
            ForEach(run.gains) { gain in
                if gain.id != run.gains.first?.id { Divider().padding(.leading, PageRow.inset) }
                row(gain.muscle.liftID, title: gain.muscle.name, detail: String(localized: "Sets a week")) {
                    SetsChange(from: gain.from, to: gain.to)
                }
            }
        }
        .cardSurface()
    }

    private func lifts(_ lifts: [BringUpResult.Lift]) -> some View {
        VStack(spacing: 0) {
            ForEach(lifts) { lift in
                if lift.id != lifts.first?.id { Divider().padding(.leading, PageRow.inset) }
                row(lift.exerciseID, title: Catalog.name(lift.exerciseID), detail: nil) {
                    Text(verbatim: BringUpText.change(lift)).font(.topsetHeadline).monospacedDigit()
                        .foregroundStyle(Palette.ink)
                }
            }
        }
        .cardSurface()
    }

    private func row(
        _ lift: String, title: String, detail: String?, @ViewBuilder trailing: () -> some View
    ) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift, size: 36)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let detail { Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
                }
            } trailing: {
                trailing()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    private var choices: some View {
        VStack(spacing: 0) {
            NextChoiceRow(
                title: String(localized: "Even sets again"),
                detail: String(localized: "Every muscle gets its sets back"),
                isSelected: goesEven
            ) { goesEven = true }
            Divider().padding(.leading, Space.s4)
            NextChoiceRow(
                title: String(localized: "Bring up something else"),
                detail: BringUpText.keeps(run, in: run.even(plan)), isSelected: !goesEven
            ) { goesEven = false }
        }
        .cardSurface()
    }

    @ViewBuilder
    private func dock(isDone: Bool) -> some View {
        if !isDone {
            SecondaryButton("Even sets again", action: onEven)
        } else if goesEven {
            PrimaryButton("Even sets again", action: onEven)
        } else {
            PrimaryButton("Pick a muscle", action: onAnother)
        }
    }
}
