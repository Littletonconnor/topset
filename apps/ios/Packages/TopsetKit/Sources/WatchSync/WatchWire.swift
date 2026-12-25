#if canImport(WatchConnectivity)
    import Foundation
    import WatchConnectivity

    /// The link between the phone and the Watch, the same on both. What
    /// arrives comes out of `events` in order; iOS and watchOS call the
    /// delegate off the main thread, so nothing here touches a screen.
    public final class WatchWire: NSObject, WCSessionDelegate, Sendable {
        public enum Event: Sendable {
            /// The link is up, or the other side came into or went out of reach.
            case changed
            case received(Data)
            /// A message sent at once didn't arrive; the queued one still will.
            case failed
        }

        /// The one key a dictionary from the other side carries.
        private static let key = "topset"
        public let events: AsyncStream<Event>
        private let sink: AsyncStream<Event>.Continuation

        override public init() {
            (events, sink) = AsyncStream.makeStream()
            super.init()
        }

        /// Opens the link. Returns at once; `changed` says when it is up.
        public func activate() {
            guard WCSession.isSupported() else { return }
            WCSession.default.delegate = self
            WCSession.default.activate()
        }

        /// Sends now, when the other side is in reach. The Watch's message wakes the phone's app.
        public func send(_ data: Data) {
            guard isUp, WCSession.default.isReachable else { return }
            let sink = sink
            WCSession.default.sendMessageData(data, replyHandler: nil) { @Sendable _ in sink.yield(.failed) }
        }

        /// Leaves the newest word for the other side, in place of any not yet delivered.
        public func leave(_ data: Data) throws {
            guard isUp else { return }
            try WCSession.default.updateApplicationContext([Self.key: data])
        }

        /// Queues a delivery the system makes even with both apps closed, in
        /// place of the ones still waiting, which this one covers.
        public func queue(_ data: Data) {
            guard isUp else { return }
            for waiting in WCSession.default.outstandingUserInfoTransfers { waiting.cancel() }
            WCSession.default.transferUserInfo([Self.key: data])
        }

        private var isUp: Bool { WCSession.isSupported() && WCSession.default.activationState == .activated }

        private func receive(_ values: [String: Any]) {
            if let data = values[Self.key] as? Data { sink.yield(.received(data)) }
        }

        public func session(
            _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
            error: (any Error)?
        ) {
            // The newest word may have arrived while the app was closed.
            receive(session.receivedApplicationContext)
            sink.yield(.changed)
        }

        public func sessionReachabilityDidChange(_ session: WCSession) { sink.yield(.changed) }

        public func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
            sink.yield(.received(messageData))
        }

        public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
            receive(applicationContext)
        }

        public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
            receive(userInfo)
        }

        #if os(iOS)
            /// True when the lifter's Watch has Topset on it.
            public var hasWatchApp: Bool {
                isUp && WCSession.default.isPaired && WCSession.default.isWatchAppInstalled
            }

            public func sessionWatchStateDidChange(_ session: WCSession) { sink.yield(.changed) }

            public func sessionDidBecomeInactive(_ session: WCSession) {}

            /// The lifter switched to another Watch: open the link to it.
            public func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
        #endif
    }
#endif
