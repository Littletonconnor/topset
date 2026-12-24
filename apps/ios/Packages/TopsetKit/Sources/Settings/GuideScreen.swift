import DesignSystem
import SwiftUI

/// You › Guide: the first-day practice again, then a short page for
/// everything it leaves out, and Help for what the pages don't answer.
struct GuideScreen: View {
    let countsRepsLeft: Bool
    let onPractice: () -> Void

    var body: some View {
        Form {
            Section {
                practice
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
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

    /// The page's picture is the way into the practice.
    private var practice: some View {
        Button(action: onPractice) {
            SceneCard(
                "barbell-bench-press", title: Text("Practice the basics"),
                detail: Text("Log, rate, swap and challenge a friend")
            ) {
                Image(systemName: "play.fill")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.onAccent)
                    .inFixedShape()
                    .frame(width: HitTarget.min, height: HitTarget.min)
                    .background(Palette.accent, in: .circle)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect(cornerRadius: Radius.xl))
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
