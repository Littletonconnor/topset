import Testing
import UIKit

@testable import DesignSystem

@MainActor
@Suite("AI marks")
struct AIMarkTests {
    @Test("stored client names pick their brand, and Grok Build is stored as cursor")
    func brands() {
        #expect(AIMark.Brand(rawValue: "claude") == .claude)
        #expect(AIMark.Brand(rawValue: "chatgpt") == .chatgpt)
        #expect(AIMark.Brand(rawValue: "gemini") == .gemini)
        #expect(AIMark.Brand(rawValue: "cursor") == .grokBuild)
        #expect(AIMark.Brand(rawValue: "someone-else") == nil)
    }

    @Test("every recognised app's logo is in the bundle")
    func assets() {
        for brand in AIMark.Brand.allCases {
            guard let asset = brand.asset else { continue }
            #expect(UIImage(named: asset, in: .module, with: nil) != nil, "missing \(asset)")
        }
    }
}
