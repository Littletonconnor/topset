import DesignSystem
import SwiftUI
import Training

/// What is behind a Wilks score: its card, how it compares with lifters who
/// compete, what each lift adds, the total, the body weight it is scaled by
/// and the scale. Before there is a score, what it needs.
struct WilksSheet: View {
    let card: WilksCard
    let reading: Result<WilksReading, WilksReading.Missing>
    /// The age reached this year; nil without a birth year.
    let age: Int?
    /// This calendar year, for the birth years on offer.
    let year: Int
    let onScale: (Wilks.Scale) -> Void
    let onBirthYear: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    card
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } footer: {
                    if (try? reading.get()) == nil { Text(Self.about) }
                }
                if let wilks = try? reading.get() { sections(wilks) }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Wilks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private func sections(_ wilks: WilksReading) -> some View {
        WilksCompare(score: wilks.score, scale: wilks.scale, age: age, year: year) { onBirthYear($0) }
        Section {
            ForEach(wilks.parts.sorted { $0.points > $1.points }) { part in
                LabeledContent(part.name) {
                    Text("\(WilksWidget.whole(part.points)) points").monospacedDigit()
                }
            }
            LabeledContent("Total") {
                Text(verbatim: loadLabel(wilks.totalLb, whole: true)).monospacedDigit().foregroundStyle(Palette.ink)
            }
            .font(.topsetHeadline)
        } header: {
            SectionLabel("What each lift adds")
        }
        Section {
            LabeledContent("Body weight") {
                Text(verbatim: loadLabel(wilks.bodyweightLb)).monospacedDigit()
            }
            Picker("Scale", selection: Binding(get: { wilks.scale }, set: { onScale($0) })) {
                Text("Men’s").tag(Wilks.Scale.men)
                Text("Women’s").tag(Wilks.Scale.women)
            }
            .tint(Palette.ink2)
        } footer: {
            Text(Self.about)
        }
    }

    static var about: LocalizedStringKey {
        "Wilks scales your squat, bench press and deadlift total by body weight, so lifters of any size line up. Only the plain barbell lifts count, each at its latest est. max, with your 7-day average body weight."
    }
}
