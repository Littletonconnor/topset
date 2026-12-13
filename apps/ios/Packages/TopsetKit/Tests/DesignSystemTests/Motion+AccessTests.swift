import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("Motion")
struct MotionAccessTests {
    @Test("every token keeps its spring with Reduce Motion off")
    func springs() {
        for motion in Motion.allCases {
            #expect(motion.resolved(reduced: false) == motion.spring)
        }
    }

    @Test("with Reduce Motion, layout and scroll land at once and overlays fade")
    func reduced() {
        #expect(Motion.layout.resolved(reduced: true) == nil)
        #expect(Motion.scroll.resolved(reduced: true) == nil)
        #expect(Motion.enter.resolved(reduced: true) == Motion.fade.spring)
        #expect(Motion.exit.resolved(reduced: true) == Motion.fade.spring)
        #expect(Motion.tap.resolved(reduced: true) == Motion.tap.spring)
        #expect(Motion.number.resolved(reduced: true) == Motion.number.spring)
    }
}
