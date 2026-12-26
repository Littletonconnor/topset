import UIKit
import XCTest

/// The month's pictures, each with the words on it, and its log.
extension MonthPhone {
    /// Keeps the screen as a picture and its words, in the order taken.
    func keep(_ name: String) {
        shots += 1
        let file = String(format: "%03d-d%02d-%@", shots, day, name)
        let shot = XCUIScreen.main.screenshot().image
        let size = CGSize(width: 1200 * shot.size.width / shot.size.height, height: 1200)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.6) { _ in
            shot.draw(in: CGRect(origin: .zero, size: size))
        }
        let shots = folder.appending(path: "shots")
        try? small.write(to: shots.appending(path: file + ".jpg"))
        try? Data(TourTarget.describe(app).utf8).write(to: shots.appending(path: file + ".txt"))
        log("kept \(file)")
    }

    /// Keeps a page from its top, one picture a screen, until it stops moving.
    /// Without `back` it stays at the foot: pulling a sheet that is at its top puts it away.
    func keepPage(_ name: String, screens: Int = 3, back: Bool = true) {
        var last = ""
        for page in 1...screens {
            let words = look().words
            if words == last { break }
            last = words
            keep(page == 1 ? name : "\(name)-\(page)")
            if page < screens { scrollDown() }
        }
        guard back else { return }
        scrollUp()
        Launch.settle(0.8)
    }

    func log(_ line: String) {
        let file = folder.appending(path: "month.log")
        guard let handle = try? FileHandle(forWritingTo: file) else { return }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: Data((line + "\n").utf8))
        try? handle.close()
    }
}
