import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Send feedback: a text box and Send. The message is saved on the
/// phone and goes out through the outbox, so it sends offline too, with the
/// app version and phone model. Nothing from the lifter's training is added.
struct FeedbackScreen: View {
    let version: String

    @Environment(\.modelContext) private var context
    @State private var text = ""
    @State private var sent = false
    @FocusState private var focused: Bool

    var body: some View {
        Form {
            if sent {
                thanks
            } else {
                editor
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Send feedback")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            Group {
                if sent {
                    PrimaryButton("Send another") {
                        sent = false
                        focused = true
                    }
                } else {
                    PrimaryButton("Send", systemImage: "paperplane.fill") { send() }
                        .disabled(!FeedbackSender.canSend(text))
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .animation(.snappy, value: sent)
        .onAppear { focused = !sent }
    }

    private var editor: some View {
        Section {
            TextField(
                "Message", text: $text, prompt: Text("What works, what doesn't, what you'd like next"),
                axis: .vertical
            )
            .lineLimit(6...14)
            .focused($focused)
            .accessibilityLabel("Feedback")
        } footer: {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(
                    "Read by the person who builds Topset. Sent with Topset \(version) and your phone model, never your training."
                )
                if text.count > FeedbackRecord.maxCharacters - 200 {
                    Text(verbatim: "\(text.count) / \(FeedbackRecord.maxCharacters)")
                        .monospacedDigit()
                        .foregroundStyle(text.count > FeedbackRecord.maxCharacters ? Palette.alert : Palette.ink3)
                }
            }
        }
    }

    private var thanks: some View {
        Section {
            VStack(spacing: Space.s2) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Palette.ready)
                    .accessibilityHidden(true)
                Text("Thanks. It's sent.").font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text("Offline, it goes the next time you are online. Every message is read.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.s4)
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .combine)
        }
    }

    private func send() {
        guard FeedbackSender(context: context, appVersion: version).send(text, screen: "settings") != nil else {
            return
        }
        text = ""
        focused = false
        sent = true
    }
}

#Preview {
    NavigationStack { FeedbackScreen(version: "1.0 (1)") }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
