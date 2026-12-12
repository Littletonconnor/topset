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

    /// "Claude"; "your AI app" for another app.
    public var name: String {
        switch self {
        case .claude: "Claude"
        case .chatgpt: "ChatGPT"
        case .gemini: "Gemini"
        case .cursor: "Cursor"
        case .other: "your AI app"
        }
    }

    /// The row title in Choose your app.
    public var title: String {
        self == .other ? "Another app" : name
    }

    /// Under the title in Choose your app.
    public var detail: String {
        switch self {
        case .claude: "Claude app, web or desktop"
        case .chatgpt: "ChatGPT app, web or desktop"
        case .gemini: "Where custom connectors are supported"
        case .cursor: "Settings › MCP"
        case .other: "Anything that supports remote MCP"
        }
    }

    /// Step 2: where in the app Topset is added.
    public var whereToAdd: String {
        switch self {
        case .claude: "Settings › Connectors › Add custom connector. Name it Topset and paste the address."
        case .chatgpt: "Settings › Connectors › Create. Name it Topset and paste the address."
        case .gemini: "Add a remote MCP server where your Gemini app supports it. Name it Topset and paste the address."
        case .cursor: "Settings › MCP › Add server. Paste the address; sign-in opens in your browser."
        case .other: "Add a remote MCP server wherever your app supports it. Name it Topset and paste the address."
        }
    }

    /// Where Open opens, if the app has a web page for adding connectors.
    public var openURL: URL? {
        switch self {
        case .claude: URL(string: "https://claude.ai/settings/connectors")
        case .chatgpt: URL(string: "https://chatgpt.com")
        case .gemini, .cursor, .other: nil
        }
    }

    /// The first thing to try once connected.
    public var firstPrompt: String {
        "Look at my Topset history and tell me what to focus on this month."
    }

    /// The steps as plain text, for Send steps to my computer.
    public var stepsText: String {
        """
        Connect \(name) to Topset
        1. Copy your Topset address: \(Self.serverURL)
        2. \(whereToAdd)
        3. Sign in to Topset and choose what \(name) can do.
        """
    }
}
