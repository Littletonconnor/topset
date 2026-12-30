import Foundation
import Sentry
import Store

extension CrashReporting {
    /// The event a slow moment becomes: an issue's, with the code that held the main thread meanwhile as its threads.
    /// The first is where it was found most. One with none found it free: the wait was for iOS, the disk or the server.
    nonisolated static func event(for issue: Diagnostics.Issue, looks: [[UInt]]) -> Event {
        let event = event(for: issue)
        let paths = HeavyPath.among(looks)
        event.extra = (event.extra ?? [:]).merging(["looks": looks.count]) { mine, _ in mine }
        if !paths.isEmpty { event.threads = paths.enumerated().map { thread($1, at: $0) } }
        return event
    }

    nonisolated private static func thread(_ path: HeavyPath, at place: Int) -> SentryThread {
        let thread = SentryThread(threadId: NSNumber(value: place))
        thread.name = "main thread, \(Int((path.share * 100).rounded()))% of the wait"
        thread.crashed = false
        thread.current = NSNumber(value: place == 0)
        thread.isMain = true
        thread.stacktrace = SentryStacktrace(frames: path.calls.map(frame), registers: [:])
        return thread
    }

    /// Sentry finds the name and the line from the build's symbols, by the address and the file it was loaded from.
    nonisolated private static func frame(_ address: UInt) -> Frame {
        let frame = Frame()
        frame.instructionAddress = hex(address)
        guard let place = MainStack.place(of: address) else { return frame }
        frame.imageAddress = hex(place.start)
        frame.package = place.file
        frame.function = place.name
        frame.inApp = NSNumber(value: place.file.contains(".app/"))
        return frame
    }

    nonisolated private static func hex(_ address: UInt) -> String {
        let digits = String(address, radix: 16)
        return "0x" + String(repeating: "0", count: max(0, 16 - digits.count)) + digits
    }
}
