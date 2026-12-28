import SwiftUI

/// "What’s your first name?", asked once, the first time friends will see it: the field with the keyboard
/// already up, and the button that goes on to what the lifter was doing.
public struct FirstNameAsk: View {
    /// Where friends see the name of a lifter who sends a link.
    public static let onLink = String(localized: "Friends see it on your link and beside your workouts.")

    private let detail: String
    private let button: String
    private let onSave: (String) -> Void

    @State private var name = ""
    @FocusState private var focused: Bool

    /// - Parameters:
    ///   - detail: who sees it, and where.
    ///   - button: what comes next: "Continue", "Add Connor".
    ///   - onSave: the name, never blank.
    public init(detail: String, button: String, onSave: @escaping (String) -> Void) {
        self.detail = detail
        self.button = button
        self.onSave = onSave
    }

    private var given: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var body: some View {
        ScrollView {
            VStack(spacing: Space.s4) {
                VStack(spacing: Space.s2) {
                    Text("What’s your first name?").font(.topsetTitle2).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                TextField("First name", text: $name)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit(save)
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: HitTarget.button)
                    .cardSurface()
                PrimaryButton(button, detail: nil, action: save).disabled(given.isEmpty)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Palette.bg)
        .onAppear { focused = true }
    }

    private func save() {
        guard !given.isEmpty else { return }
        onSave(given)
    }
}

extension View {
    /// Asks the lifter's first name in a sheet of its own, then goes on once the sheet has closed.
    /// - Parameters:
    ///   - detail: who sees it; a link's friends when left out.
    ///   - onSave: saves the name.
    public func asksFirstName(
        isPresented: Binding<Bool>, detail: String = FirstNameAsk.onLink, onSave: @escaping (String) -> Void,
        then: @escaping () -> Void
    ) -> some View {
        modifier(FirstNameSheet(isPresented: isPresented, detail: detail, onSave: onSave, then: then))
    }
}

private struct FirstNameSheet: ViewModifier {
    @Binding var isPresented: Bool
    let detail: String
    let onSave: (String) -> Void
    let then: () -> Void

    /// Closing the sheet without a name goes nowhere.
    @State private var isSaved = false

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented, onDismiss: goOn) {
            NavigationStack {
                FirstNameAsk(detail: detail, button: String(localized: "Continue")) { name in
                    onSave(name)
                    isSaved = true
                    isPresented = false
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { isPresented = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func goOn() {
        guard isSaved else { return }
        isSaved = false
        then()
    }
}

#Preview {
    FirstNameAsk(
        detail: FirstNameAsk.onLink, button: "Continue"
    ) { _ in }
}
