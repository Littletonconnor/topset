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

    /// Shows Health's sheet, returning once the lifter answers. The run opens
    /// after it; with nothing to ask the run opens on the tap, without this.
    func ask() async {
        await permissions.requestHealth()
        needsAsking = false
    }
}
