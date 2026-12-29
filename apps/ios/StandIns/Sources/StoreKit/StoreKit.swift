@_exported import Foundation
@_exported import FoundationGaps
import SwiftUI

public enum VerificationResult<Signed: Sendable>: Sendable {
    case verified(Signed)
    case unverified(Signed, VerificationError)
    public enum VerificationError: Error { case invalidSignature }
    public var unsafePayloadValue: Signed {
        switch self {
        case .verified(let value), .unverified(let value, _): value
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

extension VerificationResult where Signed == Transaction {
    public var jwsRepresentation: String { "" }
}
extension VerificationResult where Signed == Product.SubscriptionInfo.RenewalInfo {
    public var jwsRepresentation: String { "" }
}

/// A shop that sells nothing: the app takes that as the App Store out of reach.
public struct Product: Identifiable, Hashable, Sendable {
    public struct SubscriptionPeriod: Hashable, Sendable {
        public enum Unit: Hashable, Sendable { case day, week, month, year }
        public let unit: Unit
        public let value: Int
    }
    public struct SubscriptionOffer: Hashable, Sendable {
        public struct PaymentMode: RawRepresentable, Hashable, Sendable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let freeTrial = Self(rawValue: "FreeTrial")
        }
        public let paymentMode: PaymentMode
        public let period: SubscriptionPeriod
        public let periodCount: Int
    }
    public struct SubscriptionInfo: Hashable, Sendable {
        public struct RenewalInfo: Sendable {
            public let willAutoRenew: Bool
            public let gracePeriodExpirationDate: Date?
        }
        public struct Status: Sendable {
            public let renewalInfo: VerificationResult<RenewalInfo>
        }
        public let introductoryOffer: SubscriptionOffer?
        public var isEligibleForIntroOffer: Bool { get async { false } }
    }
    public struct PurchaseOption: Hashable, Sendable {
        let account: UUID
        public static func appAccountToken(_ token: UUID) -> Self { Self(account: token) }
    }
    public enum PurchaseResult: Sendable {
        case success(VerificationResult<Transaction>)
        case userCancelled
        case pending
    }
    public let id: String
    public let displayPrice: String
    public let price: Decimal
    public let subscription: SubscriptionInfo?
    public var priceFormatStyle: Decimal.FormatStyle.Currency { .currency(code: "USD") }
    public static func products<Identifiers: Collection>(for identifiers: Identifiers) async throws -> [Product]
    where Identifiers.Element == String { [] }
}

public struct Transaction: Identifiable, Sendable {
    public struct Offer: Sendable {
        public struct PaymentMode: RawRepresentable, Hashable, Sendable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let freeTrial = Self(rawValue: "FreeTrial")
        }
        public let paymentMode: PaymentMode?
    }
    public struct Transactions: AsyncSequence, Sendable {
        public typealias Element = VerificationResult<Transaction>
        public struct AsyncIterator: AsyncIteratorProtocol {
            public mutating func next() async -> Element? { nil }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    }
    public let id: UInt64
    public let productID: String
    public let expirationDate: Date?
    public let revocationDate: Date?
    public let offer: Offer?
    public var subscriptionStatus: Product.SubscriptionInfo.Status? { get async { nil } }
    public static var updates: Transactions { Transactions() }
    public static func latest(for productID: String) async -> VerificationResult<Transaction>? { nil }
    public func finish() async {}
}

public enum StoreKitError: Error {
    case unknown
    case userCancelled
    case networkError(URLError)
    case systemError(any Error)
    case notAvailableInStorefront
    case notEntitled
    case unsupported
    case invalidPresentationContext
}
extension AppStore {
    public static func sync() async throws {}
}

@MainActor public struct PurchaseAction: Sendable {
    nonisolated init() {}
    public func callAsFunction(_ product: Product, options: Set<Product.PurchaseOption> = []) async throws
        -> Product.PurchaseResult
    { .userCancelled }
}
extension EnvironmentValues {
    public var purchase: PurchaseAction { PurchaseAction() }
}
extension View {
    nonisolated public func offerCodeRedemption(
        isPresented: Binding<Bool>, onCompletion: @escaping @MainActor (Result<Void, any Error>) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func manageSubscriptionsSheet(isPresented: Binding<Bool>) -> some View { Modified(self) }
}
