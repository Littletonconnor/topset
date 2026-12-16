import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One measure over time, weight included: the latest, its trend, and every
/// entry with where it came from. Swipe an entry the lifter typed to delete
/// it at once, with Undo; touch and hold asks first. Apple Health's readings
/// are changed in the Health app.
struct MeasurementScreen: View {
    let kind: MetricKind
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Query(BodyQuery.entries()) private var rows: [BodyMetric]
    @State private var logging = false
    @State private var deleting: BodyQuery.Day?
    @State private var toast: ToastMessage?

    var body: some View {
        let days = BodyQuery.days(kind, in: rows)
        Form {
            if let trend = BodyQuery.trend(days) {
                Section {
                    BodyHero(
                        kind: kind, trend: trend, loggedToday: days.first?.localDate == LocalDate.string(for: .now))
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if days.count > 1 {
                Section { BodyChart(kind: kind, days: days).padding(.vertical, Space.s2) }
            }
            Section(label: "Entries") {
                ForEach(days, id: \.externalID) { day in entry(day) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(BodyText.title(kind))
        .navigationBarTitleDisplayMode(.inline)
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
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: day.measuredAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                    .foregroundStyle(Palette.ink)
                Text(verbatim: day.isManual ? "Topset" : "Apple Health")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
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
