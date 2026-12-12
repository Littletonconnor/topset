import DesignSystem
import Foundation
import SwiftUI

/// One part of Home: a bold sentence-case title, an optional note or link on
/// the right, and its content under it.
struct HomeSection<Content: View>: View {
    let title: LocalizedStringKey
    /// A short note on the right, such as "Apple Health" or the week's dates.
    let note: Text?
    @ViewBuilder let content: Content

    init(_ title: LocalizedStringKey, note: Text? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.note = note
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                note?.font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            content
        }
    }
}

extension View {
    /// The one surface Home's cards sit on: no borders, no card inside a card.
    func homeCard() -> some View {
        background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }
}

/// A row inside a Home card: an icon or date, a title and a line under it,
/// and whatever sits on the right.
struct HomeRow<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    let title: String
    let detail: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
                }
            }
            Spacer(minLength: Space.s2)
            trailing
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 60)
        .contentShape(.rect)
    }
}

/// "FRI" over "18": the date tile on a next-session row.
struct DateTile: View {
    let date: Date

    var body: some View {
        VStack(spacing: 0) {
            Text(date, format: .dateTime.weekday(.abbreviated))
                .font(.topsetMicro).textCase(.uppercase).foregroundStyle(Palette.ink2)
            Text(date, format: .dateTime.day()).numberStyle(.sm).foregroundStyle(Palette.ink)
        }
        .frame(width: 40)
        .accessibilityHidden(true)
    }
}

/// The trailing chevron on a row that opens something.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.ink3)
            .accessibilityHidden(true)
    }
}
