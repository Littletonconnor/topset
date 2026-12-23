import Observation

/// Runs one of iOS's permission prompts from a primer's Continue. A second
/// tap while the prompt is up does nothing; once it is answered the button
/// works again, because the lifter can come Back to the primer and the page
/// keeps its state under the ones pushed over it.
@MainActor
@Observable
final class PromptGate {
    private(set) var isAsking = false

    /// Runs `prompt`, unless one is already up.
    func run(_ prompt: () async -> Void) async {
        guard !isAsking else { return }
        isAsking = true
        defer { isAsking = false }
        await prompt()
    }
}
