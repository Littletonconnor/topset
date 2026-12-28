import Foundation

/// Which practice pages the lifter has tried, kept so a practice closed half
/// way goes on where it stopped. Empty again once they have been through it.
public enum PracticeProgress {
    /// Holds the names of the pages, as `GuidePage` spells them.
    public static let key = "guide.tried"

    public static func names(_ stored: String) -> Set<String> {
        Set(stored.split(separator: ",").map(String.init))
    }

    public static func adding(_ page: String, to stored: String) -> String {
        names(stored).union([page]).sorted().joined(separator: ",")
    }
}
