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
            Section {
                ForEach(ordered) { program in
                    Button {
                        onPick(program)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: program.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                                Text(verbatim: Self.detail(program)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        } icon: {
                            RowIcon("list.bullet.rectangle", prominent: program.status == .active)
                        }
                    }
                    .listRowBackground(Palette.surface1)
                }
            } header: {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Copy a program").font(.topsetLargeTitle).foregroundStyle(Palette.ink).textCase(nil)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick one to start from. You change it before anything starts.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2).textCase(nil)
                }
                .padding(.bottom, Space.s3)
                .listRowInsets(EdgeInsets())
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Finished ones first, newest first; the running one last.
    private var ordered: [Program] {
        programs.filter { $0.status != .active } + programs.filter { $0.status == .active }
    }

    /// "Finished · 4 days a week · 8 weeks".
    static func detail(_ program: Program) -> String {
        let plan = program.current?.plan
        let days = plan?.days.count ?? 0
        let state = program.status == .active ? "Running" : "Finished"
        return "\(state) · \(days) day\(days == 1 ? "" : "s") a week · \(plan?.weeks ?? 0) weeks"
    }
}
