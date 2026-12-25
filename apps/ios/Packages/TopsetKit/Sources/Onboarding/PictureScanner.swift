import CoreGraphics
import Foundation
import HistoryFiles
import Store
import Vision

/// Reads the text in a picture on the phone, with Apple's text recognition.
/// Nothing leaves the phone.
enum PictureScanner {
    @concurrent
    static func text(in picture: Data) async -> [PictureText] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Correction turns "8 x 185" into words.
        request.usesLanguageCorrection = false
        do {
            let found = try await request.perform(on: picture)
            return found.compactMap { line in
                guard let best = line.topCandidates(1).first else { return nil }
                // Vision measures up from the bottom left; a page is read from the top.
                let box = line.boundingBox.cgRect
                return PictureText(
                    best.string, x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height,
                    confidence: Double(best.confidence))
            }
        } catch {
            Diagnostics.report(error, area: "import.pictures")
            return []
        }
    }
}
