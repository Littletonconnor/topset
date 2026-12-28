import APIClient
import Contracts
import Foundation
import SwiftData

/// What a link shows going up: its picture, or a workout's words and picture together.
extension SyncEngine {
    func sendLink(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        let code = entry.recordID
        guard let upload = linkUpload(code), !upload.body.isEmpty else { return }
        let body = upload.body
        do {
            if entry.kind == .putWorkoutLink {
                guard
                    let link = Diagnostics.attempt({ try JSONDecoder().decode(WorkoutLinkSpecRecord.self, from: body) })
                else { return }
                try await api.putWorkoutLink(link, code: code)
            } else {
                try await api.putLinkPicture(body, code: code)
            }
        } catch APIError.rejected(status: 404, _) where entry.kind == .putLinkPicture {
            // The link was replaced or stopped since, so nobody will see its picture.
            Diagnostics.note("link picture refused", area: "links")
        }
        finish(code, sent: body)
    }

    /// Lets go of what was sent, unless a newer picture took its place while it was out.
    private func finish(_ code: String, sent body: Data) {
        let fresh = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<LinkUpload>(predicate: #Predicate { $0.code == code })
        guard let upload = Diagnostics.attempt({ try fresh.fetch(descriptor) })?.first, upload.body == body else {
            return
        }
        if upload.name.isEmpty { fresh.delete(upload) } else { upload.body = Data() }
        Diagnostics.attempt { try fresh.save() }
    }

    private func linkUpload(_ code: String) -> LinkUpload? {
        let descriptor = FetchDescriptor<LinkUpload>(predicate: #Predicate { $0.code == code })
        return Diagnostics.attempt { try ModelContext(modelContainer).fetch(descriptor) }?.first
    }
}
