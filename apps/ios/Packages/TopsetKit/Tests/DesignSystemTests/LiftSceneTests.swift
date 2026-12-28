import CoreGraphics
import Foundation
import Testing
import UIKit

@testable import DesignSystem

@MainActor
@Suite("The lifter in the landscape")
struct LiftSceneTests {
    @Test("DrawingFeet.json has every drawing's lowest line, so every lifter stands on the ground")
    func feet() throws {
        let measured = try ExerciseIconMap.allDrawings.reduce(into: [String: Int]()) { rows, drawing in
            let row: Int = try #require(Self.lowestRow(of: drawing), "\(drawing) has none")
            rows[drawing] = row
        }
        #expect(measured.values.allSatisfy { $0 > DrawingFeet.rows / 2 && $0 <= DrawingFeet.rows })
        guard measured != DrawingFeet.lowest else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        Issue.record("DrawingFeet.json should be:\n\(String(decoding: try encoder.encode(measured), as: UTF8.self))")
    }

    /// The lowest row a drawing reaches in a small copy of it, counting from 1.
    private static func lowestRow(of drawing: String) -> Int? {
        guard let image = UIImage(named: "exercise-\(drawing)", in: ExerciseIconMap.bundle, with: nil) else {
            return nil
        }
        let side = DrawingFeet.rows
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let square = CGRect(x: 0, y: 0, width: side, height: side)
        let small = UIGraphicsImageRenderer(size: square.size, format: format).image { _ in image.draw(in: square) }
        guard let bytes = Pixels(image: small.cgImage)?.bytes else { return nil }
        let lowest = (0..<side).last { row in (0..<side).contains { bytes[(row * side + $0) * 4 + 3] > 60 } }
        return lowest.map { $0 + 1 }
    }

    @Test("the lowest line is on the ground, and the whole drawing is in the picture", arguments: [0.6, 0.85, 1.0])
    func stands(feet: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 370, height: 148), across: 0.5)
        let place = layout.place(feet: feet)
        #expect(abs(place.height + layout.figure * feet - layout.ground) < 0.001)
        #expect(place.height > -layout.figure * 0.03)
    }

    @Test("a lifter standing above a button keeps their head in the picture", arguments: [60, 90, 160])
    func clearOfButton(clear: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 370, height: 320), across: 0.5, clear: clear, place: .gym)
        #expect(layout.ground <= layout.size.height - clear)
        #expect(layout.place(feet: 1).height > 0)
    }

    @Test(
        "the plate is whole under a title, with no window bar behind the words",
        arguments: [ScenePlace.land, .treadmill, .gym], [230, 420, 670] as [CGFloat])
    func underTitle(place: ScenePlace, height: CGFloat) {
        let layout = LiftSceneLayout(
            size: CGSize(width: 402, height: height), across: 0.5, clear: min(62, height * 0.13), place: place,
            title: 115)
        #expect(layout.sun.minY >= 114.9 && layout.figure > 40)
        // A lifter out on the land stands on it, never above it.
        #expect(place != .land || layout.ground >= layout.floor)
        #expect(layout.windowBars.allSatisfy { !(0.3...0.68).contains($0) })
    }

    @Test("the plate stands behind the lifter, whole and as tall as they are", arguments: [0.3, 0.5, 0.7])
    func sun(across: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 370, height: 148), across: across)
        #expect(abs(layout.sun.midX - layout.size.width * across) < 0.001)
        #expect(layout.sun.width >= layout.figure * 0.9)
        #expect(layout.sun.minY > 0 && layout.sun.minX > 0 && layout.sun.maxX < layout.size.width)
    }

    @Test("a card's plate is clear of its words", arguments: [88, 132])
    func words(height: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 358, height: height), across: 0.79)
        #expect(layout.sun.minX > 220 && layout.sun.maxX < layout.size.width)
    }

    @Test("three lines of words on a small widget end above the plate", arguments: [158, 170])
    func smallWidget(side: CGFloat) {
        let layout = LiftSceneLayout(
            size: CGSize(width: side, height: side), across: SmallScene.across, share: SmallScene.share)
        // 16 of margin, then 17, 27 and 17: the plate's very top may touch the last line's descenders.
        #expect(layout.sun.minY >= 72)
        #expect(layout.sun.maxX < side)
    }
}
