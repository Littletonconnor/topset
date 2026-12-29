import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One measure over time, weight included: the latest on its tape or scale, its trend, and every
/// entry under its month, with Apple Health's named. Swipe an entry the lifter typed to delete
/// it at once, with Undo; touch and hold asks first. Apple Health's readings
/// are changed in the Health app.
struct MeasurementScreen: View {
    let kind: MetricKind
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Query(BodyQuery.entries()) private var rows: [BodyMetric]
    @State private var logging = false
    @State private var deleting: BodyQuery.Day?
    @State private var toast: ToastMessage?

    var body: some View {
        let days = BodyQuery.days(kind, in: rows)
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: BodyText.title(kind), light: light, spacing: Space.s5) { place in
            if let trend = BodyQuery.trend(days) {
                BodyHeader(sky: .measurement(kind, trend: trend, days: days), place: place, light: light)
            } else {
                // The last entry was just deleted.
                SkyHeader(.land, place: place, light: light) {
                    SkyWords(eyebrow: BodyText.title(kind), title: String(localized: "Nothing logged"))
                } ground: {
                }
            }
        } rest: {
            if days.count > 1 { BodyChart(kind: kind, days: days).padding(Space.s4).cardSurface() }
            LazyVStack(alignment: .leading, spacing: Space.s5) {
                ForEach(Self.months(days), id: \.title) { month in
                    TitledSection("\(month.title)") {
                        PageRows {
                            ForEach(month.days, id: \.externalID) { day in entry(day) }
                        }
                    }
                }
            }
        }
        .swipeContainer()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Log \(BodyText.title(kind).lowercased())", systemImage: "plus") { logging = true }
            }
        }
        .toast($toast)
        .sheet(isPresented: $logging) { LogBodySheet(primary: kind, permissions: permissions) }
    }

    private func entry(_ day: BodyQuery.Day) -> some View {
        LabeledContent {
            Text(verbatim: BodyText.text(kind, day.value))
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: day.measuredAt.formatted(.dateTime.weekday(.wide).day()))
                    .foregroundStyle(Palette.ink)
                // Only a reading from elsewhere says where it came from; the
                // lifter's own entries are the plain case.
                if !day.isManual {
                    Text(verbatim: "Apple Health")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
        .swipeActions(edge: .trailing) {
            if day.isManual {
                Button("Delete", systemImage: "trash", role: .destructive) { deleteWithUndo(day) }
            }
        }
        .contextMenu {
            if day.isManual {
                Button("Delete", systemImage: "trash", role: .destructive) { deleting = day }
            }
        }
        // On the row that was pressed, so iOS draws the dialog from it.
        .confirmationDialog(
            "Delete this entry?",
            isPresented: Binding(
                get: { deleting?.externalID == day.externalID }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete \(BodyText.text(kind, day.value))", role: .destructive) { delete(day) }
        } message: {
            if BodyLog.healthKinds.contains(kind) { Text("It's removed from Apple Health too.") }
        }
    }

    /// Entries under their month, newest first: "December", or "February 2025"
    /// once it's another year. Months are told apart by the entry's local
    /// date ("2026-12"), so the pass does no calendar math, and a title is
    /// formatted once per month.
    static func months(_ days: [BodyQuery.Day], now: Date = .now) -> [(title: String, days: [BodyQuery.Day])] {
        let thisYear = String(LocalDate.string(for: now).prefix(4))
        var months: [(title: String, days: [BodyQuery.Day])] = []
        var current: Substring?
        for day in days {
            let month = day.localDate.prefix(7)
            if month == current, !months.isEmpty {
                months[months.count - 1].days.append(day)
                continue
            }
            current = month
            let title = day.measuredAt.formatted(
                month.hasPrefix(thisYear) ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
            months.append((title, [day]))
        }
        return months
    }

    private func delete(_ day: BodyQuery.Day) {
        guard let row = BodyQuery.row(day.externalID, in: context) else { return }
        BodyLog(context: context).delete(row)
        Task { await permissions.saveBodyToHealth() }
    }

    /// A swipe deletes with no question, like Mail; the toast's Undo puts the
    /// entry back, in Apple Health too.
    private func deleteWithUndo(_ day: BodyQuery.Day) {
        guard let row = BodyQuery.row(day.externalID, in: context) else { return }
        BodyLog(context: context).delete(row)
        Task { await permissions.saveBodyToHealth() }
        toast = .undo(String(localized: "\(BodyText.text(kind, day.value)) deleted")) { [context, permissions] in
            BodyLog(context: context).restore(row)
            Task { await permissions.saveBodyToHealth() }
        }
    }
}
