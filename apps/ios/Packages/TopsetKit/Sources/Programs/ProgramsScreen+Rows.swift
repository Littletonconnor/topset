import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The Programs tab's rows: ways to start, the records, a waiting draft and
/// a past program.
extension ProgramsScreen {
    /// Reports and the change log: the record of the training and of the
    /// plans, under the plans themselves.
    var records: some View {
        Section {
            NavigationLink(value: ProgramsPath.reports) {
                Label {
                    Text("Reports")
                } icon: {
                    RowIcon("chart.bar.doc.horizontal")
                }
            }
            .listRowBackground(Palette.surface1)
            NavigationLink(value: ProgramsPath.changeLog) {
                Label {
                    Text("Change log")
                } icon: {
                    RowIcon("clock.arrow.circlepath")
                }
            }
            .listRowBackground(Palette.surface1)
        } footer: {
            Text("Every week's numbers, your AI's check-ins, and every version, from you or your AI.")
        }
    }

    func startRow(
        _ title: LocalizedStringKey, detail: String, systemImage: String, start: ProgramStart
    ) -> some View {
        Button {
            newProgram = start
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                RowIcon(systemImage)
            }
        }
        .listRowBackground(Palette.surface1)
    }
}
