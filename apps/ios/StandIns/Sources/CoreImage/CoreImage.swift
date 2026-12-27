@_exported import CoreGraphics

public final class CIImage: NSObject {
    public var extent: CGRect { .zero }
    public func transformed(by transform: CGAffineTransform) -> CIImage { self }
}
public final class CIContext: NSObject {
    public func createCGImage(_ image: CIImage, from rect: CGRect) -> CGImage? { nil }
}
public class CIFilter: NSObject { public var outputImage: CIImage? { nil } }
