// `import CoreImage.CIFilterBuiltins` names a submodule, which Swift alone can't declare: the build drops the line.
extension CIFilter {
    public final class QRCodeGenerator: CIFilter {
        public var message = Data()
        public var correctionLevel = "M"
    }
    public class func qrCodeGenerator() -> QRCodeGenerator { QRCodeGenerator() }
}
