import SwiftUI
import Testing

@testable import AppFeature

@MainActor
@Suite("LiveBubble")
struct LiveBubbleTests {
    private let screen = CGSize(width: 402, height: 874)

    @Test("grows out of the bar, its foot on the bar's")
    func overBar() {
        let place = BubblePlace(bar: CGRect(x: 21, y: 735, width: 360, height: 48), screen: screen)
        #expect(place.bottom == 91)
        #expect(place.anchor == UnitPoint(x: 0.5, y: 1))
    }

    @Test("beside a shrunken tab bar, it grows out of that side")
    func inline() {
        let place = BubblePlace(bar: CGRect(x: 90, y: 805, width: 291, height: 48), screen: screen)
        #expect(place.bottom == 21)
        #expect(place.anchor.x > 0.5 && place.anchor.x < 1)
    }

    @Test("a bar that hasn't said where it is, or says it is off the screen, gets the usual place")
    func unknown() {
        for bar in [CGRect.zero, CGRect(x: 21, y: 900, width: 360, height: 48)] {
            #expect(BubblePlace(bar: bar, screen: screen).bottom == BubblePlace.usualBottom)
        }
    }

    @Test("one readable column on a wide screen")
    func wide() {
        #expect(BubblePlace(bar: .zero, screen: CGSize(width: 900, height: 900)).width == 440)
    }
}
