import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What each max does for the next weeks, with the sets that earned it, the
/// weights it makes and one tap to use them.
public struct MaxStepsScreen: View {
    let steps: MaxSteps
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    /// The lead lift's next weights, worked out as it opens.
    @State private var weeks: [ProgramSpec.PercentWeek] = []
    /// The program changed while this was open, so the steps no longer fit it.
    @State private var isOutdated = false

    public init(steps: MaxSteps, onClose: @escaping () -> Void) {
        self.steps = steps
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: MaxText.title(steps)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: MaxText.lead(steps)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s2)
                    if let lead = steps.lead, !weeks.isEmpty {
                        PercentWeeks(lead.id, weeks: weeks).clipShape(.rect(cornerRadius: Radius.xl))
                    }
                    lifts
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .titleOnScroll(String(localized: "Your maxes"))
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
            .onAppear { weeks = ProgramBook(context: context).weeks(on: steps) }
        }
    }

    private var lifts: some View {
        VStack(spacing: 0) {
            ForEach(steps.lifts) { lift in
                if lift.id != steps.lifts.first?.id { Divider().padding(.leading, Space.s4 + 40 + Space.s3) }
                HStack(spacing: Space.s3) {
                    ExerciseIcon(lift.id, size: 40)
                    SideBySide {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: Catalog.name(lift.id)).font(.topsetBody).foregroundStyle(Palette.ink)
                            if let reason = MaxText.reason(lift.step) {
                                Text(verbatim: reason).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    } trailing: {
                        Self.change(lift.step).monospacedDigit()
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// "315 → 325 lb", or the max alone when it stays.
    private static func change(_ step: MaxStep) -> Text {
        let to = Text(verbatim: loadLabel(step.to)).font(.topsetHeadline).foregroundStyle(Palette.ink)
        guard step.to != step.from else { return to }
        return Text(
            "\(Text(verbatim: "\(loadText(step.from)) →").font(.topsetBody).foregroundStyle(Palette.ink2)) \(to)")
    }

    private var dock: some View {
        VStack(spacing: Space.s2) {
            if isOutdated {
                Notice(
                    .attention, title: Text("Your program has changed"),
                    detail: Text("Close this, and your week shows what fits it now."))
                PrimaryButton("Close") { onClose() }
            } else {
                PrimaryButton(MaxText.button(steps), detail: nil) {
                    if ProgramBook(context: context).take(steps) { onClose() } else { isOutdated = true }
                }
                SecondaryButton("Keep my maxes") {
                    steps.keepAsIs()
                    onClose()
                }
            }
        }
    }
}
