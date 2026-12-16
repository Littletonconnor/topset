import Foundation
import Store

/// A link that opens an AI app with a message already typed, for the AIs
/// whose web apps take one: Claude and ChatGPT. Nil for any other. The link
/// itself comes from `AIClient.askURL`, so every Ask your AI link changes in
/// one place.
enum AIClientLink {
    static func ask(_ authorName: String, prompt: String) -> URL? {
        guard let client = AIClient(rawValue: authorName.lowercased()), client.askStyle == .prefilled else {
            return nil
        }
        return client.askURL(prompt: prompt)
    }
}
