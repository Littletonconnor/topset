import Foundation
import Store

#if canImport(Darwin) && arch(arm64)
    import Darwin
#endif

/// Reads where the main thread is from another thread, which stops it for a few microseconds.
///
/// One thread at a time may read. Everywhere but on an arm64 Apple device or simulator there is nothing to read.
nonisolated struct MainStack: Sendable {
    /// Deeper than any screen has gone. The outermost calls are lost past it.
    static var deepest: Int { 512 }

    #if canImport(Darwin) && arch(arm64)
        private let main: thread_t
        private let stack: Range<UInt>
        // Nothing may ask for memory while the main thread is stopped, as it may hold that lock, so this is made once. For the
        // same reason the constants are worked out where they are used, never on first use.
        /// Where the calls are written, and the thread's registers: addresses of memory never given back.
        private let framesAt: UInt
        private let stateAt: UInt
        #if targetEnvironment(simulator)
            private static var address: UInt { 0x7FFF_FFFF_FFFF }
        #else
            /// iOS signs the addresses its own calls go back to, in the bits above this.
            private static var address: UInt { 0xF_FFFF_FFFF }
        #endif

        /// Made on the main thread, once for the app: it is never let go.
        @MainActor
        init() {
            main = mach_thread_self()
            let high = UInt(bitPattern: pthread_get_stackaddr_np(pthread_self()))
            stack = (high - UInt(pthread_get_stacksize_np(pthread_self())))..<high
            let frames = UnsafeMutablePointer<UInt>.allocate(capacity: Self.deepest)
            frames.initialize(repeating: 0, count: Self.deepest)
            framesAt = UInt(bitPattern: frames)
            let state = UnsafeMutablePointer<arm_thread_state64_t>.allocate(capacity: 1)
            state.initialize(to: arm_thread_state64_t())
            stateAt = UInt(bitPattern: state)
        }

        /// The calls the main thread is in, outermost first, by where each goes on.
        func read() -> [UInt] {
            guard let frames = UnsafeMutablePointer<UInt>(bitPattern: framesAt),
                let state = UnsafeMutablePointer<arm_thread_state64_t>(bitPattern: stateAt)
            else { return [] }
            return UnsafeBufferPointer(start: frames, count: look(frames, state)).reversed()
        }

        private func look(
            _ frames: UnsafeMutablePointer<UInt>, _ state: UnsafeMutablePointer<arm_thread_state64_t>
        ) -> Int {
            var size = mach_msg_type_number_t(
                MemoryLayout<arm_thread_state64_t>.size / MemoryLayout<natural_t>.size)
            let words = UnsafeMutableRawPointer(state).assumingMemoryBound(to: natural_t.self)
            guard thread_suspend(main) == KERN_SUCCESS else { return 0 }
            var depth = 0
            if thread_get_state(main, ARM_THREAD_STATE64, words, &size) == KERN_SUCCESS {
                frames[0] = UInt(state.pointee.__pc) & Self.address
                depth = 1
                var frame = UInt(state.pointee.__fp) & Self.address
                // Each frame starts with the address of the one outside it, then where that one goes on.
                while depth < Self.deepest, frame.isMultiple(of: 8), frame >= stack.lowerBound,
                    frame + 16 <= stack.upperBound,
                    let place = UnsafePointer<UInt>(bitPattern: frame)
                {
                    // The thread's very first call goes back to nowhere.
                    let back = place[1] & Self.address
                    guard back != 0 else { break }
                    let outer = place[0] & Self.address
                    frames[depth] = back
                    depth += 1
                    guard outer > frame else { break }
                    frame = outer
                }
            }
            thread_resume(main)
            return depth
        }

        /// The code an address is in: the file it was loaded from, where that starts, and the nearest name in it.
        static func place(of address: UInt) -> Place? {
            var info = Dl_info()
            guard dladdr(UnsafeRawPointer(bitPattern: address), &info) != 0, let start = info.dli_fbase else {
                return nil
            }
            return Place(
                file: info.dli_fname.map { String(cString: $0) } ?? "", start: UInt(bitPattern: start),
                name: info.dli_sname.map { String(cString: $0) })
        }
    #else
        @MainActor
        init() {}
        func read() -> [UInt] { [] }
        static func place(of address: UInt) -> Place? { nil }
    #endif

    struct Place {
        let file: String
        let start: UInt
        let name: String?
    }
}
