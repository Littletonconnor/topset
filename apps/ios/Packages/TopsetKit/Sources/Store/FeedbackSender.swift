import Contracts
import Foundation
import SwiftData
import os

/// Settings › Send feedback. A tap saves the message on the phone and queues
/// it in the outbox in the same save, so it goes out the next time sync runs,
/// online or not, and is never lost if the app closes first.
@MainActor
public struct FeedbackSender {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "feedback")
    private let context: ModelContext
    private let appVersion: String
    private let device: String

    /// - Parameters:
    ///   - appVersion: the marketing version and build, such as "1.0 (42)".
    ///   - device: the phone, `FeedbackSender.device` unless a test names one.
    public init(context: ModelContext, appVersion: String, device: String = Self.device) {
        self.context = context
        self.appVersion = appVersion
        self.device = device
    }

    /// Whether a draft would send: something besides spaces, and not over the limit.
    public static func canSend(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= FeedbackRecord.maxCharacters
    }

    /// Saves and queues one message. Returns nil, saving nothing, for a draft that can't send.
    @discardableResult
    public func send(_ text: String, screen: String?, at date: Date = .now) -> FeedbackMessage? {
        guard Self.canSend(text) else { return nil }
        let message = FeedbackMessage(
            body: text.trimmingCharacters(in: .whitespacesAndNewlines), appVersion: appVersion, device: device,
            screen: screen, at: date)
        context.insert(message)
        Outbox.enqueue(.putFeedback, recordID: message.id, in: context, at: date)
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save feedback: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "feedback.save")
            return nil
        }
        Diagnostics.note("Feedback sent", area: "feedback")
        return message
    }

    /// The model and system, "iPhone17,1 · iOS 26.2": enough to reproduce a
    /// bug, nothing that names the lifter.
    public nonisolated static var device: String {
        var system = utsname()
        uname(&system)
        let model = withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(model) · iOS \(version.majorVersion).\(version.minorVersion)"
    }
}
