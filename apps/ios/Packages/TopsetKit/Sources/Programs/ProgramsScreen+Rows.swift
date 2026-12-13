import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The Programs tab's records: All programs, with how many you've had, above
/// Reports and the change log.
extension ProgramsScreen {
    var records: some View {
        Section {
            if !programs.isEmpty {
                NavigationLink(value: ProgramsPath.library) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("All programs")
                            if let summary = Self.librarySummary(programs) {
                                Text(verbatim: summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    } icon: {
                        RowIcon("list.bullet.rectangle")
                    }
                }
                .badge(programs.count)
                .listRowBackground(Palette.surface1)
            }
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
        }
    }

    /// "Test starts Monday" for one program about to start, or
    /// "1 running · 3 finished" once there are several.
    static func librarySummary(_ programs: [Program], now: Date = .now) -> String? {
        let active = programs.first { $0.status == .active }
        let finished = programs.count - (active == nil ? 0 : 1)
        if let active, let calendar = active.calendar, !calendar.hasStarted(now: now), finished == 0 {
            return "\(active.name) starts \(calendar.firstDay.formatted(.dateTime.weekday(.wide)))"
        }
        guard programs.count > 1 else { return nil }
        guard let active else { return "\(finished) finished" }
        let state = active.calendar?.hasStarted(now: now) == false ? "1 starting" : "1 running"
        return "\(state) · \(finished) finished"
    }
}

/// Nothing running or starting: what a program does for you, and the ways to
/// start one. Logging works the same with no program at all.
struct EmptyProgramCard: View {
    /// "It reads your history and drafts one", naming the connected AI.
    let askDetail: String
    let onStart: (ProgramStart) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Image(glyph: "list.bullet.rectangle")
                .font(.topsetGlyphCard)
                .foregroundStyle(Palette.accentText)
                .accessibilityHidden(true)
            Text("No program running").font(.topsetTitle2).foregroundStyle(Palette.ink)
            Text(
                "Log any workout from Home and it counts in History. A program plans your week and moves your weights up for you."
            )
            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            VStack(spacing: Space.s2) {
                PrimaryButton("Build it yourself", systemImage: "square.and.pencil") { onStart(.build) }
                SecondaryButton("Ask your AI to build one", systemImage: "sparkles") { onStart(.ask) }
                Text(verbatim: askDetail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(.top, Space.s1)
        }
        .padding(.vertical, Space.s3)
    }
}
