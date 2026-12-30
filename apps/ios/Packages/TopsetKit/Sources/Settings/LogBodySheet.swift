import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Log body: the number on the scale typed straight in with the decimal pad
/// already up, the date (now, changed with the native picker), and any other
/// measurement added from a menu. Save writes to the phone and closes in the
/// same frame; Apple Health and the server get it afterwards.
struct LogBodySheet: View {
    /// The measure the big number logs: weight from Body's +, or the one a
    /// measurement's screen shows.
    let primary: MetricKind
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(BodyQuery.entries()) private var rows: [BodyMetric]
    @State private var text = ""
    @State private var date = Date.now
    @State private var extras: [MetricKind] = []
    @State private var extraText: [MetricKind: String] = [:]
    @FocusState private var focus: MetricKind?

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        "bodyweight-squat", title: Text("One day at a time"),
                        detail: Text("The weekly average is what counts."), size: .strip))
                Section { bigNumber }
                    .listRowBackground(Color.clear)
                Section {
                    DatePicker("Date", selection: $date, in: ...Date.now)
                    ForEach(extras, id: \.self) { kind in extraRow(kind) }
                    addMenu
                } footer: {
                    if hasHealthMeasure {
                        Text("Weight, waist and body fat also save to Apple Health once it's connected.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(primary == .bodyweightLb ? "Log body" : "Log \(BodyText.title(primary).lowercased())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(!canSave)
                }
            }
            .onAppear {
                text = prefill
                focus = primary
            }
        }
        .interactiveDismissDisabled(isChanged)
    }

    private var prefill: String { last(primary).map { BodyText.number(primary, $0) } ?? "" }
    private var isChanged: Bool { text != prefill || extraText.values.contains { !$0.isEmpty } }

    /// The big number, prefilled with the last value so typing replaces it.
    private var bigNumber: some View {
        VStack(spacing: Space.s1) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                TextField(BodyText.title(primary), text: $text)
                    .keyboardType(.decimalPad)
                    .autocorrectionDisabled()
                    .numberStyle(.hero)
                    .multilineTextAlignment(.center)
                    .fixedSize()
                    .focused($focus, equals: primary)
                    .accessibilityLabel(Text(BodyText.title(primary)))
                Text(verbatim: BodyText.symbol(primary))
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.ink2)
            }
            Text(verbatim: BodyText.title(primary)).font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.s3)
    }

    private func extraRow(_ kind: MetricKind) -> some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField(
                    BodyText.title(kind),
                    text: Binding(get: { extraText[kind] ?? "" }, set: { extraText[kind] = $0 }),
                    prompt: Text(verbatim: last(kind).map { BodyText.number(kind, $0) } ?? "")
                )
                .keyboardType(.decimalPad)
                .autocorrectionDisabled()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focus, equals: kind)
                Text(verbatim: BodyText.symbol(kind)).foregroundStyle(Palette.ink2)
            }
        } label: {
            Text(verbatim: BodyText.title(kind))
        }
    }

    /// Every measure not on the sheet yet, in the Body screen's order.
    private var addMenu: some View {
        Menu {
            ForEach(MetricKind.body.filter { $0 != primary && !extras.contains($0) }, id: \.self) { kind in
                Button(BodyText.title(kind)) {
                    extras.append(kind)
                    focus = kind
                }
            }
        } label: {
            Label("Add a measurement", systemImage: "plus")
                .foregroundStyle(.tint)
        }
    }

    private var hasHealthMeasure: Bool {
        ([primary] + extras).contains { BodyLog.healthKinds.contains($0) }
    }

    private var canSave: Bool {
        BodyText.typed(primary, text) != nil
            || extras.contains { BodyText.typed($0, extraText[$0] ?? "") != nil }
    }

    /// The latest value of a measure, for the prefill and the hint.
    private func last(_ kind: MetricKind) -> Double? {
        BodyQuery.days(kind, in: rows).first?.value
    }

    private func save() {
        let log = BodyLog(context: context)
        if let value = BodyText.typed(primary, text) { log.record(primary, value: value, at: date) }
        for kind in extras {
            if let value = BodyText.typed(kind, extraText[kind] ?? "") { log.record(kind, value: value, at: date) }
        }
        dismiss()
        Task { await permissions.saveBodyToHealth() }
    }
}
