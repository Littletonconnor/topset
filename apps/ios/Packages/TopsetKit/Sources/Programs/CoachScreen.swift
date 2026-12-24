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
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false
    /// The program changed while this was open, so the fix no longer fits it.
    @State private var isOutdated = false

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
                    header
                    if let sets = CoachText.setsNow(advice.answer) { picture(sets) }
                    TitledSection("The fix") { fix }
                    let facts = CoachText.cleared(advice.answer)
                    if !facts.isEmpty {
                        TitledSection("Not the problem") { cleared(facts) }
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

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: CoachText.title(advice.answer)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: CoachText.lead(advice.answer)).font(.topsetBody).foregroundStyle(Palette.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Space.s2)
    }

    /// The muscle's week as a loaded bar: a plate for each set, outlines for the ones to add.
    private func picture(_ sets: (now: String, aim: String)) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                SetsBar(now: advice.answer.from ?? 0, aim: advice.answer.to ?? 0)
                Text("\(Text(verbatim: sets.now).fontWeight(.semibold).foregroundStyle(Palette.ink)) \(sets.aim)")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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

    private func cleared(_ facts: [CoachText.Fact]) -> some View {
        VStack(spacing: 0) {
            ForEach(facts) { fact in
                if fact.id != facts.first?.id { Divider().padding(.leading, PageRow.inset) }
                HStack(spacing: Space.s3) {
                    RowIcon("checkmark.circle.fill", tint: Palette.statusUp)
                    AnswerText(title: fact.title, detail: fact.detail)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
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
        if ProgramBook(context: context).take(advice, from: review) {
            onClose(true)
        } else {
            isOutdated = true
        }
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onConnect()
    }
}
