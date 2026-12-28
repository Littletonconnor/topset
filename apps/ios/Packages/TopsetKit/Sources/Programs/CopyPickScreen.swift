import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Copy a program: every program you've had, the running one last. Picking
/// one opens the builder filled in with it.
struct CopyPickScreen: View {
    let onPick: (Program) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    ordered.first?.current?.plan.leadLift ?? "back-squat", title: Text("Pick one to start from"),
                    detail: Text("Edit it before it starts.")))
            Section {
                ForEach(ordered) { program in
                    Button {
                        onPick(program)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: program.fullName).font(.topsetHeadline).foregroundStyle(Palette.ink)
                                Text(verbatim: Self.detail(program)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        } icon: {
                            RowIcon("list.bullet.rectangle", prominent: program.status == .active)
                        }
                    }
                    .listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        // A real title, large at the top and in the bar once scrolled, like Settings' own pages.
        .navigationTitle("Copy a program")
    }

    /// Finished ones first, newest first; the running one last.
    private var ordered: [Program] {
        programs.filter { $0.status != .active && !$0.isOnlyAhead } + programs.filter { $0.status == .active }
    }

    /// "Finished · 4 days a week · 8 weeks".
    static func detail(_ program: Program) -> String {
        let plan = program.current?.plan
        let days = plan?.days.count ?? 0
        let state = program.status == .active ? "Running" : "Finished"
        return "\(state) · \(days) day\(days == 1 ? "" : "s") a week · \(plan?.weeks ?? 0) weeks"
    }
}
