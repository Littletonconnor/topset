import Store

/// Whether Health's sheet comes before a run or walk. Runs and heart rate
/// joined Health's read list after many lifters had allowed Health, so iOS
/// never asked them, and a walk read no heart rate from the Watch. The answer
/// is read while the start sheet is open, so Start opens the run on the tap
/// for a lifter Health has nothing to ask.
@MainActor
final class RunHealthGate {
    private let permissions: SystemPermissions
    private(set) var needsAsking = false

    init(permissions: SystemPermissions) {
        self.permissions = permissions
    }

    /// Reads whether iOS would still show Health's sheet.
    func check() async {
        needsAsking = await permissions.healthNeedsAsking()
    }

    /// Opens the run at once, or after Health's sheet when it still has to ask.
    func start(_ open: @escaping @MainActor () -> Void) {
        guard needsAsking else {
            open()
            return
        }
        Task {
            await permissions.requestHealth()
            needsAsking = false
            open()
        }
    }
}
