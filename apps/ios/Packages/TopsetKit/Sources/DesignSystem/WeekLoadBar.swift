import SwiftUI

/// The lifter's own week as a bar: a plate for each day trained, lettered
/// with its workout, bare steel for the days still planned, and the count
/// beside it. It says nothing to VoiceOver: the week beside it does.
public struct WeekLoadBar: View {
    private let plates: [LoadedBar.Plate]
    private let planned: Int?
    private let caption: LocalizedStringKey

    public static let height: CGFloat = 148

    /// - Parameters:
    ///   - plates: this week's days trained, oldest first.
    ///   - planned: the days planned, or nil without a plan, when the bar is never full.
    ///   - caption: what is counted, under the count.
    public init(plates: [LoadedBar.Plate], planned: Int?, caption: LocalizedStringKey = "this week") {
        self.plates = plates
        self.caption = caption
        self.planned = planned
    }

    /// Room on the bar: the plan, or always one more than is on it.
    public static func room(done: Int, planned: Int?) -> Int { planned.map { max($0, done) } ?? max(4, done + 1) }

    public var body: some View {
        LoadedBar(plates: plates, planned: Self.room(done: plates.count, planned: planned), leading: 104)
            .frame(height: Self.height)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\(plates.count)")
                        .numberStyle(.xl)
                        .contentTransition(.numericText(value: Double(plates.count)))
                    if let planned, planned >= plates.count {
                        Text("of \(planned)").font(.topsetHeadline)
                    }
                    Text(caption).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .motion(.number, value: plates.count)
                .foregroundStyle(Palette.ink)
                .inFixedShape()
                .padding(Space.s4)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        WeekLoadBar(plates: [], planned: 4).cardSurface()
        WeekLoadBar(
            plates: [.init(color: .blue, name: "Squat"), .init(color: .blue, name: "Bench", gold: true)], planned: 4
        )
        .cardSurface()
        WeekLoadBar(plates: [.init(color: .blue, name: "Workout")], planned: nil).cardSurface()
    }
    .padding()
    .background(Palette.bg)
}
