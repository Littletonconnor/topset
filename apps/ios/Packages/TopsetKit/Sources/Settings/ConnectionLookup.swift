import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Opens one AI connection by id, as You › AI connections and Apple Health's
/// rows push it. One disconnected meanwhile says how to connect it again.
struct ConnectionLookup: View {
    let onChangeLog: () -> Void

    @Query private var matches: [AIConnection]

    init(id: String, onChangeLog: @escaping () -> Void) {
        self.onChangeLog = onChangeLog
        _matches = Query(filter: #Predicate<AIConnection> { $0.id == id && $0.revokedAt == nil })
    }

    var body: some View {
        if let connection = matches.first {
            ConnectionScreen(connection: connection, onChangeLog: onChangeLog)
        } else {
            EmptyPage(
                "front-rack-carry", title: Text("This AI is disconnected"),
                detail: Text("Connect it again under AI connections."))
        }
    }
}
