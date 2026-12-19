import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

/// A friend link as a QR code, for adding someone standing next to you: they
/// point the iPhone camera at it and Topset opens at "Add Sam as a friend?".
enum QRCode {
    /// One Core Image context for every code: making one is the slow part.
    private static let context = CIContext()

    /// The code drawn crisp at any size, or nil if Core Image could not draw it.
    static func image(for text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
            let drawn = context.createCGImage(output, from: output.extent)
        else { return nil }
        return UIImage(cgImage: drawn)
    }
}
