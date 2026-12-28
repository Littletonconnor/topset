import MessageUI
import SwiftUI
import UniformTypeIdentifiers

/// A picture on its way into a message, for `.sheet(item:)`.
public struct PictureMessage: Identifiable {
    public let id = UUID()
    fileprivate let png: Data

    public init(png: Data) { self.png = png }
}

/// Apple's own new message, opened over the app with the picture already in it: the lifter picks who and sends. Only
/// the picture goes; anything said with it is typed there.
public struct MessageSheet: View {
    private let message: PictureMessage
    private let onDone: (_ sent: Bool) -> Void

    /// False on a phone with no messages set up, where the share sheet stands in.
    public static var isReady: Bool {
        MFMessageComposeViewController.canSendText() && MFMessageComposeViewController.canSendAttachments()
    }

    /// - Parameter onDone: closes the sheet; it stays open until told to.
    public init(_ message: PictureMessage, onDone: @escaping (_ sent: Bool) -> Void) {
        self.message = message
        self.onDone = onDone
    }

    public var body: some View {
        Composer(message: message, onDone: onDone).ignoresSafeArea()
    }
}

private struct Composer: UIViewControllerRepresentable {
    let message: PictureMessage
    let onDone: (Bool) -> Void

    func makeCoordinator() -> MessageEnd { MessageEnd(onDone) }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.addAttachmentData(
            message.png, typeIdentifier: UTType.png.identifier, filename: "Workout.png")
        return controller
    }

    func updateUIViewController(_ controller: MFMessageComposeViewController, context: Context) {}
}

/// Hears that the message was sent or cancelled.
final class MessageEnd: NSObject, MFMessageComposeViewControllerDelegate {
    private let onDone: (Bool) -> Void

    init(_ onDone: @escaping (Bool) -> Void) { self.onDone = onDone }

    func messageComposeViewController(
        _ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult
    ) {
        onDone(result == .sent)
    }
}
