import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Every lift you've logged, A to Z, cardio too, under a search field with the keyboard up. The button at the top of
/// History opens it. The field is on a page of its own because one kept at the bottom of History shows through the
/// tab bar in front of it.
struct LiftSearchScreen: View {
    /// Opened from History's search button.
    struct Route: Hashable {}

    @Environment(\.modelContext) private var context
    @Query(sort: \ExerciseStats.name) private var stats: [ExerciseStats]
    @State private var search = ""
    @State private var isSearching = false
    /// Worked out only when the search or the lifts change, never on each redraw.
    @State private var found: [ExerciseStats] = []
    @State private var standings: [String: LiftListRow.Standing]?

    var body: some View {
        ScrollView {
            Group {
                if found.isEmpty, !search.isEmpty {
                    SceneCard(
                        "front-rack-carry", title: Text("Try a shorter name"),
                        detail: Text("Nothing you've logged matches “\(search)”."))
                } else if !found.isEmpty {
                    LiftRows(lifts: found, standings: standings)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s4)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Palette.bg)
        .navigationTitle("Your lifts")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $search, isPresented: $isSearching, placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search your lifts"
        )
        .onChange(of: Asked(search: search, ids: stats.map(\.exerciseID)), initial: true) {
            found = LiftsList.matches(stats, search: search)
        }
        .task {
            let trends = await LiftTrendQuery.load(since: LiftsList.since(.now), from: context.container)
            standings = await LiftListRow.Standing.all(trends, now: .now)
        }
        .onAppear {
            // Coming back from a lift keeps what was typed, with the keyboard down.
            if search.isEmpty { isSearching = true }
        }
    }

    /// What the list depends on.
    private struct Asked: Equatable {
        let search: String
        let ids: [String]
    }
}
