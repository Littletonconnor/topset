import DesignSystem
import SwiftUI

/// You › Guide: the first-day practice again, then a short page for
/// everything it leaves out, and Help for what the pages don't answer.
struct GuideScreen: View {
    let countsRepsLeft: Bool
    let onPractice: () -> Void

    var body: some View {
        Form {
            Section { practiceRow }
            ForEach(GuideTopic.groups(countsRepsLeft: countsRepsLeft)) { group in
                Section {
                    ForEach(group.topics) { topic in
                        NavigationLink(value: SettingsPage.topic(topic.id)) {
                            HStack(spacing: Space.s3) {
                                RowIcon(topic.symbol)
                                Text(verbatim: String(localized: topic.title)).foregroundStyle(Palette.ink)
                            }
                        }
                    }
                } header: {
                    SectionLabel(verbatim: String(localized: group.title))
                }
            }
            Section {
                Link(destination: AboutScreen.supportURL) {
                    HStack {
                        SettingsLabel("Help", detail: "Common questions and support", symbol: "questionmark.circle")
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Guide")
        .navigationBarTitleDisplayMode(.large)
    }

    private var practiceRow: some View {
        Button(action: onPractice) {
            HStack(spacing: Space.s3) {
                Image(systemName: "play.fill")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: HitTarget.min, height: HitTarget.min)
                    .background(Palette.accent, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Practice the basics").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("Log, rate, swap and challenge friends")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.vertical, Space.s1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("guide-practice")
    }
}

#Preview {
    NavigationStack {
        GuideScreen(countsRepsLeft: false) {}
            .navigationDestination(for: SettingsPage.self) { page in
                if case .topic(let id) = page, let topic = GuideTopic.find(id, countsRepsLeft: false) {
                    GuideTopicScreen(topic: topic)
                }
            }
    }
}
