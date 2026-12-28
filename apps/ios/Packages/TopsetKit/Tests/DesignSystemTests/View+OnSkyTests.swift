import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("Words and controls on a sky")
struct OnSkyTests {
    @Test("a control over a picture is drawn for its sky, not for the phone's setting")
    func scheme() {
        #expect(TrailLight.allCases.map(\.scheme) == [.light, .dark, .dark])
    }
}
