import Contracts
import DesignSystem
import Onboarding
import Store
import SwiftUI
import Training

/// The first-day guide, between the end of setup and the first look at Today.
extension RootView {
    /// Setup ended: the guide opens, unless this phone has had it, and what
    /// setup asked for next waits until it is over.
    func finishSetup(_ result: OnboardingResult) {
        guard GuideProgress().begin(on: GuidePage.log.rawValue, then: result.rawValue) else {
            handoff = result
            return
        }
        guidePage = .log
    }

    func turnGuide(to page: GuidePage) {
        GuideProgress().turn(to: page.rawValue)
        // The practice pages turn themselves; only Today changes what is under them.
        guard page == .today else { return }
        showTodayGuide()
        guidePage = page
    }

    /// Finished, or skipped from any page: on to what setup asked for.
    func endGuide() {
        let progress = GuideProgress()
        let next = progress.next.flatMap(OnboardingResult.init(rawValue:))
        progress.end()
        Motion.animate(.exit) {
            guidePage = nil
            todayGuide = nil
        }
        handoff = next
    }

    /// The last card, over the lifter's own Today, with the tabs in reach.
    func showTodayGuide() {
        guard let athlete = Profile(context: context).current() else { return }
        let pages = GuidePage.pages(
            fixedWeights: athlete.preferences?.progression == .fixed,
            hasAI: Profile(context: context).hasConnection, replaying: false)
        let next = GuideProgress().next.flatMap(OnboardingResult.init(rawValue:)) ?? .home
        let practice = Practice()
        practice.card = Practice.Card(
            step: GuideModel.step(.today, in: pages),
            words: GuideScript(countsRepsLeft: athlete.experience == .new).today,
            isTried: true, hasBack: true,
            buttons: Practice.Card.Buttons(next: next.guideButton, leave: nil))
        practice.onNext = { endGuide() }
        practice.onBack = {
            guard let last = pages.last(where: { $0 != .today }) else { return }
            GuideProgress().turn(to: last.rawValue)
            guidePage = last
            todayGuide = nil
        }
        todayGuide = practice
    }
}

extension OnboardingResult {
    /// The guide's last button, named after what it opens.
    var guideButton: String {
        switch self {
        case .buildForMe: String(localized: "See your program")
        case .buildProgram: String(localized: "Build your program")
        case .askAI: String(localized: "Ask your AI")
        case .home: String(localized: "Open Today")
        }
    }
}
