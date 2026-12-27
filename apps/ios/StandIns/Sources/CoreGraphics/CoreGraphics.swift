@_exported import Foundation
@_exported import FoundationGaps

public final class CGColorSpace: Sendable {
    public static let sRGB = "sRGB" as String
    public init?(name: String) {}
    init() {}
}

public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace() }

public final class CGColor: Sendable {
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
}

public enum CGImageAlphaInfo: UInt32, Sendable {
    case none, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly
}

public enum CGInterpolationQuality: Int32, Sendable { case `default`, none, low, medium, high }

public final class CGImage: Sendable {
    public let width = 1
    public let height = 1
    init() {}
    public func cropping(to rect: CGRect) -> CGImage? { self }
}

public final class CGContext {
    public var interpolationQuality = CGInterpolationQuality.default
    public var data: UnsafeMutableRawPointer?
    public init?(
        data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int,
        space: CGColorSpace, bitmapInfo: UInt32
    ) {}
    public func setFillColor(_ color: CGColor) {}
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public func fill(_ rect: CGRect) {}
    public func draw(_ image: CGImage, in rect: CGRect) {}
    public func translateBy(x: CGFloat, y: CGFloat) {}
    public func scaleBy(x: CGFloat, y: CGFloat) {}
    public func makeImage() -> CGImage? { CGImage() }
}
