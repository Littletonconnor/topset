@_exported import CoreGraphics

public struct NormalizedRect: Sendable { public let cgRect: CGRect }
public struct RecognizedText: Sendable {
    public let string: String
    public let confidence: Float
}
public struct RecognizedTextObservation: Sendable {
    public let boundingBox: NormalizedRect
    public func topCandidates(_ count: Int) -> [RecognizedText] { [] }
}
public struct RecognizeTextRequest: Sendable {
    public enum RecognitionLevel: Sendable { case accurate, fast }
    public var recognitionLevel = RecognitionLevel.accurate
    public var usesLanguageCorrection = true
    public init() {}
    public func perform(on data: Data) async throws -> [RecognizedTextObservation] { [] }
}
