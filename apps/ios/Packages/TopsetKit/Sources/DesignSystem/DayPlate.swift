import SwiftUI

/// A day on a sky, the same on Today's week and on History's calendar: a blue plate for one trained, gold for one with a
/// new best, a white disc for one the program plans, a blue ring round today, and the letter or date alone on any other.
public struct DayPlate: View {
    public enum Mark: Equatable, Sendable {
        case trained, best, planned, plain
    }

    private let text: String
    private let mark: Mark
    private let isToday: Bool
    private let light: TrailLight
    private let size: CGFloat

    /// - Parameter text: "M", or "24".
    public init(_ text: String, _ mark: Mark, isToday: Bool, light: TrailLight, size: CGFloat) {
        self.text = text
        self.mark = mark
        self.isToday = isToday
        self.light = light
        self.size = size
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.topsetBody.weight(mark == .plain && !isToday ? .medium : .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background { plate }
            .overlay {
                if isToday {
                    // Round a plate the ring is white, since blue on blue wouldn't show.
                    Circle().strokeBorder(isDone ? .white : Palette.accent, lineWidth: 2.5).padding(isDone ? -3.5 : 0)
                }
            }
    }

    private var isDone: Bool { mark == .trained || mark == .best }

    @ViewBuilder private var plate: some View {
        if isDone {
            let color = mark == .best ? Palette.recordFill : Palette.accent
            Circle().fill(color)
                .overlay { Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1.4).padding(size * 0.1) }
                .overlay { Circle().strokeBorder(color.mix(with: .black, by: 0.35), lineWidth: 1) }
                .shadow(color: light.shadow.opacity(0.3), radius: 1, y: 1)
        } else if mark == .planned || isToday {
            Circle().fill(.white)
        }
    }

    private var ink: Color {
        switch mark {
        case .trained: Palette.onAccent
        case .best: Palette.onRecord
        case .planned: TrailLight.day.ink
        case .plain: isToday ? TrailLight.day.ink : light.ink
        }
    }
}

#Preview {
    HStack {
        DayPlate("M", .trained, isToday: false, light: .day, size: 40)
        DayPlate("T", .best, isToday: false, light: .day, size: 40)
        DayPlate("W", .plain, isToday: true, light: .day, size: 40)
        DayPlate("T", .planned, isToday: false, light: .day, size: 40)
        DayPlate("F", .plain, isToday: false, light: .day, size: 40)
    }
    .padding()
    .background(Color.cyan)
}
