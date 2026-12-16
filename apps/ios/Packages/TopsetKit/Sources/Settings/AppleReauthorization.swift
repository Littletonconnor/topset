import AuthenticationServices
import Store
import UIKit

/// Delete account's Sign in with Apple step: Apple's sheet asks once more,
/// and its fresh authorization code lets the server end Apple's grant, as
/// Apple requires of apps that offer it. Nil when the lifter cancels or Apple
/// gives no code; the account is deleted either way.
@MainActor
enum AppleReauthorization {
    static func code() async -> String? {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = []
        let delegate = Delegate()
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = delegate
        controller.presentationContextProvider = delegate
        return await withCheckedContinuation { continuation in
            delegate.finish = { continuation.resume(returning: $0) }
            controller.performRequests()
        }
    }

    /// Answers the controller once; it holds itself until then.
    private final class Delegate: NSObject, ASAuthorizationControllerDelegate,
        ASAuthorizationControllerPresentationContextProviding
    {
        var finish: ((String?) -> Void)?
        private var retained: Delegate?

        override init() {
            super.init()
            retained = self
        }

        func authorizationController(
            controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization
        ) {
            let credential = authorization.credential as? ASAuthorizationAppleIDCredential
            answer(credential?.authorizationCode.map { String(decoding: $0, as: UTF8.self) })
        }

        func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
            if (error as? ASAuthorizationError)?.code != .canceled {
                Diagnostics.report(error, area: "settings.apple-reauthorization")
            }
            answer(nil)
        }

        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            return scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
        }

        private func answer(_ code: String?) {
            finish?(code)
            finish = nil
            retained = nil
        }
    }
}
