import AuthenticationServices
import Contracts
import UIKit

/// iOS's own passkey sheets. Nil from either call: the person closed it, or there was nothing to show.
@MainActor
public protocol PasskeySheet {
    /// Makes a passkey for `challenge`'s account, after Face ID.
    func make(for challenge: PasskeyChallenge) async throws(SignInError) -> NewPasskey?
    /// Asks which passkey to sign in with. Shows nothing when this phone has none for Topset.
    func sign(_ challenge: PasskeyChallenge) async throws(SignInError) -> SignedPasskey?
    /// Tells the phone that no account has this passkey any more, so it stops being offered.
    func forget(_ credentialID: Data, domain: String) async
}

/// The real sheets.
public struct SystemPasskeySheet: PasskeySheet {
    public init() {}

    public func make(for challenge: PasskeyChallenge) async throws(SignInError) -> NewPasskey? {
        guard let owner = challenge.owner else { throw .failed }
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(
            relyingPartyIdentifier: challenge.domain)
        let request = provider.createCredentialRegistrationRequest(
            challenge: challenge.challenge, name: owner.name, userID: owner.id)
        request.userVerificationPreference = .required
        guard case .made(let passkey) = try await SheetAnswer.ask(request, options: []) else { return nil }
        return passkey
    }

    public func sign(_ challenge: PasskeyChallenge) async throws(SignInError) -> SignedPasskey? {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(
            relyingPartyIdentifier: challenge.domain)
        let request = provider.createCredentialAssertionRequest(challenge: challenge.challenge)
        request.userVerificationPreference = .required
        let answer = try await SheetAnswer.ask(request, options: .preferImmediatelyAvailableCredentials)
        guard case .signed(let passkey) = answer else { return nil }
        return passkey
    }

    public func forget(_ credentialID: Data, domain: String) async {
        do {
            try await ASCredentialUpdater().reportUnknownPublicKeyCredential(
                relyingPartyIdentifier: domain, credentialID: credentialID)
        } catch {
            Diagnostics.report(error, area: "auth.passkey-forget")
        }
    }
}

/// One sheet's answer. It holds itself and its controller until then, so neither is released while the sheet is up.
@MainActor
private final class SheetAnswer: NSObject, ASAuthorizationControllerDelegate,
    ASAuthorizationControllerPresentationContextProviding
{
    enum Passkey: Sendable {
        case made(NewPasskey)
        case signed(SignedPasskey)
        /// The person closed the sheet, or no window is showing.
        case none
    }

    private typealias Answer = Result<Passkey, SignInError>

    private let anchor: ASPresentationAnchor
    private var controller: ASAuthorizationController?
    private var waiting: CheckedContinuation<Answer, Never>?
    private var retained: SheetAnswer?

    private init(anchor: ASPresentationAnchor) {
        self.anchor = anchor
    }

    static func ask(
        _ request: ASAuthorizationRequest, options: ASAuthorizationController.RequestOptions
    ) async throws(SignInError) -> Passkey {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) else { return .none }
        let answer = SheetAnswer(anchor: window)
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = answer
        controller.presentationContextProvider = answer
        let result = await withCheckedContinuation { continuation in
            answer.waiting = continuation
            answer.controller = controller
            answer.retained = answer
            controller.performRequests(options: options)
        }
        return try result.get()
    }

    func authorizationController(
        controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        switch authorization.credential {
        case let made as ASAuthorizationPlatformPublicKeyCredentialRegistration:
            guard let attestation = made.rawAttestationObject else { return finish(.failure(.failed)) }
            let passkey = NewPasskey(
                credentialID: made.credentialID, clientData: made.rawClientDataJSON, attestation: attestation)
            finish(.success(.made(passkey)))
        case let signed as ASAuthorizationPlatformPublicKeyCredentialAssertion:
            let passkey = SignedPasskey(
                credentialID: signed.credentialID, clientData: signed.rawClientDataJSON,
                authenticatorData: signed.rawAuthenticatorData, signature: signed.signature, userID: signed.userID)
            finish(.success(.signed(passkey)))
        default: finish(.success(.none))
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        guard (error as? ASAuthorizationError)?.code != .canceled else { return finish(.success(.none)) }
        Diagnostics.report(error, area: "auth.passkey-sheet")
        finish(.failure(.failed))
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { anchor }

    private func finish(_ answer: Answer) {
        waiting?.resume(returning: answer)
        waiting = nil
        controller = nil
        retained = nil
    }
}
