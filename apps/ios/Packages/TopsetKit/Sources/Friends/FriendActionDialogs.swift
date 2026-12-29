import Contracts
import DesignSystem
import SwiftUI

/// What the friend page's ⋯ menu asked for.
enum FriendAction: Hashable, Identifiable {
    case remove, block, report
    var id: Self { self }
}

/// The confirmations behind Remove friend, Block and Report. Each says what
/// happens and that the friend isn't told; Report asks why first.
struct FriendActionDialogs: ViewModifier {
    @Binding var asking: FriendAction?
    let name: String
    let onConfirm: (FriendAction, FriendReportRecord.Reason?) -> Void

    func body(content: Content) -> some View {
        content
            .confirmationDialog(title, isPresented: shown, titleVisibility: .visible, presenting: asking) { action in
                switch action {
                case .remove:
                    Button("Remove friend", role: .destructive) { onConfirm(.remove, nil) }
                case .block:
                    Button("Block", role: .destructive) { onConfirm(.block, nil) }
                case .report:
                    ForEach(FriendReportRecord.Reason.allCases, id: \.self) { reason in
                        Button(Self.title(reason), role: .destructive) { onConfirm(.report, reason) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { action in
                Text(verbatim: Self.message(action, name: name))
            }
    }

    private var shown: Binding<Bool> {
        Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })
    }

    private var title: String {
        switch asking {
        case .remove: "Remove \(name)?"
        case .block: "Block \(name)?"
        case .report: "Report \(name)"
        case nil: ""
        }
    }

    static func message(_ action: FriendAction, name: String) -> String {
        switch action {
        case .remove:
            "You stop seeing each other’s training. \(name) isn’t told, and either of you can add the other again."
        case .block:
            "You stop seeing each other’s training, and you leave any group challenge you’re both in. \(name) isn’t told. You can unblock them in You › Friends."
        case .report:
            "What’s wrong? Topset’s developer reads every report. \(name) is blocked and isn’t told."
        }
    }

    static func title(_ reason: FriendReportRecord.Reason) -> LocalizedStringKey {
        switch reason {
        case .name: "Their name is offensive"
        case .photo: "Their photo is offensive"
        case .pretending: "They’re pretending to be someone"
        case .spam: "Spam"
        case .other: "Something else"
        }
    }
}
