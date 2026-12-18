import DesignSystem
import SwiftUI
import Training

/// How a Wilks score compares: the share of lifters who compete, of the same
/// sex and age group, it beats, a bar of where it sits, the group's middle and
/// the start of its top 10%. Without a birth year it compares with every age
/// and offers the year inline; under 14 it compares with every age.
struct WilksCompare: View {
    let score: Double
    let scale: Wilks.Scale
    /// The age reached this year; nil without a birth year.
    let age: Int?
    /// This calendar year, for the birth years on offer.
    let year: Int
    let onBirthYear: (Int) -> Void

    var body: some View {
        let reading = WilksStanding.reading(score, scale: scale, age: age)
        Section {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(verbatim: Self.headline(reading, scale: scale)).font(.topsetHeadline)
                    .foregroundStyle(Palette.ink).fixedSize(horizontal: false, vertical: true)
                StandingBar(percent: reading.percent)
            }
            .padding(.vertical, Space.s1)
            .accessibilityElement(children: .combine)
            LabeledContent("Middle of the group") { number(reading.median) }
            LabeledContent("Top 10% from") { number(reading.top10) }
            if reading.group != nil {
                let everyone = WilksStanding.reading(score, scale: scale, age: nil)
                LabeledContent("All ages") {
                    Text("Stronger than \(everyone.percent)%").monospacedDigit()
                }
            } else if age == nil {
                Picker("Born", selection: Binding<Int?>(get: { nil }, set: { if let born = $0 { onBirthYear(born) } }))
                {
                    Text("Choose").tag(Int?.none)
                    ForEach(Self.birthYears(year), id: \.self) { Text(verbatim: "\($0)").tag(Int?.some($0)) }
                }
                .tint(Palette.ink2)
            }
        } header: {
            SectionLabel("How you compare")
        } footer: {
            Text("From each lifter’s best raw meet total since 2015 on OpenPowerlifting.")
        }
    }

    private func number(_ points: Double) -> some View {
        Text(verbatim: WilksWidget.whole(points)).monospacedDigit()
    }

    /// "Stronger than 21% of men aged 24 to 39 who compete."
    static func headline(_ reading: WilksStanding.Reading, scale: Wilks.Scale) -> String {
        let who = field(reading.group, scale: scale)
        if reading.percent < 1 { return String(localized: "Just below the range of \(who).") }
        return String(localized: "Stronger than \(reading.percent)% of \(who).")
    }

    /// "men aged 24 to 39 who compete", "women aged 70 and up who compete", "men who compete".
    static func field(_ group: WilksStanding.AgeGroup?, scale: Wilks.Scale) -> String {
        let sex = scale == .men ? String(localized: "men") : String(localized: "women")
        guard let group else { return String(localized: "\(sex) who compete") }
        guard let end = group.end else { return String(localized: "\(sex) aged \(group.start) and up who compete") }
        return String(localized: "\(sex) aged \(group.start) to \(end) who compete")
    }

    /// Ages 14 to 90 this year, youngest first.
    static func birthYears(_ year: Int) -> [Int] { Array(stride(from: year - 14, through: year - 90, by: -1)) }
}

/// A track filled to the score's percent, with a tick at the middle.
private struct StandingBar: View {
    let percent: Int

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(Palette.accentText)
                    .frame(width: max(10, proxy.size.width * Double(percent) / 100))
                Rectangle().fill(Palette.ink2).frame(width: 2, height: 16)
                    .offset(x: proxy.size.width / 2 - 1)
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}
