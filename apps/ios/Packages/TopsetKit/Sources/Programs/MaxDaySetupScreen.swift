import DesignSystem
import Store
import SwiftUI
import Training

/// The day, and which lifts to test on it. A lift with no hard set yet says what adds it.
struct MaxDaySetupScreen: View {
    @Binding var day: Date
    @Binding var chosen: Set<MaxDay.Lift>
    let picks: [MaxDayPick]
    let onNext: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Max day").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Find the most you can lift once.").font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
                DatePicker("Day", selection: $day, in: MaxDayPick.dates(), displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .tint(Palette.accentText)
                    .font(.topsetHeadline)
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .cardSurface()
                TitledSection("Lifts to test") { lifts }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(String(localized: "Max day"))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(MaxDayText.seeWeeks(from: firstWeek), detail: nil, action: onNext)
                .disabled(chosen.isEmpty)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: chosen)
    }

    private var firstWeek: Int { MaxDayRun(day: day, startedOn: .now, lifts: []).firstWeek }

    private var lifts: some View {
        VStack(spacing: 0) {
            ForEach(picks) { pick in
                if pick.id != picks.first?.id { Divider().padding(.leading, Space.s4 + 40 + Space.s3) }
                row(pick)
            }
        }
        .cardSurface()
    }

    private func row(_ pick: MaxDayPick) -> some View {
        let isOn = chosen.contains(pick.kind)
        return Button {
            if isOn { chosen.remove(pick.kind) } else { chosen.insert(pick.kind) }
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(pick.exerciseID, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.name(pick.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: MaxDayText.now(pick)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s2)
                Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    .opacity(isOn ? 1 : 0)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(pick.maxLb != nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
