import DesignSystem
import Store
import SwiftData
import SwiftUI
import os

/// You › Your data › Export: the spreadsheet or everything, for a range of
/// months, with what the file holds before it's made.
struct ExportScreen: View {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "export")

    @Environment(\.modelContext) private var context
    @AppStorage("export.format") private var format = ExportFormat.spreadsheet
    @AppStorage("export.range") private var range = ExportRange.thisMonth
    @State private var from = ExportRange.monthStart(of: .now)
    @State private var through = Date.now
    @State private var wheel: MonthField?
    @State private var counting: Counting?
    @State private var export: (document: ExportDocument, name: String)?
    @State private var failed = false

    enum MonthField { case from, through }

    /// The last count, for the range it was made for: a failure belongs to
    /// its range too, so it can't outlive it.
    enum Counting {
        case counted(ExportCounter.Summary)
        case failed(DateInterval?)
    }

    /// The last finished count, whatever range it was for: shown dimmed while a new one runs.
    private var counted: ExportCounter.Summary? {
        if case .counted(let summary) = counting { summary } else { nil }
    }

    /// The count for this range couldn't be made, so Export works without it.
    private var countFailed: Bool {
        if case .failed(let range) = counting { range == interval } else { false }
    }

    private var interval: DateInterval? {
        range.interval(from: from, through: through)
    }

    /// The count for the range on screen; nil while a new count runs, so
    /// Export never makes a file the numbers don't describe.
    private var current: ExportCounter.Summary? {
        counted?.range == interval ? counted : nil
    }

    var body: some View {
        let summary = current
        Form {
            SceneSection(
                SceneCard(
                    "farmer-s-carry", title: Text("^[\(counted?.workouts ?? 0) workout](inflect: true)"),
                    detail: Text("Every set and note, in one file you keep.")))
            formatSection
            rangeSection
            Section(label: "In this file") {
                ExportSummaryView(summary: counted, isStale: summary == nil)
            } footer: {
                if failed {
                    Text("That export couldn't be made. Try again.")
                } else if countFailed {
                    Text("Couldn't count the rows. The file still exports.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Export")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(buttonTitle(summary?.workouts ?? 0), systemImage: "square.and.arrow.up") {
                make()
            }
            .disabled(!countFailed && (summary?.workouts ?? 0) == 0)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .task(id: interval) { await count() }
        .fileExporter(
            isPresented: .init(get: { export != nil }, set: { if !$0 { export = nil } }),
            document: export?.document,
            contentType: export?.document.contentType ?? format.contentType,
            defaultFilename: export?.name
        ) { _ in export = nil }
    }

    private var formatSection: some View {
        Section(label: "Format") {
            ForEach(ExportFormat.allCases) { option in
                Button {
                    format = option
                } label: {
                    HStack {
                        SettingsLabel(option.title, detail: option.detail, symbol: option.symbol)
                        Spacer(minLength: Space.s2)
                        if format == option {
                            Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                        }
                    }
                }
                .accessibilityAddTraits(format == option ? .isSelected : [])
            }
        } footer: {
            Text(format.footer)
        }
    }

    private var rangeSection: some View {
        Section(label: "Range") {
            Picker("Workouts from", selection: $range) {
                ForEach(ExportRange.allCases, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)
            if range == .months {
                monthRow("From", field: .from, month: $from, bounds: Date.distantPast...Date.now)
                monthRow("Through", field: .through, month: $through, bounds: from...Date.now)
            }
        }
    }

    /// Counts what the range holds, off the main actor. A spinning wheel
    /// changes the interval many times a second, so custom months wait for
    /// it to settle first.
    private func count() async {
        let interval = interval
        if range == .months, counting != nil {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
        }
        let counter = ExportCounter(modelContainer: context.container)
        let summary = await counter.count(interval)
        guard !Task.isCancelled else { return }
        counting = summary.map { Counting.counted($0) } ?? .failed(interval)
    }

    private func make() {
        let exporter = HistoryExport(context: context, range: interval)
        let workouts = current?.workouts ?? 0
        do {
            let data = format == .spreadsheet ? Data(exporter.csv().utf8) : try exporter.json()
            let name = HistoryExport.fileName(format.fileExtension, range: interval)
            export = (ExportDocument(data: data, contentType: format.contentType), name)
            failed = false
            Diagnostics.note(
                "export made", area: "settings.export",
                ["format": .name(format.rawValue), "range": .name(range.rawValue), "workouts": .int(workouts)])
        } catch {
            Self.log.error("Could not export: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "settings.export")
            failed = true
        }
    }
}

// The month rows and the button title, outside the struct to keep its body short.
extension ExportScreen {
    @ViewBuilder
    private func monthRow(
        _ title: LocalizedStringKey, field: MonthField, month: Binding<Date>, bounds: ClosedRange<Date>
    ) -> some View {
        let open = wheel == field
        Button {
            Motion.animate(.layout) { wheel = open ? nil : field }
        } label: {
            LabeledContent(title) {
                Text(month.wrappedValue, format: .dateTime.month(.wide).year())
                    .foregroundStyle(open ? Palette.accentText : Palette.ink)
                    .padding(.horizontal, Space.s3)
                    .padding(.vertical, 6)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .foregroundStyle(Palette.ink)
        }
        if open {
            MonthWheel(month: month, range: bounds)
                .onChange(of: from) { _, newValue in
                    if through < newValue { through = newValue }
                }
        }
    }

    private func buttonTitle(_ workouts: Int) -> LocalizedStringKey {
        switch workouts {
        case 0: "Export"
        case 1: "Export 1 workout"
        default: "Export \(workouts) workouts"
        }
    }
}
