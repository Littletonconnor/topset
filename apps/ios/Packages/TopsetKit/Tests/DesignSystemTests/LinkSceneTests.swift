import Foundation
import Testing
import UIKit

@testable import DesignSystem

@MainActor
@Suite("A link's scene")
struct LinkSceneTests {
    @Test("Messages gets a picture it can fill a link with, small enough for the server to keep")
    func jpeg() async throws {
        let scenes: [LinkScene] = [
            .friend(name: "Connor"),
            .program(name: "Strength and Size", lines: ["4 days a week", "8 weeks"], days: ["Upper", "Lower"]),
            .workout(name: "Lower", tally: "14 sets, 2 PRs", lifts: [.init("back-squat", sets: 5)]),
            .bar(figure: "255 lb × 6", lift: "Back Squat PR", plates: [WeightPlate(45, metric: false)]),
            .lift(exerciseID: "back-squat", title: "Back Squat", detail: "New PR"),
        ]
        for scene in scenes {
            let jpeg = try #require(await scene.jpeg())
            #expect(jpeg.count <= 200_000)
            let image = try #require(UIImage(data: jpeg))
            #expect(image.size == CGSize(width: 1_200, height: 630))
        }
    }
}
