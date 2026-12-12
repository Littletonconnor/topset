import Foundation

/// A link that opens an AI app with a message already typed, for the AIs
/// whose web apps take one: Claude and ChatGPT. Nil for any other.
enum AIClientLink {
    static func ask(_ authorName: String, prompt: String) -> URL? {
        let base: String
        switch authorName.lowercased() {
        case "claude": base = "https://claude.ai/new"
        case "chatgpt": base = "https://chatgpt.com/"
        default: return nil
        }
        var components = URLComponents(string: base)
        components?.queryItems = [URLQueryItem(name: "q", value: prompt)]
        return components?.url
    }
}
