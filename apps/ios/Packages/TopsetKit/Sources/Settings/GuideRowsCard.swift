import DesignSystem
import SwiftUI

/// A picture's rows on one card, with hairlines between them.
struct GuideRowsCard: View {
    let rows: [GuideRow]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index > 0 {
                    Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                }
                content(row)
            }
        }
        .cardSurface()
    }

    private func content(_ row: GuideRow) -> some View {
        HStack(spacing: Space.s3) {
            lead(row.lead)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: String(localized: row.title))
                        .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink)
                    if let detail = row.detail {
                        Text(verbatim: String(localized: detail)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } trailing: {
                trail(row.trail)
            }
        }
        .frame(minHeight: HitTarget.min)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    @ViewBuilder
    private func lead(_ lead: GuideRow.Lead) -> some View {
        switch lead {
        case .none: EmptyView()
        case .day(let day):
            Text(verbatim: String(localized: day)).font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2).frame(minWidth: 34, alignment: .leading)
        case .set(let label): disc(label, size: 28)
        case .step(let number): StepNumber(number, quiet: true)
        case .symbol(let symbol): RowIcon(symbol)
        case .lift(let id): ExerciseIcon(id, size: 40)
        case .person(let name): face(name)
        case .place(let place, let name):
            Text(verbatim: "\(place)").font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            face(name)
        case .client(let client): AIMark(client: client, size: 32)
        }
    }

    private func face(_ name: String) -> some View {
        disc(String(name.prefix(1)), size: 34)
    }

    private func disc(_ text: String, size: CGFloat) -> some View {
        Text(verbatim: text)
            .font(.topsetLabel).monospacedDigit()
            .foregroundStyle(Palette.ink)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(width: size, height: size)
            .background(Palette.fillControl, in: .circle)
    }

    @ViewBuilder
    private func trail(_ trail: GuideRow.Trail) -> some View {
        switch trail {
        case .none: EmptyView()
        case .check:
            Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Palette.accentText)
        case .toDo: Circle().strokeBorder(Palette.ink2, lineWidth: 1.5).frame(width: 22, height: 22)
        case .value(let value):
            Text(verbatim: value).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
        case .button(let title): GuidePill(title: title)
        case .toggle(let isOn): Toggle(isOn: .constant(isOn)) { EmptyView() }.labelsHidden()
        }
    }
}
