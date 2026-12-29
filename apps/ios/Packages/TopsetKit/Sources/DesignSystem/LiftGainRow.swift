import SwiftUI

/// A lift with how far it has come: its drawing and name, what it gained in green over where it was, where it is now
/// on the right, and its page a tap away. At the largest text the figure moves under the words.
public struct LiftGainRow: View {
    private let exerciseID: String
    private let name: String
    private let gained: String?
    private let detail: String
    private let now: String?
    private let caption: String?

    /// - Parameters:
    ///   - gained: "20", for a lift that went up.
    ///   - detail: "from 80", or the whole line for one that didn't.
    ///   - now: "100 lb".
    ///   - caption: what `now` is, where that isn't plain: "Est. max".
    public init(
        _ exerciseID: String, name: String, gained: String? = nil, detail: String, now: String?,
        caption: String? = nil
    ) {
        self.exerciseID = exerciseID
        self.name = name
        self.gained = gained
        self.detail = detail
        self.now = now
        self.caption = caption
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 44)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                    progress.font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                // Takes the height its words need, so the largest text never cuts a long name short.
                .fixedSize(horizontal: false, vertical: true)
            } trailing: {
                if let now {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(verbatim: now).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        if let caption {
                            Text(verbatim: caption).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                    .fixedSize()
                }
            }
            Chevron()
        }
        .monospacedDigit()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    private var progress: Text {
        guard let gained else { return Text(verbatim: detail) }
        let size = Text("\(Image(systemName: "arrow.up")) \(gained)").fontWeight(.semibold)
            .foregroundStyle(Palette.statusUp)
        return Text("\(size) \(Text(verbatim: detail))")
    }
}

#Preview {
    VStack(spacing: 0) {
        LiftGainRow(
            "back-squat", name: "Back Squat", gained: "20", detail: "since October", now: "285")
        LiftGainRow("barbell-row", name: "Barbell Row", detail: "Same since October", now: "185")
        LiftGainRow(
            "back-squat", name: "Back Squat", gained: "14", detail: "from 318", now: "332",
            caption: "Est. max")
    }
    .cardSurface()
    .padding()
    .background(Palette.bg)
}
