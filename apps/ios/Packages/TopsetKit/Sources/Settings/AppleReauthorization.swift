import AuthenticationServices
import Store
import UIKit

/// Delete account's Sign in with Apple step: Apple's sheet asks once more,
/// and its fresh authorization code lets the server end Apple's grant, as
/// Apple requires of apps that offer it. Nil when the lifter cancels or Apple
/// gives no code, or when no window is showing; the account is deleted either way.
@MainActor
enum AppleReauthorization {
    static func code() async -> String? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) else { return nil }
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = []
        let controller = ASAuthorizationController(authorizationRequests: [request])
        let delegate = Delegate(controller: controller, anchor: window)
        controller.delegate = delegate
        controller.presentationContextProvider = delegate
        return await withCheckedContinuation { continuation in
            delegate.finish = { continuation.resume(returning: $0) }
            controller.performRequests()
        }
    }

    /// Answers the controller once. Until then it holds itself and the
    /// controller, so neither is released while Apple's sheet is up.
    private final class Delegate: NSObject, ASAuthorizationControllerDelegate,
        ASAuthorizationControllerPresentationContextProviding
    {
        var finish: ((String?) -> Void)?
        private let anchor: ASPresentationAnchor
        private var retained: Delegate?
        private var controller: ASAuthorizationController?

        init(controller: ASAuthorizationController, anchor: ASPresentationAnchor) {
            self.anchor = anchor
            self.controller = controller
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

        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { anchor }

        private func answer(_ code: String?) {
            finish?(code)
            finish = nil
            controller = nil
            retained = nil
        }
    }
}
