import SwiftUI

/// What a `WaitingCard` shows beside its words: the lift, the person or the day it is about.
public enum WaitingPicture {
    /// The lift, by its catalog slug.
    case lift(String)
    /// Someone at the centre of the plate, drawn at the size it's given.
    case face((CGFloat) -> AnyView)
    /// A finished challenge's cup with whoever won it, by athlete id.
    case winners(TrophyCup.Mark, ids: [String], face: (String, CGFloat) -> AnyView)
    /// The plate as a clock, at minutes after midnight.
    case clock(minutes: Int)
    /// A day that could move, and where to.
    case days(from: Date, to: Date)

    /// Someone at the centre of the plate.
    public static func person(@ViewBuilder _ face: @escaping (CGFloat) -> some View) -> WaitingPicture {
        .face { AnyView(face($0)) }
    }

    /// A cup with its winners looking over the rim.
    public static func cup(
        _ mark: TrophyCup.Mark, winners: [String], @ViewBuilder face: @escaping (String, CGFloat) -> some View
    ) -> WaitingPicture {
        .winners(mark, ids: winners) { AnyView(face($0, $1)) }
    }
}
