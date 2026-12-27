@_exported import SwiftUI

public class ASAuthorizationRequest: NSObject {}
public final class ASAuthorizationAppleIDRequest: ASAuthorizationRequest {
    public var requestedScopes: [ASAuthorization.Scope]?
    public var nonce: String?
    public var state: String?
}
public final class ASAuthorizationAppleIDProvider: NSObject {
    public func createRequest() -> ASAuthorizationAppleIDRequest { ASAuthorizationAppleIDRequest() }
}
public protocol ASAuthorizationCredential: NSObjectProtocol {}
public final class ASAuthorizationAppleIDCredential: NSObject, ASAuthorizationCredential {
    public let user = ""
    public let email: String? = nil
    public let fullName: PersonNameComponents? = nil
    public let identityToken: Data? = nil
    public let authorizationCode: Data? = nil
}
public final class ASAuthorization: NSObject {
    public struct Scope: Hashable, Sendable { public static let fullName = Self(), email = Self() }
    public let credential: any ASAuthorizationCredential = ASAuthorizationAppleIDCredential()
}
public struct ASAuthorizationError: Error {
    public enum Code: Int, Sendable { case unknown, canceled, invalidResponse, notHandled, failed }
    public let code: Code
}
public typealias ASPresentationAnchor = UIWindow
@MainActor public protocol ASAuthorizationControllerDelegate: NSObjectProtocol {
    func authorizationController(
        controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization)
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error)
}
@MainActor public protocol ASAuthorizationControllerPresentationContextProviding: NSObjectProtocol {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor
}
@MainActor public final class ASAuthorizationController: NSObject {
    public weak var delegate: (any ASAuthorizationControllerDelegate)?
    public weak var presentationContextProvider: (any ASAuthorizationControllerPresentationContextProviding)?
    public init(authorizationRequests: [ASAuthorizationRequest]) {}
    public func performRequests() {}
}
public struct SignInWithAppleButton: PrimitiveView {
    public struct Label: Sendable { public static let signIn = Self(), signUp = Self(), `continue` = Self() }
    public struct Style: Sendable { public static let black = Self(), white = Self(), whiteOutline = Self() }
    public init(
        _ label: Label = .signIn, onRequest: @escaping (ASAuthorizationAppleIDRequest) -> Void,
        onCompletion: @escaping (Result<ASAuthorization, any Error>) -> Void
    ) {}
}
extension View {
    nonisolated public func signInWithAppleButtonStyle(_ style: SignInWithAppleButton.Style) -> some View {
        modifier(EmptyModifier())
    }
}
