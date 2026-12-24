import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The weight goal's own sheet, from Body or Today: which way it should go,
/// or, once the pace is off, the fix.
public struct WeightFlow: View {
    /// What the sheet opens on.
    public enum Page: Hashable, Identifiable, Sendable {
        case pick
        case fix

        public var id: Self { self }
    }

    private let page: Page
    private let onClose: () -> Void
    @Environment(\.modelContext) private var context
    /// Read once as it opens, so an answer never changes the page under the tap.
    @State private var read: WeightTrailRead?
    @State private var isRead = false

    public init(_ page: Page, onClose: @escaping () -> Void) {
        self.page = page
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let read, page == .fix {
                    WeightFixScreen(read: read, onClose: onClose)
                } else if isRead {
                    WeightPickScreen(
                        done: read.flatMap { $0.goal.isDone() ? $0 : nil }, now: read?.goal, onClose: onClose)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: onClose)
                }
            }
        }
        .onAppear {
            guard !isRead else { return }
            read = WeightTrailRead.current(in: context)
            isRead = true
            WeightAsk.markOffered()
        }
    }
}
