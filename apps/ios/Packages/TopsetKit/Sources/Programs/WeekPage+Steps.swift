import DesignSystem
import Foundation
import Store
import SwiftUI

/// Each of the week's pages and the buttons under it.
extension WeekPage {
    @ViewBuilder
    func page(_ step: WeekStep, in place: StepPlace) -> some View {
        switch step {
        case .week: week(place)
        case .goals: goals(place)
        case .results: results(place)
        case .maxes: question(.maxes, eyebrow: String(localized: "Your maxes"), place)
        case .next:
            if let next = review.nextBlock {
                whatsNext(next, place)
            } else {
                question(.next, eyebrow: WeekStep.ahead(review), place)
            }
        }
    }

    @ViewBuilder
    func dock(_ step: WeekStep) -> some View {
        let then = steps.firstIndex(of: step).flatMap { steps.dropFirst($0 + 1).first }
        switch step {
        case .week, .results: onward(to: then)
        case .goals:
            VStack(spacing: Space.s1) {
                if hitNow {
                    Button("Set the next goal") { showingGoals = true }
                        .font(.topsetHeadline)
                        .foregroundStyle(.white)
                        .buttonStyle(.plain)
                        .frame(minHeight: HitTarget.min)
                }
                onward(to: then)
            }
        case .maxes: answers(ask, then: then)
        case .next: if let next = review.nextBlock { choose(next) } else { answers(ask, then: nil) }
        }
    }

    /// On to the next page, by its name, or out after the last.
    @ViewBuilder
    func onward(to next: WeekStep?) -> some View {
        if let next {
            PrimaryButton(next.opens(review), detail: nil) { Motion.animate(.scroll) { step = next } }
        } else {
            PrimaryButton("Done", action: onClose)
        }
    }

    private func week(_ place: StepPlace) -> some View {
        SkyStep(
            WeekGains.picture(review.gains, instead: WeekText.lift(review)), place: place, light: WeekStep.week.light
        ) {
            SkyWords(
                eyebrow: WeekText.span(review), title: WeekText.opening(review), detail: WeekText.done(review))
        } ground: {
            gains(review.gains, light: WeekStep.week.light)
            if steps.last == .week { reminder }
        }
    }

    private func gains(_ gains: [WeeklyCheckIn.LiftResult], light: TrailLight) -> some View {
        VStack(spacing: Space.s4) {
            GroundFigures(WeekGains.figures(gains), light: light)
            if let rest = WeekGains.rest(gains) {
                Text(verbatim: rest).font(.topsetFootnote).multilineTextAlignment(.center)
                    .padding(.horizontal, Space.s5)
            }
        }
    }

    private func goals(_ place: StepPlace) -> some View {
        let light = WeekStep.goals.light
        let pins = GoalPinWords.pins(review.goals, gains: review.gains)
        let words = WeekGoalWords(review)
        return SkyStep(.pins(pins), place: place, light: light) {
            SkyWords(
                eyebrow: String(localized: "Your goals"), title: words?.title ?? "",
                detail: words?.hit
                    ?? (review.gains.isEmpty
                        ? String(localized: "Full is your goal.")
                        : String(localized: "Full is your goal. Gold is this week.")))
        } ground: {
            Button {
                showingGoals = true
            } label: {
                GoalPins.Names(pins, light: light).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(program == nil)
            .accessibilityHint(Text("Opens your goals"))
            if steps.last == .goals { reminder }
        }
    }

    /// A goal was hit this week, and there is time for another.
    private var hitNow: Bool { canChange && WeekGoalWords(review)?.hit != nil }

    private func results(_ place: StepPlace) -> some View {
        let light = WeekStep.results.light
        let pins = GoalPinWords.pins(review.results)
        let up = review.results.filter(\.isUp)
        return SkyStep(
            pins.isEmpty ? WeekGains.picture(up, instead: WeekText.lift(review)) : .pins(pins), place: place,
            light: light
        ) {
            SkyWords(
                eyebrow: WeekText.ending(review), title: WeekText.opening(review),
                detail: pins.isEmpty
                    ? WeekText.done(review) : String(localized: "Gold is what you added in \(review.weeks) weeks."))
        } ground: {
            if pins.isEmpty { gains(up, light: light) } else { GoalPins.Names(pins, light: light) }
        }
    }

    private func question(_ step: WeekStep, eyebrow: String, _ place: StepPlace) -> some View {
        let words = words(ask)
        return SkyStep(words.picture, place: place, light: step.light) {
            SkyWords(eyebrow: eyebrow, title: words.title, detail: words.detail)
        } ground: {
            GroundFigures(words.ground, light: step.light)
            if step == .next { reminder }
        }
    }

    private func whatsNext(_ next: BlockCheckIn, _ place: StepPlace) -> some View {
        SkyStep(.lifter(WeekText.lift(review)), place: place, light: WeekStep.next.light) {
            SkyWords(
                eyebrow: String(localized: "What’s next?"), title: WhatsNextChoice.title(keepsGoing: keepsGoing),
                detail: WhatsNextChoice.detail(next, keepsGoing: keepsGoing))
        } ground: {
            WhatsNextChoice(next: next, keepsGoing: $keepsGoing, off: $off).padding(.horizontal, Space.s4)
            reminder
        }
    }

    @ViewBuilder
    private func choose(_ next: BlockCheckIn) -> some View {
        if keepsGoing {
            PrimaryButton("Keep going") {
                ProgramBook(context: context).answer(next, off: off)
                onClose()
            }
        } else {
            ButtonPair {
                SecondaryButton("Build it yourself") { onNew(.build) }
                PrimaryButton("Find my program") { onNew(.forMe) }
            }
        }
    }

    private var reminder: some View {
        WeekReminderOffer(permissions: permissions)
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
    }
}
