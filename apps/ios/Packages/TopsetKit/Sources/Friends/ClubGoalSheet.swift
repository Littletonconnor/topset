import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// This month's goal for a club. The number is big on top; under it Easy, Challenging and Stretch,
/// worked out from what everyone in the club usually runs, with Challenging picked when it opens.
/// The pad types a goal of the lifter's own, whole miles (kilometres on kilograms). Below the
/// pad's top, each member's usual month shows where the suggestions come from.
struct ClubGoalSheet: View {
    let club: ClubRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var entry = ClubGoalEntry(value: 0)
    @State private var sending = false
    @State private var refusal: String?

    private var today: String { LocalDate.string(for: .now) }

    private struct Choice: Identifiable {
        let label: String
        let value: Int
        var id: String { label }
    }

    private var choices: [Choice] {
        guard let goal = club.goalChoices else { return [] }
        return [
            Choice(label: String(localized: "Easy"), value: ClubGoalEntry(metres: goal.easyM).value),
            Choice(label: String(localized: "Challenging"), value: ClubGoalEntry(metres: goal.challengingM).value),
            Choice(label: String(localized: "Stretch"), value: ClubGoalEntry(metres: goal.stretchM).value),
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s5) {
                    figure
                    if !choices.isEmpty { chips }
                    Text(verbatim: refusal ?? ClubText.toGoIn(club, goal: entry.metres(), today: today))
                        .font(.topsetFootnote).monospacedDigit()
                        .foregroundStyle(refusal == nil ? Palette.ink2 : Palette.attention)
                        .multilineTextAlignment(.center)
                    usual
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s4)
            }
            .safeAreaInset(edge: .bottom) {
                ClubGoalKeypad(type: { entry.type($0) }, delete: { entry.delete() })
                    // The keys' digits are a fixed size, as on the set keypad; taller keys would hide the goal.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal, Space.s2)
                    .padding(.vertical, Space.s2)
                    .background(Palette.bg)
            }
            .background(Palette.bg)
            .navigationTitle("Goal for \(ClubText.monthName(club.month))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save).accessibilityLabel("Save")
                        .disabled(sending || entry.value == 0)
                }
            }
            .onAppear(perform: start)
        }
        .presentationDetents([.large])
    }

    /// The goal in big numbers with its unit.
    private var figure: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Text(verbatim: entry.value.formatted())
                .numberStyle(.hero)
                .foregroundStyle(entry.value == 0 ? Palette.ink3 : Palette.ink)
                .contentTransition(.numericText(value: Double(entry.value)))
            Text(verbatim: ClubText.unitSymbol())
                .font(.topsetTitle3).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: ChallengeText.distance(entry.metres())))
    }

    /// Easy, Challenging and Stretch: label above, number below. The one matching the goal is filled.
    private var chips: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        return layout {
            ForEach(choices) { choice in
                let on = entry.value == choice.value
                Button {
                    Motion.animate(.layout) { entry.pick(choice.value) }
                } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: choice.label).font(.topsetFootnote.weight(.semibold))
                        Text(verbatim: "\(choice.value.formatted()) \(ClubText.unitSymbol())")
                            .font(.topsetFootnote).monospacedDigit()
                    }
                    .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .padding(.vertical, Space.s2)
                    .background(on ? Palette.accent : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .cue(.selection, trigger: entry.value)
    }

    /// Where the suggestions come from: the club's usual month, then each member's.
    private var usual: some View {
        let members = club.members.filter { $0.state == .joined }
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: ClubText.usual(club)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            if members.count > 1 {
                VStack(spacing: 0) {
                    ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                        if index > 0 { Divider().padding(.leading, Space.s4) }
                        SideBySide {
                            Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                                .font(.topsetBody).maxLines(1)
                        } trailing: {
                            Text(verbatim: ClubText.usualMonth(member))
                                .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s2)
                        .frame(minHeight: HitTarget.min)
                        .accessibilityElement(children: .combine)
                    }
                }
                .cardSurface()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Opens on the saved goal when there is one, else on Challenging.
    private func start() {
        if club.goalM > 0 {
            entry = ClubGoalEntry(metres: club.goalM)
        } else if let challenging = club.goalChoices?.challengingM {
            entry = ClubGoalEntry(metres: challenging)
        }
    }

    private func save() {
        sending = true
        Task {
            let answer = await sync.setClubGoal(club.id, metres: entry.metres())
            sending = false
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}
