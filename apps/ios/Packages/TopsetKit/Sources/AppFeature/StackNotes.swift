#if DEBUG && targetEnvironment(simulator) && arch(arm64)
    import Foundation
    import Store
    import Synchronization

    /// Notes what the main thread is doing, a thousand times a second, for `scripts/xcode.sh openings`. The Mac's own
    /// `sample` stops the whole app at each look, so on a busy Mac it measured itself. This stops one thread for a few
    /// microseconds.
    ///
    /// It runs only when `TOPSET_STACKS` names a folder. A file `begin` there holds a name and starts the notes; a file
    /// `end` writes them to "<name>.stacks" and takes both away. Each line is a count and the calls, outermost first.
    nonisolated enum StackNotes {
        private static let begun = Atomic<Bool>(false)

        @MainActor
        static func start() {
            guard let path = ProcessInfo.processInfo.environment["TOPSET_STACKS"],
                !begun.exchange(true, ordering: .relaxed)
            else { return }
            let main = MainStack()
            let folder = URL(filePath: path)
            let thread = Thread { run(main, in: folder) }
            thread.qualityOfService = .userInteractive
            thread.start()
        }

        private static func run(_ main: MainStack, in folder: URL) {
            let begin = folder.appending(path: "begin")
            let end = folder.appending(path: "end")
            var name = try? String(contentsOf: begin, encoding: .utf8)
            var counts: [[UInt]: Int] = [:]
            var looks = 0
            while true {
                looks += 1
                if looks.isMultiple(of: 100) {
                    if name == nil {
                        name = try? String(contentsOf: begin, encoding: .utf8)
                    } else if FileManager.default.fileExists(atPath: end.path), let done = name {
                        write(counts, to: folder.appending(path: "\(done).stacks"))
                        counts = [:]
                        name = nil
                        try? FileManager.default.removeItem(at: begin)
                        try? FileManager.default.removeItem(at: end)
                    }
                }
                usleep(1000)
                guard name != nil else { continue }
                counts[main.read(), default: 0] += 1
            }
        }

        private static func write(_ counts: [[UInt]: Int], to file: URL) {
            var names: [UInt: String] = [:]
            var lines: [String] = []
            for (stack, count) in counts {
                let calls = stack.enumerated().map { index, address in
                    // A return address is just past its call.
                    let place = index == stack.count - 1 ? address : address &- 4
                    if let known = names[place] { return known }
                    let found = self.name(of: place)
                    names[place] = found
                    return found
                }
                lines.append("\(count) \(calls.joined(separator: ";"))")
            }
            try? Data(lines.joined(separator: "\n").utf8).write(to: file)
        }

        private static func name(of address: UInt) -> String {
            guard let place = MainStack.place(of: address) else { return "?" }
            return "\(URL(filePath: place.file).lastPathComponent)`\(place.name ?? "?")"
        }
    }
#endif
