import Contracts
import DesignSystem
import SwiftUI

/// A member's runs this month: the day, distance and mile time of each.
/// Never heart rate, splits or where they ran.
struct ClubMemberSheet: View {
    let member: ClubMemberRecord
    let month: String
    let today: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let runs = member.runs, !runs.isEmpty {
                        ForEach(runs.reversed()) { run in
                            SideBySide {
                                Text(verbatim: ClubText.day(run.localDate, today: today).capitalizedFirst)
                                    .font(.topsetBody).foregroundStyle(Palette.ink)
                            } trailing: {
                                Text(verbatim: ClubText.run(run)).font(.topsetBody).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    } else {
                        Text("No runs this month yet.").font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                } footer: {
                    Text(verbatim: ClubText.member(member, today: today))
                }
            }
            .navigationTitle(member.me ? String(localized: "Your \(ClubText.monthName(month))") : member.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

extension String {
    /// "today" → "Today", for a list row.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
