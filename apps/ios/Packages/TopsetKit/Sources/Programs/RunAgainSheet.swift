import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Run a finished program again: when it starts, in the native date picker,
/// and the program it replaces. Same days and exercises, from week 1.
struct RunAgainSheet: View {
    let program: Program

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(ProgramQuery.all()) private var programs: [Program]
    @State private var startOn = ProgramCalendar.nextMonday()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    StartDateRow(date: $startOn, note: StartDateRow.note(for: startOn, days: days))
                    if let replaced {
                        LabeledContent {
                            Text("Moves to All programs")
                        } label: {
                            Text(verbatim: "\(replaced.name) stops")
                        }
                    }
                } header: {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: "Run \(program.name) again").font(.topsetTitle2).foregroundStyle(Palette.ink)
                            .textCase(nil)
                        Text("Same days and exercises, from week 1.").font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2).textCase(nil)
                    }
                    .padding(.bottom, Space.s2)
                    .listRowInsets(EdgeInsets())
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(startTitle, detail: nil) {
                    ProgramBook(context: context).start(program, on: startOn)
                    dismiss()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var days: [ProgramDay] { program.current?.plan.days ?? [] }

    private var replaced: Program? {
        programs.first { $0.status == .active && $0.id != program.id }
    }

    private var startTitle: String {
        if Calendar.current.isDateInToday(startOn) { return "Start today" }
        return "Start \(startOn.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))"
    }
}
