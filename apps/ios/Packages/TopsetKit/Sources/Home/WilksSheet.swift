import Charts
import DesignSystem
import SwiftUI
import Training

/// The lifts behind a Wilks score: the score and its line, how it compares
/// with lifters who compete, each lift's estimated max and points, the total, the body weight it is scaled by and
/// the scale. Before there is a score, what it needs.
struct WilksSheet: View {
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
                switch reading {
                case .success(let wilks): sections(wilks)
                case .failure(let missing): needs(missing)
                }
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
        SceneSection(
            SceneCard(
                "deadlift", title: Text(verbatim: WilksWidget.whole(wilks.score)).monospacedDigit(),
                detail: Text("Squat, bench and deadlift for your body weight")))
        if WilksWidget.verdict(wilks) != nil || wilks.series.count > 1 {
            Section {
                VStack(alignment: .leading, spacing: Space.s2) {
                    if let verdict = WilksWidget.verdict(wilks) { VerdictText(verdict: verdict) }
                    if wilks.series.count > 1 { line(wilks.series).padding(.top, Space.s2) }
                }
                .padding(.vertical, Space.s1)
            }
        }
        WilksCompare(score: wilks.score, scale: wilks.scale, age: age, year: year) { onBirthYear($0) }
        Section {
            ForEach(wilks.parts) { part in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(part.id, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: part.name).font(.topsetBody).foregroundStyle(Palette.ink)
                        Text(
                            "\(WilksWidget.whole(part.points)) points · \(part.asOf, format: .dateTime.month(.abbreviated).day())"
                        )
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: Space.s2)
                    Text(verbatim: loadLabel(part.e1rmLb, whole: true)).font(.topsetBody).monospacedDigit()
                        .foregroundStyle(Palette.ink)
                }
                .accessibilityElement(children: .combine)
            }
            LabeledContent("Total") {
                Text(verbatim: loadLabel(wilks.totalLb, whole: true)).monospacedDigit().foregroundStyle(Palette.ink)
            }
            .font(.topsetHeadline)
        } header: {
            SectionLabel("From your est. maxes")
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

    @ViewBuilder
    private func needs(_ missing: WilksReading.Missing) -> some View {
        SceneSection(
            SceneCard(
                "deadlift", title: Text("One score for three lifts"),
                detail: Text("Squat, bench and deadlift for your body weight")))
        Section {
            switch missing {
            case .lifts(let names): Text(verbatim: WilksWidget.liftsSentence(names))
            case .bodyweight: Text("Weigh in once to see your score.")
            case .scale:
                Picker(
                    "Scale",
                    selection: Binding<Wilks.Scale?>(get: { nil }, set: { if let scale = $0 { onScale(scale) } })
                ) {
                    Text("Choose").tag(Wilks.Scale?.none)
                    Text("Men’s").tag(Wilks.Scale?.some(.men))
                    Text("Women’s").tag(Wilks.Scale?.some(.women))
                }
                .tint(Palette.ink2)
            }
        } footer: {
            Text(Self.about)
        }
    }

    private func line(_ series: [WilksReading.Point]) -> some View {
        Chart(series, id: \.date) { point in
            LineMark(x: .value("Day", point.date), y: .value("Wilks", point.score))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                .foregroundStyle(Palette.accentText)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)) }
        }
        .frame(height: 140)
        .accessibilityLabel("Wilks over the last 12 weeks")
    }

    static var about: LocalizedStringKey {
        "Wilks scales your squat, bench press and deadlift total by body weight, so lifters of any size line up. Only the plain barbell lifts count, each at its latest est. max, with your 7-day average body weight."
    }
}
