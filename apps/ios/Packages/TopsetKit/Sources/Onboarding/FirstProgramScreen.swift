import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Setup's last step: Topset builds the first program from the answers just
/// given, the lifter builds it, their AI drafts it, or they skip ahead to log
/// a workout.
struct FirstProgramScreen: View {
    let onChoose: (OnboardingResult) -> Void

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]

    var body: some View {
        List {
            SetupTitle(
                title: Text("Your first program"),
                subtitle: Text("Get one built around your week, build it yourself, or have your AI draft it.")
            )
            Section {
                OptionRow(
                    title: String(localized: "Build it for me"),
                    detail: String(
                        localized:
                            "A program from your goal, days and gym, ready to review. Edit anything before it starts."),
                    badge: nil,
                    systemImage: "wand.and.stars"
                ) { onChoose(.buildForMe) }
            }
            Section {
                OptionRow(
                    title: "Ask \(aiName)",
                    detail:
                        "Tell \(aiName) your goal. It reads your training, drafts a program and sends it here to review.",
                    badge: connections.isEmpty ? nil : String(localized: "Connected"),
                    systemImage: "sparkles"
                ) { onChoose(.askAI) }
            }
            Section {
                OptionRow(
                    title: String(localized: "Build it yourself"),
                    detail: String(
                        localized: "Pick your days, then exercises, sets and reps. Takes about five minutes."),
                    badge: nil,
                    systemImage: "square.and.pencil"
                ) { onChoose(.buildProgram) }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            Button("Skip and log a workout") { onChoose(.home) }
                .font(.topsetHeadline)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// The connected AI's name, else "your AI".
    private var aiName: String {
        connections.first?.displayName ?? String(localized: "your AI")
    }
}

/// One way to start: an icon, what it is, and what happens.
private struct OptionRow: View {
    let title: String
    let detail: String
    let badge: String?
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Space.s3) {
                Image(glyph: systemImage)
                    .font(.topsetGlyphCard)
                    .foregroundStyle(Palette.accentText)
                    .frame(width: 40, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s1) {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        if let badge {
                            Badge(verbatim: badge, prominent: true)
                        }
                    }
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Image(glyph: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.ink3)
            }
            .padding(.vertical, Space.s2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
