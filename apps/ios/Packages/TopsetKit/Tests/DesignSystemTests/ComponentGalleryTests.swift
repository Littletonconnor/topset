import DesignSystem
import Foundation
import SwiftUI
import Testing
import UIKit

/// Every gallery component, rendered in light and dark at 2x, matches its
/// reviewed image in `Baselines/`. A component without one records it there
/// and passes: only a Mac can draw the first image, so failing would break
/// main for every new component. CI prints it in the job log, to be reviewed
/// and committed. To change a component's look on purpose, delete its images
/// in the same change. The images are drawn by the CPU, as `xcode.sh test`
/// runs without a booted simulator; one drawn on a booted simulator's GPU
/// differs at its edges.
@MainActor
@Suite("Component baselines")
struct ComponentGalleryTests {
    nonisolated static let schemes: [ColorScheme] = [.light, .dark]
    private let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Baselines")

    @Test("each component looks as reviewed", arguments: schemes)
    func matchesBaselines(scheme: ColorScheme) throws {
        for entry in ComponentGallery.entries {
            let name = "\(entry.id)-\(scheme == .dark ? "dark" : "light")"
            let png = try #require(render(entry.view, scheme: scheme), "\(name) did not render")
            let file = folder.appending(path: "\(name).png")
            guard let baseline = try? Data(contentsOf: file) else {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try png.data.write(to: file)
                continue
            }
            let difference = Pixels.difference(png.pixels, Pixels(png: baseline))
            if difference > 0.001 {
                try png.data.write(to: folder.appending(path: "\(name).actual.png"))
                Issue.record("\(name) differs from its baseline in \(Int(difference * 10000))‱ of pixels.")
            }
        }
    }

    private func render(_ view: AnyView, scheme: ColorScheme) -> (data: Data, pixels: Pixels?)? {
        let renderer = ImageRenderer(
            content:
                view
                .padding(Space.s4)
                .frame(width: 390)
                .background(Palette.bg)
                .environment(\.colorScheme, scheme)
                .environment(\.isSettled, true)
                .environment(\.dynamicTypeSize, .large)
                .environment(\.locale, Locale(identifier: "en_US"))
        )
        renderer.scale = 2
        guard let data = renderer.uiImage?.pngData() else { return nil }
        return (data, Pixels(png: data))
    }
}

/// An image's RGBA bytes, for a comparison that ignores PNG encoding.
struct Pixels {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    init?(png: Data) { self.init(image: UIImage(data: png)?.cgImage) }

    init?(image: CGImage?) {
        guard let image else { return nil }
        width = image.width
        height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else { return nil }
        self.bytes = bytes
    }

    /// The share of pixels that differ by more than 2 in any channel; 1 when
    /// either is missing or the sizes differ.
    static func difference(_ lhs: Pixels?, _ rhs: Pixels?) -> Double {
        guard let lhs, let rhs, lhs.width == rhs.width, lhs.height == rhs.height else { return 1 }
        var differing = 0
        for pixel in stride(from: 0, to: lhs.bytes.count, by: 4) {
            let changed = (0..<4).contains { abs(Int(lhs.bytes[pixel + $0]) - Int(rhs.bytes[pixel + $0])) > 2 }
            if changed { differing += 1 }
        }
        return Double(differing) / Double(lhs.width * lhs.height)
    }
}
