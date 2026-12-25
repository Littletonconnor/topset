import Activities
import Foundation
import Store

/// Workouts handed over by another app: in with nothing to answer, then shown in History with Undo.
extension AppTabs {
    /// The export the share extension saved while Topset was closed, brought
    /// in once Topset is in front and nothing else is open. The file stays in
    /// the App Group while a sheet or the workout is up, and is moved off the
    /// main thread.
    func bringInShared() async {
        guard sheet == nil, workout == nil else { return }
        let taken = await Task.detached(priority: .userInitiated) { () -> Result<URL?, any Error> in
            Result { try SharedImport.take() }
        }.value
        switch taken {
        case .success(let url?):
            Diagnostics.note("shared export opened", area: "import")
            await bringIn(url)
        case .success(nil): break
        case .failure(let error):
            Diagnostics.report(error, area: "import")
        }
    }

    /// An export that arrived while something was open waits for it to close.
    func bringInPending() {
        guard sheet == nil, workout == nil, let url = pendingImport else { return }
        pendingImport = nil
        Task { await bringIn(url) }
    }

    func bringIn(_ url: URL) async {
        guard sheet == nil, workout == nil else {
            pendingImport = url
            return
        }
        let arrival = await HistoryImporter(context: context).bringIn(from: url)
        if case .added(let landed) = arrival {
            show(landed)
        } else if sheet == nil, workout == nil {
            sheet = .importStopped(arrival)
        } else {
            // Something opened meanwhile: what to do about the file waits for it to close.
            pendingImport = url
        }
    }

    /// Opens History on the workouts, unless the lifter has started
    /// something else; their Undo then waits there for the next visit.
    func show(_ landed: HistoryImporter.Added) {
        added = landed
        if sheet == .importHistory { sheet = nil }
        if sheet == nil, workout == nil { selection = .history }
    }
}
