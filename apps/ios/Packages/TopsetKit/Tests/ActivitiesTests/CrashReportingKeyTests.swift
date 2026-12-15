import StoreKit
import Testing

@testable import Activities

struct CrashReportingKeyTests {
    @Test("App Store, TestFlight and Xcode builds report under their own environments")
    func environments() {
        #expect(CrashReportingKey.environment(for: .production) == "production")
        #expect(CrashReportingKey.environment(for: .sandbox) == "testflight")
        #expect(CrashReportingKey.environment(for: .xcode) == "development")
    }

    @Test("reporting has a key, so release builds report")
    func key() {
        #expect(CrashReportingKey.dsn.hasPrefix("https://"))
    }
}
