@_exported import Foundation
@_exported import FoundationGaps

public enum VerificationResult<Signed: Sendable>: Sendable {
    case verified(Signed)
    public var unsafePayloadValue: Signed {
        switch self {
        case .verified(let value): value
        }
    }
}
public enum AppStore {
    public struct Environment: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let production = Self(rawValue: "Production"), sandbox = Self(rawValue: "Sandbox")
        public static let xcode = Self(rawValue: "Xcode")
    }
}
public struct AppTransaction: Sendable {
    public let environment: AppStore.Environment
    public static var shared: VerificationResult<AppTransaction> {
        get async throws { .verified(AppTransaction(environment: .xcode)) }
    }
}
