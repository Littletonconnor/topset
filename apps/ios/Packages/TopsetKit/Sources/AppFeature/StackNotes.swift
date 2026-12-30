#if DEBUG && targetEnvironment(simulator) && arch(arm64)
    import Darwin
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
        private static let deepest = 400
        private static let begun = Atomic<Bool>(false)

        /// Called on the main thread.
        static func start() {
            guard let path = ProcessInfo.processInfo.environment["TOPSET_STACKS"],
                !begun.exchange(true, ordering: .relaxed)
            else { return }
            let main = mach_thread_self()
            let high = UInt(bitPattern: pthread_get_stackaddr_np(pthread_self()))
            let low = high - UInt(pthread_get_stacksize_np(pthread_self()))
            let folder = URL(filePath: path)
            let thread = Thread { run(main, stack: low..<high, in: folder) }
            thread.qualityOfService = .userInteractive
            thread.start()
        }

        private static func run(_ main: thread_t, stack: Range<UInt>, in folder: URL) {
            // Made once: nothing may ask for memory while the main thread is stopped, as it may hold that lock.
            let frames = UnsafeMutablePointer<UInt>.allocate(capacity: deepest)
            let state = UnsafeMutablePointer<arm_thread_state64_t>.allocate(capacity: 1)
            frames.initialize(repeating: 0, count: deepest)
            state.initialize(to: arm_thread_state64_t())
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
                let depth = read(main, stack: stack, frames: frames, state: state)
                counts[Array(UnsafeBufferPointer(start: frames, count: depth)), default: 0] += 1
            }
        }

        /// Where the main thread is, innermost first.
        private static func read(
            _ main: thread_t, stack: Range<UInt>, frames: UnsafeMutablePointer<UInt>,
            state: UnsafeMutablePointer<arm_thread_state64_t>
        ) -> Int {
            var size = mach_msg_type_number_t(
                MemoryLayout<arm_thread_state64_t>.size / MemoryLayout<natural_t>.size)
            let words = UnsafeMutableRawPointer(state).assumingMemoryBound(to: natural_t.self)
            guard thread_suspend(main) == KERN_SUCCESS else { return 0 }
            var depth = 0
            if thread_get_state(main, ARM_THREAD_STATE64, words, &size) == KERN_SUCCESS {
                frames[0] = UInt(state.pointee.__pc)
                depth = 1
                var frame = UInt(state.pointee.__fp)
                // Each frame starts with the address of the one outside it, then where that one goes on.
                while depth < deepest, frame.isMultiple(of: 8), frame >= stack.lowerBound,
                    frame + 16 <= stack.upperBound,
                    let place = UnsafePointer<UInt>(bitPattern: frame)
                {
                    // The thread's very first call goes back to nowhere.
                    guard place[1] != 0 else { break }
                    let outer = place[0] & 0x0FFF_FFFF_FFFF_FFFF
                    frames[depth] = place[1]
                    depth += 1
                    guard outer > frame else { break }
                    frame = outer
                }
            }
            thread_resume(main)
            return depth
        }

        private static func write(_ counts: [[UInt]: Int], to file: URL) {
            var names: [UInt: String] = [:]
            var lines: [String] = []
            for (stack, count) in counts {
                let calls = stack.enumerated().reversed().map { index, address in
                    // A return address is just past its call.
                    let place = index == 0 ? address : address &- 4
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
            var info = Dl_info()
            guard dladdr(UnsafeRawPointer(bitPattern: address), &info) != 0 else { return "?" }
            let image = info.dli_fname.map { URL(filePath: String(cString: $0)).lastPathComponent } ?? "?"
            return "\(image)`\(info.dli_sname.map { String(cString: $0) } ?? "?")"
        }
    }
#endif
