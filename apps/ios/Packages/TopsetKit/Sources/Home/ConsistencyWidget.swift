import Contracts
import DesignSystem
import Foundation
import SwiftUI

/// Do I show up? Days trained this calendar month, a plate for each, against
/// the same days of last month. It counts days, never a streak, so rest days
/// cost nothing.
struct ConsistencyWidget: View {
    let data: HomeData

    var body: some View {
        PictureCard(height: MonthPicture.height, aside: MonthPicture.aside) {
            if let this, this.trained > 0 || !data.liftedOn.isEmpty {
                PictureWords(
                    String(localized: "Trained in \(this.fullName)"),
                    [
                        .init(
                            "\(this.trained)", this.trained == 1 ? String(localized: "day") : String(localized: "days"))
                    ], detail: detail)
            } else {
                PictureAsk(String(localized: "Every day you train fills in here"))
            }
        } picture: {
            if let this { MonthPicture(month: this) }
        }
    }

    private var this: MonthDays? { data.months.last }

    private var detail: String? {
        guard let this, let last = data.months.dropLast().last else { return nil }
        return MonthDays.comparison(this: this, last: last)
    }
}

/// A month's plates on the trailing side of a card, for Days trained, your month's
/// challenge and a month's recap.
struct MonthPicture: View {
    let month: MonthDays

    /// How tall its card is, and the width its words stay out of.
    static let height: CGFloat = 152
    static let aside: CGFloat = 178

    var body: some View {
        MonthPlates(leading: month.leading, trained: month.days.map(\.trained), today: month.today)
            .frame(width: 150, height: 128)
            .padding(Space.s3)
    }
}
