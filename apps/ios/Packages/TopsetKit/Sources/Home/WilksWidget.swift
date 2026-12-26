import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// How strong am I for my size? Wilks from squat, bench press and deadlift,
/// and a bar of what each lift adds. Off until the lifter pins it. A tap
/// opens the lifts behind it; before there is a score, one line says what to
/// log and one button does it.
struct WilksWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    let onRoute: (HomeRoute) -> Void

    @Query private var athletes: [Athlete]
    @Environment(\.modelContext) private var context
    @State private var showing = false

    var body: some View {
        let reading = WilksReading.reading(data, scale: Wilks.Scale(sex: athletes.first?.sex))
        WidgetTile(
            label: WidgetType.wilks.title, systemImage: WidgetType.wilks.systemImage, tint: Palette.accentText,
            size: size, verdict: (try? reading.get()).flatMap(Self.verdict), opens: true
        ) {
            switch reading {
            case .success(let wilks): score(wilks)
            case .failure(let missing): empty(missing)
            }
        }
        .contentShape(.rect)
        .onTapGesture { showing = true }
        .accessibilityAddTraits(.isButton)
        .sheet(isPresented: $showing) {
            WilksSheet(
                reading: reading, age: athletes.first?.birthYear.map { year - $0 }, year: year,
                onScale: { setScale($0) }, onBirthYear: { setBirthYear($0) })
        }
    }

    private func score(_ wilks: WilksReading) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            // The verdict sits at the foot, where every pinned card keeps it.
            WidgetNumber(value: Self.whole(wilks.score))
            WilksShares(parts: wilks.parts)
        }
    }

    @ViewBuilder
    private func empty(_ missing: WilksReading.Missing) -> some View {
        switch missing {
        case .lifts(let names):
            EmptyWidgetBody(sentence: Self.liftsSentence(names), outline: false)
        case .bodyweight:
            EmptyWidgetBody(
                sentence: "Weigh in once to see your score.", fix: ("Log body weight", { onRoute(.body) }),
                outline: false)
        case .scale:
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Wilks scores men and women on different scales. Choose yours to see your score.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .maxLines(3).fixedSize(horizontal: false, vertical: true)
                ScaleMenu { setScale($0) }
            }
        }
    }

    /// This calendar year, from Home's clock.
    private var year: Int { Calendar.current.component(.year, from: data.now) }

    private func setBirthYear(_ born: Int) {
        let profile = Profile(context: context)
        profile.current()?.birthYear = born
        profile.save()
    }

    private func setScale(_ scale: Wilks.Scale) {
        let profile = Profile(context: context)
        profile.current()?.sex = scale.sex
        profile.save()
    }

    /// "Log a heavy deadlift to see your score."
    static func liftsSentence(_ names: [String]) -> String {
        let list = names.map { $0.lowercased() }.formatted(.list(type: .and))
        return String(localized: "Log a heavy \(list) to see your score.")
    }

    /// Up or down 1 point or more over 4 weeks; nothing before there are 4 weeks to compare.
    static func verdict(_ wilks: WilksReading) -> Verdict? {
        guard let change = wilks.change4w else { return nil }
        let amount = whole(abs(change))
        if change >= 1 { return .up("Up \(amount) in 4 weeks") }
        if change <= -1 { return .attention("Down \(amount) in 4 weeks") }
        return .neutral("Holding")
    }

    static func whole(_ points: Double) -> String { points.formatted(.number.precision(.fractionLength(0))) }
}

/// One bar split into each lift's points, the names and points under it.
struct WilksShares: View {
    let parts: [WilksReading.Part]
    private static let shades: [Double] = [1, 0.55, 0.8]
    @Environment(\.dynamicTypeSize) private var typeSize
    /// A name over its points, grown with the text.
    @ScaledMetric(relativeTo: .footnote) private var namesHeight: CGFloat = 36

    var body: some View {
        let total = max(parts.reduce(0) { $0 + $1.points }, 1)
        GeometryReader { proxy in
            HStack(spacing: 3) {
                ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
                    Capsule().fill(Palette.accentText.opacity(Self.shades[index % Self.shades.count]))
                        .frame(width: max(0, proxy.size.width * part.points / total - 3))
                }
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
        if typeSize.isAccessibilitySize {
            // One under another: a third of the card is too narrow for a name this large.
            ForEach(parts) { named($0) }
        } else {
            GeometryReader { proxy in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(parts) { part in
                        named(part).lineLimit(1)
                            .frame(width: proxy.size.width * part.points / total, alignment: .leading)
                    }
                }
            }
            .frame(height: namesHeight)
        }
    }

    private func named(_ part: WilksReading.Part) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: part.name).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Text(verbatim: WilksWidget.whole(part.points)).font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Choose the men's or women's scale; it is saved as the profile's sex.
struct ScaleMenu: View {
    let onPick: (Wilks.Scale) -> Void

    var body: some View {
        Menu("Choose a scale") {
            Button("Men’s") { onPick(.men) }
            Button("Women’s") { onPick(.women) }
        }
        .font(.topsetFootnote.weight(.semibold))
        .foregroundStyle(Palette.accentText)
    }
}
