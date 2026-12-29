import Foundation

/// Where a newer Topset comes from: TestFlight for a build from there, the App Store otherwise.
public enum AppUpdate {
    static let appID = "6846258646"

    public static func url(for distribution: String? = Diagnostics.distribution) -> URL? {
        URL(
            string: distribution == "testflight"
                ? "itms-beta://beta.itunes.apple.com/v1/app/\(appID)" : "https://apps.apple.com/app/id\(appID)")
    }
}
