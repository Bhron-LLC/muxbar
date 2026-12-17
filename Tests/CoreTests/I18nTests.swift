import XCTest
@testable import Core

final class I18nTests: XCTestCase {
    /// The app is English-only: every key resolves from en.lproj, and no other language ships.
    func test_englishOnly_noOtherLocalizations() throws {
        let bundle = Bundle.muxbarCore
        XCTAssertFalse(try keysFromLproj(in: bundle, lang: "en").isEmpty)
        XCTAssertEqual(bundle.localizations.filter { $0 != "Base" }, ["en"])
    }

    func test_notificationStrings_areEnglish() {
        XCTAssertEqual(L.notificationSessionEndedTitle, "Session ended")
        XCTAssertEqual(L.notificationSessionEndedBody("claude"), "The tmux session 'claude' has ended.")
        XCTAssertEqual(L.notificationPmsetRestoreTitle, "Closed-lid mode ended")
    }

    func test_lookup_returnsNonEmptyForKnownKey() {
        XCTAssertFalse(L.menuKeepAwake.isEmpty)
        XCTAssertFalse(L.closedLidStateOff.isEmpty)
    }

    /// `closedLid.state.onTimer` 의 %@ format substitution 동작.
    func test_closedLidStateOnTimer_substitutesPlaceholder() {
        let s = L.closedLidStateOnTimer("3:47:12")
        XCTAssertTrue(s.contains("3:47:12"), "결과: \(s)")
    }

    // MARK: LocaleService tests

    private func makeIsolatedDefaults() -> UserDefaults {
        let suite = "muxbar.test.locale.\(UUID().uuidString)"
        return UserDefaults(suiteName: suite)!
    }

    @MainActor
    func test_languagePreference_defaultsToAuto() {
        let svc = LocaleService(defaults: makeIsolatedDefaults())
        XCTAssertEqual(svc.preference, .auto)
    }

    @MainActor
    func test_languagePreference_persists() {
        let defaults = makeIsolatedDefaults()
        let svc1 = LocaleService(defaults: defaults)
        svc1.preference = .en

        let svc2 = LocaleService(defaults: defaults)
        XCTAssertEqual(svc2.preference, .en)
    }

    @MainActor
    func test_applyAtLaunch_auto_removesAppleLanguagesKey() {
        let suite = "muxbar.test.locale.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(["en"], forKey: "AppleLanguages")
        let svc = LocaleService(defaults: defaults)
        svc.preference = .auto
        svc.applyAtLaunch()
        // Read only this suite's own domain: `defaults.array(forKey:)` falls back to the
        // global domain, which holds the Mac's system languages (e.g. ["en-US", "ar-US"]).
        XCTAssertNil(defaults.persistentDomain(forName: suite)?["AppleLanguages"])
    }

    @MainActor
    func test_applyAtLaunch_en_setsEnglishOverride() {
        let defaults = makeIsolatedDefaults()
        let svc = LocaleService(defaults: defaults)
        svc.preference = .en
        svc.applyAtLaunch()
        XCTAssertEqual(defaults.array(forKey: "AppleLanguages") as? [String], ["en"])
    }


    // MARK: helpers

    private func keysFromLproj(in bundle: Bundle, lang: String) throws -> Set<String> {
        guard let url = bundle.url(forResource: "Localizable", withExtension: "strings",
                                    subdirectory: nil, localization: lang)
        else {
            XCTFail("\(lang).lproj/Localizable.strings 못 찾음")
            return []
        }
        guard let dict = NSDictionary(contentsOf: url) as? [String: String] else {
            XCTFail("\(lang).lproj/Localizable.strings parse 실패")
            return []
        }
        return Set(dict.keys)
    }
}
