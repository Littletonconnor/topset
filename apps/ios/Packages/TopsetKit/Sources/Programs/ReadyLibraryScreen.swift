import DesignSystem
import Store
import SwiftUI
import Training

/// Every ready-made program on shelves by what the lifter wants or has, each one drawn. A tap fits it
/// to the lifter. Programs their equipment can't do are left out.
struct ReadyLibraryScreen: View {
    let input: ReadyProgram.Input
    /// The program shown before this page opened, outlined.
    let shownID: String?
    let onPick: (ReadyPrograms.Program) -> Void

    @State private var shelves: [ReadyShelf] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        List {
            ForEach(shelves) { shelf in
                TitledListSection(shelf.shelf.title) {
                    row(shelf.programs)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Ready-made programs")
        .navigationBarTitleDisplayMode(.inline)
        .task { if shelves.isEmpty { shelves = await ReadyShelf.find(for: input) } }
    }

    private func row(_ programs: [ReadyPrograms.Program]) -> some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s3) {
                ForEach(programs) { program in
                    SceneTile(
                        program.name, detail: Self.detail(program), exerciseID: program.picture,
                        isLast: program.id == shownID
                    ) { onPick(program) }
                    .frame(width: typeSize.isAccessibilitySize ? 280 : 168)
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    /// "2 to 5 days a week", "4 days a week", or "Saturday and Sunday" for a program with its own days.
    static func detail(_ program: ReadyPrograms.Program) -> String {
        if program.weekdays != nil { return String(localized: "Saturday and Sunday") }
        let days = program.versions.map(\.days.count)
        guard let low = days.min(), let high = days.max(), low < high else {
            return String(localized: "\(days.first ?? 0) days a week")
        }
        return String(localized: "\(low) to \(high) days a week")
    }
}

extension ReadyPrograms.Shelf {
    var title: LocalizedStringKey {
        switch self {
        case .allOver: "Muscle all over"
        case .stronger: "Get stronger"
        case .oneArea: "One area first"
        case .sport: "For your sport"
        case .short: "Short on time"
        case .atHome: "At home"
        }
    }
}
