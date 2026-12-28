import DesignSystem
import Store
import SwiftUI

/// You › Guide: the practice, then a short page for
/// everything it leaves out, and Help for what the pages don't answer.
struct GuideScreen: View {
    let countsRepsLeft: Bool
    let onPractice: () -> Void
    /// What was tried in a practice closed half way.
    @AppStorage(PracticeProgress.key) private var tried = ""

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
        PracticeHero(
            "Practice the basics",
            detail: tried.isEmpty
                ? Text("Learn how a workout goes on a made-up one") : Text("Pick up where you left off"),
            button: tried.isEmpty ? "Start" : "Continue", action: onPractice
        )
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
