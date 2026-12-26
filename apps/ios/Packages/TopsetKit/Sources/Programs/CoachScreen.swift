import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The coach's answer after a week: the one thing holding the lifter back,
/// the numbers that show it, and one tap that fixes it. Under that, what was
/// looked at and is fine, so more work is never the first guess. Works out
/// nothing itself; the week it is given already holds the answer.
public struct CoachScreen: View {
    let review: WeeklyCheckIn
    let advice: CoachAdvice
    /// Closes it; true once the fix is taken, to show what changed.
    let onClose: (_ taken: Bool) -> Void
    /// Opens Connect your AI, from Ask, once this has closed.
    let onConnect: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.systemPermissions) private var permissions
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false
    /// The program changed while this was open, so the fix no longer fits it.
    @State private var isOutdated = false
    /// The fix is taken, and iOS is being asked about its reminder.
    @State private var isAsking = false
    /// The fix is taken, but iOS won't let Topset remind.
    @State private var isMuted = false

    /// Nil for a week with nothing to fix.
    public init?(
        review: WeeklyCheckIn, onClose: @escaping (_ taken: Bool) -> Void, onConnect: @escaping () -> Void
    ) {
        guard let advice = review.advice else { return nil }
        self.review = review
        self.advice = advice
        self.onClose = onClose
        self.onConnect = onConnect
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    CoachHeader(
                        title: CoachText.title(advice.answer), lead: CoachText.lead(advice.answer, proof: review.proof))
                    CoachPicture(advice.answer, proof: review.proof)
                    TitledSection("The fix") { fix }
                    let facts = CoachText.cleared(advice.answer, in: review)
                    if !facts.isEmpty {
                        TitledSection("Not the problem") { CoachFacts(facts) }
                    }
                    if let ai = connections.first {
                        ask(ai.client.name)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .titleOnScroll(CoachText.subject(advice.answer))
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose(false) }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
        .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
            AskAISheet(topic: topic) {
                connectAfterAsk = true
                asking = nil
            }
        }
    }

    private var fix: some View {
        let words = CoachText.fix(advice)
        return HStack(spacing: Space.s3) {
            if let lift = advice.pictured {
                ExerciseIcon(lift, size: 44)
            } else {
                RowIcon(advice.symbol)
            }
            AnswerText(title: words.title, detail: words.detail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func ask(_ name: String) -> some View {
        PageRow(
            "Ask \(name) about this", systemImage: "sparkles", detail: String(localized: "It can look further back")
        ) {
            asking = .checkIn(
                programID: review.programID, week: review.week, from: review.firstDay, to: review.lastDay)
        }
        .cardSurface()
    }

    private var dock: some View {
        VStack(spacing: Space.s2) {
            if isOutdated {
                Notice(
                    .attention, title: Text("Your program has changed"),
                    detail: Text("Close this, and Today checks it again."))
                PrimaryButton("Close") { onClose(false) }
            } else if isMuted {
                Notice(
                    .attention, title: Text("Notifications are off"),
                    detail: Text(
                        "Turn them on for Topset in your iPhone’s Settings, and the next bedtime can remind you."))
                PrimaryButton("Done") { onClose(true) }
            } else {
                PrimaryButton(CoachText.button(advice), detail: nil, action: take)
                SecondaryButton("\(CoachText.decline(advice.answer))") {
                    ProgramBook(context: context).turnDown(advice, from: review)
                    onClose(false)
                }
            }
        }
    }

    private func take() {
        guard !isAsking else { return }
        guard ProgramBook(context: context).take(advice, from: review) else {
            isOutdated = true
            return
        }
        guard case .sleepEarlier(let bedtime) = advice.fix.step else {
            onClose(true)
            return
        }
        isAsking = true
        Task {
            if await BedReminder.turnOn(bedtime, in: context, permissions: permissions) {
                onClose(true)
            } else {
                isMuted = true
            }
        }
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onConnect()
    }
}
