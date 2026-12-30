import Foundation
import QuartzCore
import UIKit
import os

/// What the performance tests read from a debug build: milliseconds from
/// process start to each critical moment, every frame that came late, and
/// every long turn of the main thread (`MainThreadWatch`). It runs
/// only when a UI test names a file in the `TOPSET_PERF_FILE` environment
/// variable; release builds and normal launches never start it. Each moment
/// is also a signpost, so Instruments shows the same marks.
enum PerfProbe {
    private static let signposter = OSSignposter(subsystem: "app.topset.Topset", category: "perf")

    #if DEBUG
        private static var file: URL?
        private static var marks: [String: Double] = [:]
        private static let frames = FrameWatch()
        /// Turns of 2 ms or more, stamped with the wall clock so a test can pick its own.
        private static var busy: [[Double]] = []
        private static let mainThread = MainThreadWatch { milliseconds in
            guard milliseconds >= 2 else { return }
            busy.append([Date().timeIntervalSince1970, milliseconds])
            if busy.count > 2000 { busy.removeFirst(busy.count - 2000) }
        }
    #endif

    /// Starts watching frames when a test asked for it.
    static func start() {
        #if DEBUG && targetEnvironment(simulator) && arch(arm64)
            StackNotes.start()
        #endif
        #if DEBUG
            guard let path = ProcessInfo.processInfo.environment["TOPSET_PERF_FILE"] else { return }
            file = URL(filePath: path)
            mainThread.start()
            frames.start { write() }
        #endif
    }

    /// Records the first time `name` happens in this launch.
    static func mark(_ name: StaticString) {
        signposter.emitEvent(name)
        #if DEBUG
            let key = "\(name)"
            guard file != nil, marks[key] == nil else { return }
            marks[key] = ProcessClock.millisecondsSinceStart()
            write()
        #endif
    }

    #if DEBUG
        private static var written = 0
        private nonisolated static let writer = ReportWriter()

        /// Copies what was measured and writes it away from the main thread,
        /// so the probe adds no hitches to the frames it counts. Writes are
        /// numbered, so an older copy that finishes late never replaces a newer one.
        private static func write() {
            guard let file else { return }
            written += 1
            let number = written
            let marks = marks
            let late = frames.late
            let frame = frames.frameMilliseconds
            let busy = busy
            Task.detached(priority: .utility) {
                let report: [String: Any] = [
                    "marks": marks, "late_frames": late, "frame_ms": frame, "main_thread_busy": busy,
                ]
                guard let data = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) else {
                    return
                }
                await writer.write(data, number: number, to: file)
            }
        }
    #endif
}

#if DEBUG
    /// Writes the probe's file one copy at a time, keeping only the newest.
    private actor ReportWriter {
        private var newest = 0

        func write(_ data: Data, number: Int, to file: URL) {
            guard number > newest else { return }
            newest = number
            try? data.write(to: file, options: .atomic)
        }
    }

    /// Notes every frame that arrived after its target time, the way Apple's
    /// hitch metric counts them: when (wall clock, so a test can pick the
    /// frames inside its own window), how late, and how long the frame took.
    private final class FrameWatch: NSObject {
        private(set) var late: [[Double]] = []
        private(set) var frameMilliseconds = 0.0
        private var lastTarget: CFTimeInterval?
        private var lastTimestamp: CFTimeInterval?
        private var lastWrite: CFTimeInterval = 0
        private var onTick: () -> Void = {}
        private var link: CADisplayLink?

        func start(onTick: @escaping () -> Void) {
            self.onTick = onTick
            let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
            link.add(to: .main, forMode: .common)
            self.link = link
        }

        @objc private func tick(_ link: CADisplayLink) {
            if let lastTarget, let lastTimestamp, link.timestamp - lastTarget > 0.0005 {
                let hitch = (link.timestamp - lastTarget) * 1000
                let duration = (link.timestamp - lastTimestamp) * 1000
                late.append([Date().timeIntervalSince1970, hitch, duration])
                if late.count > 2000 { late.removeFirst(late.count - 2000) }
            }
            frameMilliseconds = (link.targetTimestamp - link.timestamp) * 1000
            lastTarget = link.targetTimestamp
            lastTimestamp = link.timestamp
            // The tests read the file a beat after acting, so twice a second is enough.
            if link.timestamp - lastWrite > 0.5 {
                lastWrite = link.timestamp
                onTick()
            }
        }
    }

    /// Time since the kernel started this process, so launch marks include
    /// everything before `main`, as Apple's launch metric does.
    private enum ProcessClock {
        static func millisecondsSinceStart() -> Double {
            var info = kinfo_proc()
            var size = MemoryLayout<kinfo_proc>.stride
            var name: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
            guard sysctl(&name, 4, &info, &size, nil, 0) == 0 else { return -1 }
            let started = info.kp_proc.p_starttime
            let start = Double(started.tv_sec) * 1000 + Double(started.tv_usec) / 1000
            return Date().timeIntervalSince1970 * 1000 - start
        }
    }
#endif
