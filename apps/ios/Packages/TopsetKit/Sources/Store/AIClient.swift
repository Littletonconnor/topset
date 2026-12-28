import Foundation

/// The AI apps Topset knows how to connect. Each uses the same three screens
/// (steps, sign-in, done); only the words and the link differ.
public enum AIClient: String, CaseIterable, Codable, Sendable, Identifiable {
    case claude
    case chatgpt
    case gemini
    case cursor
    case other

    public var id: String { rawValue }

    /// The one address every app adds, as shown.
    public static let serverAddress = "mcp.gettopset.app/v1"
    /// The same address as copied, with its scheme.
    public static let serverURL = "https://mcp.gettopset.app/v1"

    /// "Claude"; "your AI app" for another app. `cursor` holds both of xAI's
    /// apps: Grok, and Grok Build, which was Cursor.
    public var name: String {
        switch self {
        case .claude: "Claude"
        case .chatgpt: "ChatGPT"
        case .gemini: "Gemini"
        case .cursor: "Grok"
        case .other: "your AI app"
        }
    }

    /// The company that makes the app, named before anything is shared with
    /// it; nil for another app.
    public var maker: String? {
        switch self {
        case .claude: "Anthropic"
        case .chatgpt: "OpenAI"
        case .gemini: "Google"
        case .cursor: "xAI"
        case .other: nil
        }
    }

    /// The row title in Choose your app.
    public var title: String {
        self == .other ? "Another app" : name
    }

    /// Under the title in Choose your app: where the connection is added.
    public var detail: String {
        switch self {
        case .claude: "Add on the web or desktop"
        case .chatgpt: "Add on chatgpt.com"
        case .gemini: "Add on gemini.google.com · US"
        case .cursor: "Add on grok.com"
        case .other: "Any app with MCP connectors"
        }
    }

    /// Under Connect Claude: where Topset is added.
    public var stepsSubtitle: String {
        switch self {
        case .claude: "Add Topset once. It works in every Claude app."
        case .chatgpt: "Add Topset on chatgpt.com, on a computer."
        case .gemini: "Add Topset on gemini.google.com, on a computer."
        case .cursor: "Add Topset on grok.com, on a computer."
        case .other: "Add Topset wherever your app adds MCP servers."
        }
    }

    /// The label above the steps: "In Claude", "On chatgpt.com".
    public var stepsPlace: String {
        switch self {
        case .claude: "In Claude"
        case .chatgpt: "On chatgpt.com"
        case .gemini: "On gemini.google.com"
        case .cursor: "On grok.com"
        case .other: "In your AI app"
        }
    }

    /// The steps in the app, in its own words. Markdown: each menu or button
    /// name is bold.
    public var steps: [String] {
        switch self {
        case .claude:
            [
                "Open **Customize › Connectors**.",
                "Choose **Add custom connector**. Name it Topset and paste the address.",
                "Choose **Add**, then **Connect**, and approve Topset.",
            ]
        case .chatgpt:
            [
                "Open **Plugins › + › Add custom MCP server**.",
                "Name it Topset, paste the address and choose **OAuth**.",
                "Tick **I understand**, choose **Create as a plugin**, then approve Topset.",
            ]
        case .gemini:
            [
                "Open **Settings › Connected Apps › Add a custom app**.",
                "Paste the address and choose **Next**.",
                "Approve Topset. It then works in the Gemini phone app too.",
            ]
        case .cursor:
            [
                "Open **Plugins › Connectors › New Connector › Custom**.",
                "Name it Topset, paste the address and choose **Add Connector**.",
                "Sign in, then approve Topset.",
            ]
        case .other:
            [
                "Add a remote MCP server.",
                "Name it Topset and paste the address.",
                "Approve Topset when your app asks.",
            ]
        }
    }

    /// Under the steps, for the one plan or region it depends on.
    public var stepsNote: String? {
        switch self {
        case .chatgpt: "On a Pro plan, ChatGPT reads your training only."
        case .gemini: "For US personal Google accounts, 18 and over, with Gemini's History turned on."
        case .cursor: "In Grok Build, add it under Customize › MCP."
        case .claude, .other: nil
        }
    }

    /// The steps as plain text, without the bold marks.
    public var plainSteps: [String] {
        steps.map { $0.replacingOccurrences(of: "**", with: "") }
    }

    /// Where Open opens: only Claude's connectors page works from the phone.
    /// ChatGPT, Gemini and Grok add connections on a computer.
    public var openURL: URL? {
        switch self {
        case .claude: URL(string: "https://claude.ai/customize/connectors")
        case .chatgpt, .gemini, .cursor, .other: nil
        }
    }

    /// How Ask your AI hands a prompt to this app from the phone.
    public enum AskStyle: Sendable {
        /// Its link opens a new chat with the prompt typed in, never sent.
        case prefilled
        /// Its link takes no prompt: copy it, then open the app to paste.
        case copyAndOpen
        /// Nothing on the phone to open: copy it to paste on the computer.
        case copyOnly
    }

    /// Claude and ChatGPT take `?q=` (checked 12 Dec 2026); Gemini documents
    /// no prompt parameter; xAI documents Grok's connectors on the web only.
    public var askStyle: AskStyle {
        switch self {
        case .claude, .chatgpt: .prefilled
        case .gemini: .copyAndOpen
        case .cursor, .other: .copyOnly
        }
    }

    /// The link Ask your AI opens, with the prompt when the app takes one.
    /// Each opens the phone app when it's installed, the web app otherwise.
    public func askURL(prompt: String) -> URL? {
        let base: String
        switch self {
        case .claude: base = "https://claude.ai/new"
        case .chatgpt: base = "https://chatgpt.com/"
        case .gemini: return URL(string: "https://gemini.google.com/app")
        case .cursor, .other: return nil
        }
        var components = URLComponents(string: base)
        components?.queryItems = [URLQueryItem(name: "q", value: prompt)]
        return components?.url
    }

    /// The first thing to try once connected.
    public var firstPrompt: String {
        "Look at my Topset history and tell me what to focus on this month."
    }

    /// The steps as plain text, for Send to my computer.
    public var stepsText: String {
        let head = ["Connect \(name) to Topset", "Address: \(Self.serverURL)", "\(stepsPlace):"]
        let numbered = plainSteps.enumerated().map { "\($0.offset + 1). \($0.element)" }
        let note = stepsNote.map { [$0] } ?? []
        return (head + numbered + note).joined(separator: "\n")
    }
}
